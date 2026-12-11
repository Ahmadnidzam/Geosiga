<?php

namespace Tests\Feature;

use App\Models\Region;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RegionApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_list_and_detail_with_assembly_points(): void
    {
        $region = Region::create(['slug' => 'kab-a', 'name' => 'Kabupaten A', 'province' => 'Jawa Tengah', 'volcanoes' => ['Merapi'], 'boundary' => ['type' => 'Polygon', 'coordinates' => []]]);
        $region->assemblyPoints()->create(['name' => 'Balai desa', 'latitude' => -7.5, 'longitude' => 110.3]);

        $this->getJson('/api/regions')->assertOk()->assertJsonPath('regions.0.slug', 'kab-a')->assertJsonMissingPath('regions.0.boundary');
        $this->getJson('/api/regions/kab-a')->assertOk()->assertJsonPath('assembly_points.0.name', 'Balai desa')
            ->assertJsonPath('source', 'Pemda/BPBD Kabupaten A');
        $this->getJson('/api/regions/nope')->assertNotFound();

        $region->update(['boundary' => ['type' => 'Polygon', 'coordinates' => [[[110, -8], [111, -8], [111, -7], [110, -7], [110, -8]]]]]);
        $this->getJson('/api/regions?lat=-7.5&lng=110.5')->assertJsonPath('regions.0.slug', 'kab-a');
        $this->getJson('/api/regions?lat=-6&lng=110.5')->assertJsonCount(0, 'regions');
    }
}
