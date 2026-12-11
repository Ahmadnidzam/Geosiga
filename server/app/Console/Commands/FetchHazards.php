<?php

namespace App\Console\Commands;

use App\Services\Hazard\HazardFetcher;
use Illuminate\Console\Command;

class FetchHazards extends Command
{
    protected $signature = 'geosiga:fetch {task : One of HazardFetcher::TASKS}';

    protected $description = 'Fetch one MAGMA/BMKG feed, detect changes and store alerts and news';

    public function handle(HazardFetcher $fetcher): int
    {
        $ok = $fetcher->run($this->argument('task'));
        $this->line($ok ? 'ok' : 'failed (see source_states and log)');

        return $ok ? self::SUCCESS : self::FAILURE;
    }
}
