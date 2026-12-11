<?php

namespace Tests\Feature;

use App\Models\HazardAlert;
use App\Models\NewsItem;
use App\Models\SourceState;
use App\Models\VolcanoStatus;
use Database\Seeders\GuidanceTemplateSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class HazardApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_status_is_verbatim_with_source_and_disclaimer(): void
    {
        VolcanoStatus::create(['name' => 'Contoh', 'level' => 3, 'status' => 'Level III (Siaga)', 'valid_from' => '2026-01-01']);
        SourceState::create(['key' => 'magma.volcano-status', 'fetched_at' => now()]);

        $this->getJson('/api/status')->assertOk()
            ->assertJsonPath('volcanoes.0.status', 'Level III (Siaga)')
            ->assertJsonPath('meta.source', 'Sumber: MAGMA Indonesia, PVMBG')
            ->assertJsonPath('meta.stale', false)
            ->assertJsonStructure(['meta' => ['disclaimer', 'feeds' => ['magma.volcano-status' => ['fetched_at', 'stale']]]]);
    }

    public function test_old_fetch_is_flagged_stale(): void
    {
        SourceState::create(['key' => 'magma.volcano-status', 'fetched_at' => now()->subHour()]);

        $this->getJson('/api/status')->assertJsonPath('meta.stale', true);
    }

    public function test_never_fetched_is_stale(): void
    {
        $this->getJson('/api/news')->assertJsonPath('meta.stale', true)->assertJsonPath('news', []);
    }

    public function test_alerts_hide_expired_and_old_and_raw(): void
    {
        $base = ['source' => 'BMKG', 'title' => 't', 'raw' => ['secret' => 'x']];
        HazardAlert::create($base + ['kind' => 'weather', 'external_id' => 'live', 'tier' => 1, 'published_at' => now()]);
        HazardAlert::create($base + ['kind' => 'weather', 'external_id' => 'expired', 'tier' => 2, 'published_at' => now(), 'expires_at' => now()->subMinute()]);
        HazardAlert::create($base + ['kind' => 'earthquake', 'external_id' => 'old', 'tier' => 1, 'published_at' => now()->subDays(5)]);
        HazardAlert::create($base + ['kind' => 'volcano', 'external_id' => 'v', 'tier' => 2, 'published_at' => now()->subMonths(2)]);

        $res = $this->getJson('/api/alerts')->assertOk()->assertJsonCount(2, 'alerts');
        $this->assertSame('volcano', $res->json('alerts.0.kind')); // highest tier first
        $this->assertStringNotContainsString('secret', $res->getContent());
    }

    public function test_news_latest_first(): void
    {
        NewsItem::create(['kind' => 'laporan_khusus', 'external_id' => '1', 'title' => 'lama', 'published_at' => now()->subDay()]);
        NewsItem::create(['kind' => 'laporan_khusus', 'external_id' => '2', 'title' => 'baru', 'published_at' => now()]);

        $this->getJson('/api/news')->assertJsonPath('news.0.title', 'baru');
    }

    public function test_guidance_seed_is_marked_example_with_source(): void
    {
        $this->seed(GuidanceTemplateSeeder::class);

        $res = $this->getJson('/api/guidance')->assertOk()->assertJsonCount(8, 'templates');
        foreach ($res->json('templates') as $t) {
            $this->assertTrue($t['is_example']);
            $this->assertStringContainsString('BNPB', $t['source']);
            $this->assertNotEmpty($t['steps']);
        }
    }
}
