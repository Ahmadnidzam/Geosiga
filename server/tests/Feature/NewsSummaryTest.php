<?php

namespace Tests\Feature;

use App\Models\NewsItem;
use App\Models\VolcanoStatus;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

// Keputusan "Peran AI": AI summarizes stored official report text only; checked like every AI output.
class NewsSummaryTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config(['services.zai.key' => 'k', 'services.zai.base_url' => 'https://zai.test/v4']);
        VolcanoStatus::create(['name' => 'Merapi', 'level' => 3, 'status' => 'Level III (Siaga)']);
        NewsItem::create(['kind' => 'laporan_aktivitas', 'external_id' => 'n1', 'title' => 'Laporan aktivitas Merapi 2026-12-10',
            'published_at' => now(), 'volcano_code' => 'MER',
            'content' => ['visual' => 'Guguran lava 2 kali, 1.900 m.', 'rekomendasi' => 'Tidak beraktivitas di sektor barat daya.']]);
    }

    private function aiSays(string $text): void
    {
        Http::fake(['zai.test/*' => Http::response(['choices' => [['message' => ['content' => json_encode(['ringkasan' => $text])]]]])]);
    }

    public function test_disabled_ai_makes_no_call(): void
    {
        Http::fake();
        $this->artisan('geosiga:summarize-news')->assertSuccessful();

        Http::assertNothingSent();
        $this->assertNull(NewsItem::sole()->ai_summary);
    }

    public function test_summary_stored_and_served_with_label(): void
    {
        config(['geosiga.ai.enabled' => true]);
        $this->aiSays('Merapi berstatus Level III (Siaga). Terjadi 2 guguran lava sejauh 1.900 m. Jangan beraktivitas di sektor barat daya.');

        $this->artisan('geosiga:summarize-news')->assertSuccessful();

        $news = $this->getJson('/api/news')->assertOk()->json('news.0');
        $this->assertStringContainsString('guguran lava', $news['ai_summary']);
        $this->assertStringContainsString('Ringkasan AI', $news['ai_summary_label']);
        Http::assertSent(fn ($r) => str_contains($r->body(), 'sektor barat daya'));
    }

    public function test_rejected_summary_is_not_stored(): void
    {
        config(['geosiga.ai.enabled' => true]);
        $this->aiSays('Merapi diperkirakan meletus besok dan statusnya naik ke Level IV (Awas).');

        $this->artisan('geosiga:summarize-news')->assertSuccessful();

        $this->assertNull(NewsItem::sole()->ai_summary);
    }
}
