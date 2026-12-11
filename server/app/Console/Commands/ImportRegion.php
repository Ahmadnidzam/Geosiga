<?php

namespace App\Console\Commands;

use App\Models\Region;
use Illuminate\Console\Command;

class ImportRegion extends Command
{
    protected $signature = 'geosiga:region {slug} {geojson : GeoJSON Feature file (OpenStreetMap boundary)}
        {--name= : Display name} {--province= : Province as written by BMKG, e.g. "Jawa Tengah"}
        {--volcano=* : MAGMA volcano names threatening this region}';

    protected $description = 'Create or update a pemda region from a GeoJSON boundary';

    public function handle(): int
    {
        $feature = json_decode((string) @file_get_contents($this->argument('geojson')), true);
        $geometry = $feature['geometry'] ?? null;
        if (! in_array($geometry['type'] ?? null, ['Polygon', 'MultiPolygon'], true)) {
            $this->error('File must be a GeoJSON Feature with a Polygon or MultiPolygon geometry.');

            return self::FAILURE;
        }

        $region = Region::updateOrCreate(['slug' => $this->argument('slug')], [
            'name' => $this->option('name') ?? $feature['properties']['name'] ?? $this->argument('slug'),
            'province' => (string) $this->option('province'),
            'boundary' => $geometry,
            'volcanoes' => $this->option('volcano'),
        ]);
        $this->info("Region {$region->slug} saved.");

        return self::SUCCESS;
    }
}
