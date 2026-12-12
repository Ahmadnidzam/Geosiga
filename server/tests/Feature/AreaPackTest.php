<?php

namespace Tests\Feature;

use App\Jobs\BuildArea;
use App\Models\HazardAlert;
use App\Services\Hazard\AreaPack;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Process;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Storage;
use RuntimeException;
use Tests\TestCase;

// Synthetic alert, tiles and roads; no PVMBG, Overpass or Python calls.
class AreaPackTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake();
        config(['geosiga.hazard_map.wms_url' => 'https://wms.test/wms']);
    }

    private function semeru(int $level): void
    {
        Queue::fake();
        HazardAlert::create(['kind' => 'volcano', 'external_id' => "Semeru:{$level}:x", 'source' => 'MAGMA', 'tier' => $level - 1,
            'official_level' => 'x', 'title' => 'Semeru', 'area' => 'Semeru', 'published_at' => now()]);
    }

    public function test_area_is_prepared_once_and_only_for_affected_points(): void
    {
        $this->semeru(3);

        $this->getJson('/api/area?lat=-6.2&lng=106.8')->assertOk()->assertJsonPath('status', 'not_affected');
        $this->getJson('/api/area?lat=-8.21&lng=112.91')->assertJsonPath('status', 'preparing');
        $this->getJson('/api/area?lat=-8.21&lng=112.91')->assertJsonPath('status', 'preparing');
        Queue::assertPushedOn('maps', BuildArea::class);
        Queue::assertPushed(BuildArea::class, 1);
        $this->getJson('/api/area?lat=48&lng=2')->assertUnprocessable();
    }

    public function test_waspada_level_does_not_build_an_area(): void
    {
        $this->semeru(2);

        $this->getJson('/api/area?lat=-8.21&lng=112.91')->assertJsonPath('status', 'not_affected');
    }

    public function test_built_area_lists_route_zones_and_serves_files(): void
    {
        $this->semeru(3);
        Http::fake(['wms.test/*' => Http::response('PNG', 200, ['Content-Type' => 'image/png'])]);
        $key = AreaPack::key(-8.21, 112.91);
        Process::fake(function () use ($key) {
            Storage::put("areas/{$key}/graph.bin", 'G');
            Storage::put("areas/{$key}/base.bin", 'B');

            return Process::result();
        });
        config(['geosiga.hazard_map.zoom' => 12]);

        app(AreaPack::class)->build($key);

        $res = $this->getJson('/api/area?lat=-8.21&lng=112.91')->assertJsonPath('status', 'ready')->assertJsonPath('layers.0.key', 'krb');
        $this->assertSame(['krb', 'rekomendasi', 'zkgt'], array_column($res->json('layers'), 'key'));
        $this->get("/api/area/{$key}/graph.bin")->assertOk();
        $this->get('/api/area/..%2F.env/graph.bin')->assertNotFound();
    }

    public function test_missing_zone_layer_fails_the_build(): void
    {
        Http::fake(['wms.test/*' => Http::response('no', 500)]);
        $key = AreaPack::key(-8.21, 112.91);
        Storage::put("areas/{$key}/graph.bin", 'G');

        $this->expectException(RuntimeException::class);
        app(AreaPack::class)->build($key);
    }
}
