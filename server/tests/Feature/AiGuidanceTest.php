<?php

namespace Tests\Feature;

use App\Models\GuidanceTemplate;
use App\Models\HazardAlert;
use App\Models\NewsItem;
use App\Models\Region;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use Tests\TestCase;

// Keputusan "Arahan AI (diubah)": AI writes steps only from valid material and cites it.
class AiGuidanceTest extends TestCase
{
    use RefreshDatabase;

    private HazardAlert $alert;

    protected function setUp(): void
    {
        parent::setUp();
        Queue::fake();
        GuidanceTemplate::create(['kind' => 'volcano', 'tier' => 2, 'title' => 'Siaga', 'steps' => ['Siapkan tas siaga.', 'Menuju titik kumpul.'],
            'source' => 'BNPB', 'source_url' => 'https://bnpb.example', 'is_example' => true]);
        $region = Region::create(['slug' => 'r', 'name' => 'Kabupaten R', 'province' => 'P', 'volcanoes' => ['Merapi'], 'boundary' => ['type' => 'Polygon', 'coordinates' => []]]);
        $region->assemblyPoints()->create(['name' => 'Balai Desa Krinjing', 'latitude' => -7.5, 'longitude' => 110.4]);
        $region->localGuides()->create(['kind' => 'volcano', 'title' => 'Jalur Dukun', 'body' => 'Warga Dukun mengungsi lewat jalan desa ke barat.']);
        // Earlier period of the same date, stored first: must not be picked.
        NewsItem::create(['kind' => 'laporan_aktivitas', 'external_id' => '202612100600', 'title' => 'Laporan aktivitas Merapi 2026-12-10',
            'url' => 'https://magma.example/lama', 'published_at' => '2026-12-10', 'content' => ['rekomendasi' => 'Periode lama.']]);
        NewsItem::create(['kind' => 'laporan_aktivitas', 'external_id' => '202612101200', 'title' => 'Laporan aktivitas Merapi 2026-12-10',
            'url' => 'https://magma.example/laporan', 'published_at' => '2026-12-10',
            'content' => ['rekomendasi' => 'Tidak beraktivitas di sektor barat daya sejauh 7 km dari puncak.']]);
        $this->alert = HazardAlert::create(['kind' => 'volcano', 'external_id' => 'Merapi:3:d', 'source' => 'MAGMA', 'tier' => 2,
            'official_level' => 'Level III (Siaga)', 'title' => 'Merapi: Level III (Siaga)', 'area' => 'Merapi', 'published_at' => now()]);
        config(['services.zai.key' => 'k', 'services.zai.base_url' => 'https://zai.test/v4']);
    }

    private function aiSays(array $steps, int $status = 200): void
    {
        Http::fake(['zai.test/*' => Http::response(['choices' => [['message' => ['content' => json_encode(['langkah' => $steps])]]]], $status)]);
    }

    private function guidance(): array
    {
        return $this->getJson("/api/alerts/{$this->alert->id}/guidance?region=r")->assertOk()->json('guidance');
    }

    public function test_quake_with_tsunami_potential_gets_tsunami_steps(): void
    {
        Http::fake();
        foreach ([['earthquake', 1, 'Lindungi kepala.'], ['tsunami', 3, 'Segera ke tempat tinggi.']] as [$kind, $tier, $step]) {
            GuidanceTemplate::create(['kind' => $kind, 'tier' => $tier, 'title' => $kind, 'steps' => [$step],
                'source' => 'BNPB', 'source_url' => null, 'is_example' => true]);
        }
        foreach ([1 => 'Lindungi kepala.', 3 => 'Segera ke tempat tinggi.'] as $tier => $step) {
            $this->alert = HazardAlert::create(['kind' => 'earthquake', 'external_id' => "q{$tier}", 'source' => 'BMKG', 'tier' => $tier,
                'title' => 'Gempa', 'published_at' => now()]);
            $this->assertSame([$step], $this->guidance()['steps']);
        }
    }

    public function test_template_when_ai_disabled_and_no_call_made(): void
    {
        Http::fake();
        $g = $this->guidance();

        $this->assertSame('template', $g['mode']);
        $this->assertSame(['Siapkan tas siaga.', 'Menuju titik kumpul.'], $g['steps']);
        $this->assertStringContainsString('CONTOH', $g['label']);
        Http::assertNothingSent();
    }

    public function test_ai_writes_steps_from_official_recommendation_and_cites_sources(): void
    {
        config(['geosiga.ai.enabled' => true]);
        $this->aiSays([
            ['teks' => 'Jangan beraktivitas di sektor barat daya sejauh 7 km dari puncak Merapi.', 'sumber' => ['S2']],
            ['teks' => 'Siapkan tas siaga, lalu ikuti rute ke titik aman di aplikasi lewat jalan desa ke barat.', 'sumber' => ['S1', 'P1']],
        ]);

        $g = $this->guidance();
        $this->assertSame('ai', $g['mode']);
        $this->assertCount(2, $g['steps']);
        $this->assertSame([['S2'], ['S1', 'P1']], $g['step_sources']);
        $this->assertSame(['S2', 'S1', 'P1'], array_column($g['sources'], 'id'));
        $this->assertStringContainsString('Rekomendasi resmi PVMBG', $g['source']);
        $this->assertStringContainsString('Disusun AI', $g['label']);
        // Material sent: official recommendation, template, pemda guide; never assembly points or coordinates.
        Http::assertSent(fn ($r) => str_contains($r->body(), 'sektor barat daya') && str_contains($r->body(), 'Jalur Dukun')
            && str_contains($r->body(), 'Level III (Siaga)') && ! str_contains($r->body(), 'Krinjing') && ! str_contains($r->body(), 'latitude')
            && $r['reasoning_effort'] === 'low' && ! str_contains($r->body(), 'Periode lama'));
    }

    public function test_steps_follow_the_newest_recommendation_and_ai_runs_once_per_material(): void
    {
        config(['geosiga.ai.enabled' => true]);
        $this->aiSays([['teks' => 'Siapkan tas siaga.', 'sumber' => ['S1']]]);
        $this->guidance();
        $this->travel(5)->hours();
        $this->guidance();
        Http::assertSentCount(1);

        NewsItem::create(['kind' => 'laporan_aktivitas', 'external_id' => '202612110600', 'title' => 'Laporan aktivitas Merapi 2026-12-11',
            'url' => 'https://magma.example/baru', 'published_at' => '2026-12-11', 'content' => ['rekomendasi' => 'Radius baru 5 km.']]);
        $this->guidance();
        Http::assertSentCount(2);
        Http::assertSent(fn ($r) => str_contains($r->body(), 'Radius baru 5 km.'));
    }

    public function test_failed_ai_is_tried_again_soon(): void
    {
        config(['geosiga.ai.enabled' => true]);
        Http::fake(['zai.test/*' => Http::sequence()->pushStatus(500)
            ->push(['choices' => [['message' => ['content' => json_encode(['langkah' => [['teks' => 'Siapkan tas siaga.', 'sumber' => ['S1']]]])]]]])]);
        $this->assertSame('template', $this->guidance()['mode']);
        $this->travel(11)->minutes();
        $this->assertSame('ai', $this->guidance()['mode']);
    }

    public function test_rejected_ai_output_falls_back_to_template(): void
    {
        config(['geosiga.ai.enabled' => true]);
        foreach ([
            [['teks' => 'Langkah tanpa sumber.']],                                           // no source
            [['teks' => 'Mengungsi ke stadion.', 'sumber' => ['S9']]],                       // unknown source
            [['teks' => 'Status naik ke Level IV (Awas), segera pergi.', 'sumber' => ['S2']]], // changed status
            [['teks' => 'Gunung diperkirakan meletus malam ini.', 'sumber' => ['S2']]],        // prediction
            [['teks' => 'A', 'sumber' => ['S1']], ['teks' => 'A', 'sumber' => ['S1']]],        // repeated
            array_fill(0, 8, ['teks' => 'x', 'sumber' => ['S1']]),                             // too many
        ] as $i => $bad) {
            cache()->flush();
            $this->aiSays($bad);
            $this->assertSame('template', $this->guidance()['mode'], "case {$i}");
        }

        cache()->flush();
        $this->aiSays([], 500);
        $this->assertSame('template', $this->guidance()['mode']);
    }

    public function test_official_level_verbatim_is_allowed(): void
    {
        config(['geosiga.ai.enabled' => true]);
        $this->aiSays([['teks' => 'Merapi berstatus Level III (Siaga). Siapkan tas siaga.', 'sumber' => ['S1']]]);

        $this->assertSame('ai', $this->guidance()['mode']);
    }
}
