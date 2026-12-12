<?php

use App\Services\Hazard\HazardFetcher;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Feed polling (BE-04). Run locally with `php artisan schedule:work`.
foreach (HazardFetcher::TASKS as $task => $minutes) {
    Schedule::command('geosiga:fetch', [$task])
        ->cron($minutes === 1 ? '* * * * *' : "*/{$minutes} * * * *")
        ->withoutOverlapping(10)
        ->runInBackground();
}

// Tasks run in the background so one slow task never holds schedule:run past the next minute (OPS-02);
// short mutex expiry so a killed task cannot block itself for a whole day.

// Alert pushes run on the database queue; drain it every minute without a long-lived worker.
Schedule::command('queue:work', ['--stop-when-empty', '--max-time=50'])->everyMinute()->withoutOverlapping(10)->runInBackground();

// PVMBG hazard map tiles (BE-15): once a day, agreed with the organisers; tiles stay cached on the server.
Schedule::command('geosiga:hazard-map')->dailyAt('02:30')->timezone('Asia/Jakarta')->withoutOverlapping()->runInBackground();
Schedule::command('geosiga:summarize-news')->everyTenMinutes()->withoutOverlapping(30)->runInBackground();
