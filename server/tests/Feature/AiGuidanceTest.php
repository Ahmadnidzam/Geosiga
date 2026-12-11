<?php

namespace Tests\Feature;

use App\Models\GuidanceTemplate;
use App\Models\HazardAlert;
use App\Models\Region;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use Tests\TestCase;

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
        Region::create(['slug' => 'r', 'name' => 'Kabupaten R', 'province' => 'P', 'volcanoes' => ['Merapi'], 'boundary' => ['type' => 'Polygon', 'coordinates' => []]])
            ->assemblyPoints()->create(['name' => 'Balai Desa Krinjing', 'latitude' => -7.5, 'longitude' => 110.4]);
        $this->alert = HazardAlert::create(['kind' => 'volcano', 'external_id' => 'Merapi:3:d', 'source' => 'MAGMA', 'tier' => 2,
            'official_level' => 'Level III (Siaga)', 'title' => 'Merapi', 'published_at' => now()]);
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

    public function test_template_when_ai_disabled_and_no_call_made(): void
    {
        Http::fake();
        $g = $this->guidance();

        $this->assertSame('template', $g['mode']);
        $this->assertSame(['Siapkan tas siaga.', 'Menuju titik kumpul.'], $g['steps']);
        $this->assertStringContainsString('CONTOH', $g['label']);
        Http::assertNothingSent();
    }

    public function test_ai_may_reorder_and_add_location_detail(): void
    {
        config(['geosiga.ai.enabled' => true]);
        $this->aiSays([['dari' => 2, 'teks' => 'Menuju titik kumpul Balai Desa Krinjing.'], ['dari' => 1, 'teks' => 'Siapkan tas siaga.']]);

        $g = $this->guidance();
        $this->assertSame('ai', $g['mode']);
        $this->assertSame('Menuju titik kumpul Balai Desa Krinjing.', $g['steps'][0]);
        Http::assertSent(fn ($r) => str_contains($r->body(), 'Level III (Siaga)') && ! str_contains($r->body(), 'latitude'));
    }

    public function test_rejected_ai_output_falls_back_to_template(): void
    {
        config(['geosiga.ai.enabled' => true]);
        foreach ([
            [['dari' => 3, 'teks' => 'Langkah baru.']],                                  // not in template
            [['dari' => 1, 'teks' => 'Status naik ke Level IV (Awas), segera pergi.']],  // changed status
            [['dari' => 1, 'teks' => 'Gunung diperkirakan meletus malam ini.']],          // prediction
            [['dari' => 1, 'teks' => 'A'], ['dari' => 1, 'teks' => 'B']],                  // duplicate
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
        $this->aiSays([['dari' => 1, 'teks' => 'Merapi berstatus Level III (Siaga). Siapkan tas siaga.']]);

        $this->assertSame('ai', $this->guidance()['mode']);
    }
}
