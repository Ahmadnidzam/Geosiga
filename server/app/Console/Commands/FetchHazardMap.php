<?php

namespace App\Console\Commands;

use App\Models\Region;
use App\Services\Hazard\HazardMap;
use Illuminate\Console\Command;

class FetchHazardMap extends Command
{
    protected $signature = 'geosiga:hazard-map';

    protected $description = 'Fetch PVMBG hazard map tiles (one zoom, region boxes only) into the server cache';

    public function handle(HazardMap $map): int
    {
        foreach (Region::all() as $region) {
            $done = $map->refresh($region);
            $this->line("{$region->slug}: ".json_encode($done));
        }

        return self::SUCCESS;
    }
}
