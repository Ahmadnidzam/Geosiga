<?php

use App\Services\Hazard\HazardFetcher;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Feed polling (BE-04). Run locally with `php artisan schedule:work`.
// Runs inside schedule:run instead of one `geosiga:fetch` process per task: on the 1-CPU VPS every PHP boot
// costs seconds of CPU and per-task processes piled up (OPS-02). `geosiga:fetch` stays for manual runs.
// Short mutex expiry so a killed run cannot block a feed for a whole day.
foreach (HazardFetcher::TASKS as $task => $minutes) {
    Schedule::call(fn (HazardFetcher $fetcher) => $fetcher->run($task))
        ->name("geosiga:fetch {$task}")
        ->cron($minutes === 1 ? '* * * * *' : "*/{$minutes} * * * *")
        ->withoutOverlapping(10);
}

// Alert pushes run on the database queue; drain it every minute without a long-lived worker.
Schedule::command('queue:work', ['--stop-when-empty', '--max-time=50'])->everyMinute()->withoutOverlapping(10);

// PVMBG hazard map tiles (BE-15): once a day, agreed with the organisers; tiles stay cached on the server.
Schedule::command('geosiga:hazard-map')->dailyAt('02:30')->timezone('Asia/Jakarta')->withoutOverlapping()->runInBackground();
Schedule::command('geosiga:summarize-news')->everyTenMinutes()->withoutOverlapping(30)->runInBackground();
