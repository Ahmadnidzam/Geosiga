<?php

namespace Tests\Feature;

use App\Models\Region;
use App\Models\SourceState;
use App\Services\Hazard\HazardMap;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Factory;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class HazardMapTest extends TestCase
{
    use RefreshDatabase;

    private Region $region;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake();
        config(['geosiga.hazard_map.wms_url' => 'https://wms.test/wms']);
        // Roughly Kabupaten Magelang: 5 x 5 tiles at zoom 12.
        $this->region = Region::create(['slug' => 'r', 'name' => 'R', 'province' => 'P', 'volcanoes' => [],
            'boundary' => ['type' => 'Polygon', 'coordinates' => [[[110.05, -7.70], [110.44, -7.70], [110.44, -7.33], [110.05, -7.33], [110.05, -7.70]]]]]);
    }

    private function fakeWms(): void
    {
        Http::fake(['wms.test/*' => Http::response('PNGDATA', 200, ['Content-Type' => 'image/png'])]);
    }

    public function test_fetches_documented_tiles_once_per_box_and_legend(): void
    {
        $this->fakeWms();
        $done = app(HazardMap::class)->refresh($this->region, 0);

        $layers = count(config('geosiga.hazard_map.layers'));
        $this->assertSame(25, $done['krb']);
        Http::assertSentCount($layers * 26);
        Http::assertSent(function (Request $r) {
            parse_str(parse_url($r->url(), PHP_URL_QUERY), $q);

            return ($q['request'] ?? '') === 'GetMap' && $q['layers'] === 'pmbgi:KRB_GA_2023_KSP' && $q['srs'] === 'EPSG:3857'
                && $q['width'] === '256' && $q['tiled'] === 'true' && count(explode(',', $q['bbox'])) === 4;
        });
        // Monthly forecast layer name is filled in, no leading zero.
        $month = now('Asia/Jakarta');
        Http::assertSent(fn (Request $r) => str_contains(urldecode($r->url()), "pmbgi:prakiraan_{$month->year}_{$month->month}&"));
        Storage::assertExists(HazardMap::path('krb', 12, 3300, 2131));
        Storage::assertExists('hazard-map/krb/legend.png');
    }

    public function test_api_lists_layers_with_source_time_and_serves_tiles(): void
    {
        $this->fakeWms();
        app(HazardMap::class)->refresh($this->region, 0);

        $this->getJson('/api/regions/r/hazard-map')->assertOk()
            ->assertJsonPath('tiles.x_min', 3300)->assertJsonPath('tiles.y_max', 2135)
            ->assertJsonPath('layers.0.key', 'krb')->assertJsonPath('layers.0.role', 'avoid')
            ->assertJsonPath('layers.0.stale', false)
            ->assertJsonPath('meta.source', 'Sumber: MAGMA Indonesia, PVMBG');
        $this->get('/api/hazard-map/krb/12/3300/2131.png')->assertOk()->assertHeader('Content-Type', 'image/png');
        $this->get('/api/hazard-map/krb/12/1/1.png')->assertNotFound();
        $this->get('/api/hazard-map/unknown/12/3300/2131.png')->assertNotFound();
    }

    public function test_national_map_fetches_a_viewed_tile_once_and_stops_after_rejection(): void
    {
        $this->fakeWms();
        $this->getJson('/api/hazard-map')->assertOk()->assertJsonPath('layers.0.key', 'krb')
            ->assertJsonPath('meta.source', 'Sumber: MAGMA Indonesia, PVMBG');
        $this->get('/api/hazard-live/krb/5/25/16.png')->assertOk()->assertHeader('Content-Type', 'image/png');
        $this->get('/api/hazard-live/krb/5/25/16.png')->assertOk();
        $this->get('/api/hazard-live/krb/5/1/1.png')->assertStatus(503);   // outside Indonesia
        $this->get('/api/hazard-live/krb/16/1/1.png')->assertStatus(503);  // too deep
        Http::assertSentCount(1);

        // Older than the max age and no fresh copy: an error, never shown as current.
        touch(Storage::path(HazardMap::path('krb', 5, 25, 16)), now()->subDays(3)->timestamp);
        Http::swap(new Factory);
        Http::fake(['wms.test/*' => Http::response('Request Rejected', 403, ['Content-Type' => 'text/html'])]);
        $this->get('/api/hazard-live/krb/5/25/16.png')->assertStatus(503);
        $this->get('/api/hazard-live/krb/5/26/16.png')->assertStatus(503);
        Http::assertSentCount(1);
    }

    public function test_old_tiles_are_flagged_stale_and_failures_keep_them(): void
    {
        $status = 200;
        Http::fake(['wms.test/*' => function () use (&$status) {
            return Http::response('PNGDATA', $status, ['Content-Type' => 'image/png']);
        }]);
        app(HazardMap::class)->refresh($this->region, 0);
        SourceState::where('key', 'pvmbg.map.krb')->update(['fetched_at' => now()->subDays(3)]);

        $status = 403;
        app(HazardMap::class)->refresh($this->region, 0);

        $this->getJson('/api/regions/r/hazard-map')->assertJsonPath('layers.0.stale', true);
        Storage::assertExists(HazardMap::path('krb', 12, 3300, 2131));
        $this->assertNotNull(SourceState::find('pvmbg.map.krb')->error);
    }

    public function test_firewall_rejection_stops_all_layers(): void
    {
        Http::fake(['wms.test/*' => Http::response('Request Rejected', 403, ['Content-Type' => 'text/html'])]);
        app(HazardMap::class)->refresh($this->region, 0);

        Http::assertSentCount(1);
    }
}
