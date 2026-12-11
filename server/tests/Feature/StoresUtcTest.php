<?php

namespace Tests\Feature;

use App\Models\HazardAlert;
use App\Models\NewsItem;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

// Published times from MAGMA/BMKG carry WIB/WITA/WIT or an offset; they must keep their real instant.
class StoresUtcTest extends TestCase
{
    use RefreshDatabase;

    public function test_local_times_are_stored_as_the_same_instant(): void
    {
        $news = NewsItem::create(['kind' => 'k', 'external_id' => '1', 'title' => 't',
            'published_at' => Carbon::parse('2026-12-11 08:17', 'Asia/Makassar')]);
        $alert = HazardAlert::create(['kind' => 'weather', 'external_id' => '1', 'source' => 'BMKG', 'title' => 't',
            'published_at' => '2026-12-11T14:05:00+07:00', 'expires_at' => null]);

        $this->assertSame('2026-12-11T00:17:00+00:00', $news->fresh()->published_at->toIso8601String());
        $this->assertSame('2026-12-11T07:05:00+00:00', $alert->fresh()->published_at->toIso8601String());
        $this->assertNull($alert->fresh()->expires_at);
    }
}
