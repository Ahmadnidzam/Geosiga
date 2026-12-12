<?php

namespace Tests\Feature;

use App\Services\Hazard\HazardFetcher;
use Illuminate\Console\Scheduling\CallbackEvent;
use Illuminate\Console\Scheduling\Schedule;
use Mockery;
use Tests\TestCase;

// Feeds are polled inside schedule:run, one PHP process per minute instead of one per task (OPS-02).
class ScheduleTest extends TestCase
{
    public function test_every_feed_is_scheduled_in_process_and_runs_the_fetcher(): void
    {
        $events = collect(app(Schedule::class)->events())
            ->filter(fn ($e) => $e instanceof CallbackEvent && str_starts_with((string) $e->description, 'geosiga:fetch '))
            ->keyBy('description');

        $this->assertEqualsCanonicalizing(
            array_map(fn ($t) => "geosiga:fetch {$t}", array_keys(HazardFetcher::TASKS)),
            $events->keys()->all(),
        );

        $fetcher = Mockery::mock(HazardFetcher::class);
        $fetcher->shouldReceive('run')->once()->with('magma.volcano-status')->andReturn(true);
        $this->app->instance(HazardFetcher::class, $fetcher);

        $events['geosiga:fetch magma.volcano-status']->withoutOverlapping(0)->run($this->app);
    }
}
