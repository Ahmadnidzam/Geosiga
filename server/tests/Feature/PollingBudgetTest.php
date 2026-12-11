<?php

namespace Tests\Feature;

use App\Services\Hazard\HazardFetcher;
use Tests\TestCase;

// Scheduled MAGMA polling must stay well inside the official daily quota (Technical Provisions 3.1),
// leaving room for logins, 401 retries and manual checks.
class PollingBudgetTest extends TestCase
{
    public function test_scheduled_magma_requests_stay_under_85_percent_of_daily_quota(): void
    {
        $perDay = 24; // at most one login per hour (3.2)
        foreach (HazardFetcher::TASKS as $task => $minutes) {
            if (! str_starts_with($task, 'magma.')) {
                continue;
            }
            $requestsPerRun = $task === 'magma.volcano-report' ? count(config('magma.report_volcanoes')) : 1;
            $perDay += intdiv(1440, $minutes) * $requestsPerRun;
        }

        $this->assertLessThanOrEqual(0.85 * config('magma.limits.per_day'), $perDay, "MAGMA polling: {$perDay} requests/day");
    }
}
