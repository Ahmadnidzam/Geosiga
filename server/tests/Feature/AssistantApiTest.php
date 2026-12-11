<?php

namespace Tests\Feature;

use App\Models\HazardAlert;
use App\Models\NewsItem;
use App\Models\Region;
use App\Models\VolcanoStatus;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use Tests\TestCase;

class AssistantApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Queue::fake();
        Region::create(['slug' => 'r', 'name' => 'Kabupaten R', 'province' => 'P', 'volcanoes' => ['Merapi'], 'boundary' => ['type' => 'Polygon', 'coordinates' => []]])
            ->assemblyPoints()->create(['name' => 'Balai Desa Krinjing', 'latitude' => -7.5, 'longitude' => 110.4]);
        VolcanoStatus::create(['name' => 'Merapi', 'level' => 3, 'status' => 'Level III (Siaga)', 'valid_from' => now()]);
        HazardAlert::create(['kind' => 'volcano', 'external_id' => 'Merapi:3:d', 'source' => 'MAGMA', 'tier' => 2,
            'official_level' => 'Level III (Siaga)', 'title' => 'Merapi', 'published_at' => now()]);
        NewsItem::create(['kind' => 'laporan_aktivitas', 'external_id' => '202612101200', 'title' => 'Laporan aktivitas Merapi 2026-12-10',
            'published_at' => '2026-12-10', 'content' => ['rekomendasi' => 'Tidak beraktivitas di Sungai Boyong sejauh 5 km.']]);
        config(['services.zai.key' => 'k', 'services.zai.base_url' => 'https://zai.test/v4']);
    }

    private function aiSays(array $out): void
    {
        Http::fake(['zai.test/*' => Http::response(['choices' => [['message' => ['content' => json_encode($out)]]]])]);
    }

    private function ask(string $q = 'Merapi sekarang bagaimana?'): array
    {
        return $this->postJson('/api/assistant/ask', ['question' => $q, 'region' => 'r'])->assertOk()->json();
    }

    public function test_unavailable_without_call_when_ai_disabled(): void
    {
        Http::fake();
        $this->assertSame('unavailable', $this->ask()['mode']);
        Http::assertNothingSent();
    }

    public function test_answers_from_official_context_only(): void
    {
        config(['geosiga.ai.enabled' => true]);
        $this->aiSays(['dijawab' => true, 'jawaban' => 'Merapi berstatus Level III (Siaga). Titik kumpul: Balai Desa Krinjing.', 'sumber' => ['MAGMA Indonesia, PVMBG']]);

        $r = $this->ask();
        $this->assertSame('ai', $r['mode']);
        $this->assertStringContainsString('Level III (Siaga)', $r['answer']);
        $this->assertStringContainsString('bukan kanal peringatan resmi', $r['meta']['disclaimer']);

        Http::assertSent(function (Request $req) {
            $body = json_encode($req->data());

            // Shared rules and official data go out; never credentials or coordinates.
            // Latest PVMBG recommendation is included; times are WIB; the status date is not called "since".
            return str_contains($body, 'DILARANG') && str_contains($body, 'Balai Desa Krinjing')
                && str_contains($body, 'Sungai Boyong') && str_contains($body, ' WIB') && str_contains($body, 'tanggal_data_status')
                && ! str_contains($body, '110.4') && ! str_contains($body, (string) config('magma.secret_key') ?: 'no-secret-set');
        });
    }

    public function test_other_status_or_prediction_is_rejected(): void
    {
        config(['geosiga.ai.enabled' => true]);
        $this->aiSays(['dijawab' => true, 'jawaban' => 'Merapi diperkirakan naik ke Level IV (Awas) besok.']);

        $this->assertSame('unavailable', $this->ask()['mode']);
    }

    public function test_not_in_data_is_unavailable(): void
    {
        config(['geosiga.ai.enabled' => true]);
        $this->aiSays(['dijawab' => false, 'jawaban' => '']);

        $this->assertSame('unavailable', $this->ask('Siapa presiden pertama?')['mode']);
    }

    public function test_app_and_server_share_identical_rules(): void
    {
        $app = base_path('../mobile/assets/ai/aturan-ai.md');
        if (! file_exists($app)) {
            $this->markTestSkipped('mobile/ not present in this checkout');
        }
        $this->assertSame(file_get_contents(resource_path('ai/aturan-ai.md')), file_get_contents($app));
    }
}
