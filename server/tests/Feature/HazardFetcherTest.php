<?php

namespace Tests\Feature;

use App\Models\HazardAlert;
use App\Models\NewsItem;
use App\Models\SourceState;
use App\Models\VolcanoStatus;
use App\Services\Hazard\AlertRules;
use App\Services\Hazard\HazardFetcher;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

// Synthetic data shaped like the official responses; no real API calls.
class HazardFetcherTest extends TestCase
{
    use RefreshDatabase;

    private const MAGMA = 'https://magma.test/data';

    protected function setUp(): void
    {
        parent::setUp();
        config(['magma.base_url' => self::MAGMA, 'magma.app_id' => 'a', 'magma.secret_key' => 's']);
    }

    private function magma(array $routes): void
    {
        Http::fake([self::MAGMA.'/api/login/*' => Http::response(['token' => 't', 'expired_at' => now()->addDay()->toIso8601String()])] + $routes);
    }

    private function statusBody(int $level, string $status): array
    {
        return ['latest' => [['level' => $level, 'status' => $status, 'jumlah' => 1,
            'daftar_gunungapi' => [['name' => 'Contoh', 'date' => '2026-01-0'.$level]]]]];
    }

    public function test_volcano_status_stored_as_published_and_alerts_on_change(): void
    {
        $this->magma([self::MAGMA.'/api/v2/volcano/list/status-date' => Http::sequence()
            ->push($this->statusBody(3, 'Level III (Siaga)'))
            ->push($this->statusBody(3, 'Level III (Siaga)'))
            ->push($this->statusBody(2, 'Level II (Waspada)'))]);
        $fetcher = app(HazardFetcher::class);

        $this->assertTrue($fetcher->run('magma.volcano-status'));
        $this->assertTrue($fetcher->run('magma.volcano-status')); // unchanged: no duplicate alert
        $this->assertSame('Level III (Siaga)', VolcanoStatus::firstWhere('name', 'Contoh')->status);
        $this->assertSame(1, HazardAlert::count());
        $this->assertSame(2, HazardAlert::first()->tier);

        $fetcher->run('magma.volcano-status');
        $drop = HazardAlert::latest('id')->first();
        $this->assertSame('Level II (Waspada)', $drop->official_level);
        $this->assertStringContainsString('turun', $drop->title);
        $this->assertSame(1, $drop->tier);
        $this->assertNotNull(SourceState::find('magma.volcano-status')->fetched_at);
    }

    public function test_daily_date_change_is_not_a_new_alert_but_returning_to_a_level_is(): void
    {
        $body = fn (int $level, string $date) => ['latest' => [['level' => $level, 'status' => "Level {$level}", 'jumlah' => 1,
            'daftar_gunungapi' => [['name' => 'Merapi', 'date' => $date]]]]];
        $this->magma([self::MAGMA.'/api/v2/volcano/list/status-date' => Http::sequence()
            ->push($body(3, '2026-01-01'))->push($body(3, '2026-01-02'))
            ->push($body(2, '2026-01-02'))->push($body(3, '2026-01-02'))]);
        $fetcher = app(HazardFetcher::class);
        foreach (range(1, 4) as $_) {
            $this->assertTrue($fetcher->run('magma.volcano-status'));
        }

        $this->assertSame([2, 1, 2], HazardAlert::orderBy('id')->pluck('tier')->all());
        $this->assertEqualsWithDelta(-7.54, HazardAlert::first()->latitude, 0.01);
        // One active row per volcano, also long after the level was raised.
        $this->travel(30)->days();
        $this->getJson('/api/alerts?lat=-7.6&lng=110.6')->assertJsonCount(1, 'alerts')
            ->assertJsonPath('alerts.0.tier', 2)->assertJsonPath('alerts.0.for_you', true);
        $this->getJson('/api/alerts?lat=-6.2&lng=106.8')->assertJsonPath('alerts.0.for_you', false);
    }

    public function test_bmkg_quake_merges_and_keeps_highest_tier(): void
    {
        $quake = ['DateTime' => '2026-01-01T03:00:00+00:00', 'Coordinates' => '-7.5,110.4', 'Magnitude' => '6.0', 'Wilayah' => 'Contoh'];
        Http::fake([
            '*/autogempa.json' => Http::response(['Infogempa' => ['gempa' => $quake + ['Potensi' => 'Berpotensi tsunami']]]),
            '*/gempadirasakan.json' => Http::response(['Infogempa' => ['gempa' => [$quake + ['Dirasakan' => 'III Contoh']]]]),
        ]);

        app(HazardFetcher::class)->run('bmkg.earthquake');

        $alert = HazardAlert::sole();
        $this->assertSame(3, $alert->tier);
        $this->assertSame('III Contoh', $alert->area);
        $this->assertSame(-7.5, $alert->latitude);
    }

    public function test_bmkg_weather_reads_cap_once_per_warning(): void
    {
        $base = config('services.bmkg.nowcast_url');
        Http::fake([
            $base => Http::response('<rss><channel><item><title>Hujan</title><link>'.$base.'/X1_alert.xml</link><description>d</description><guid>g1</guid><pubDate>Thu, 01 Jan 2026 10:00:00 +0700</pubDate></item></channel></rss>'),
            $base.'/X1_alert.xml' => Http::response('<alert xmlns="urn:oasis:names:tc:emergency:cap:1.2"><info><event>Hujan</event><urgency>Immediate</urgency><severity>Severe</severity><certainty>Observed</certainty><effective>2026-01-01T10:00:00+07:00</effective><expires>2026-01-01T12:00:00+07:00</expires><area><areaDesc>Jawa Tengah</areaDesc><polygon>-8,110 -8,111 -7,111 -7,110 -8,110</polygon></area></info></alert>'),
        ]);
        $fetcher = app(HazardFetcher::class);

        $fetcher->run('bmkg.weather');
        $fetcher->run('bmkg.weather');

        $alert = HazardAlert::sole();
        $this->assertSame(2, $alert->tier);
        $this->assertSame('Severe', $alert->official_level);
        $this->assertSame('Jawa Tengah', $alert->area);
        Http::assertSentCount(3); // RSS twice, CAP once
        $alert->update(['published_at' => now(), 'expires_at' => now()->addHour()]);
        $this->getJson('/api/alerts?lat=-7.5&lng=110.5')->assertJsonPath('alerts.0.for_you', true)->assertJsonMissingPath('alerts.0.raw');
        $this->getJson('/api/alerts?lat=-7.5&lng=109.5')->assertJsonPath('alerts.0.for_you', false);
        $this->getJson('/api/map')->assertJsonPath('weather.0.polygons.0.0', [-8, 110]);
    }

    public function test_press_releases_become_news(): void
    {
        $this->magma([self::MAGMA.'/api/v2/press-release*' => Http::response(['data' => [[
            'id' => 'p1', 'title' => 'Laporan contoh', 'date' => '2026-01-01T00:00:00Z',
            'detail_url' => 'https://example.test/p1', 'volcano' => ['code' => 'TST', 'name' => 'Contoh'],
        ]]])]);

        app(HazardFetcher::class)->run('magma.press-release');

        $this->assertSame('TST', NewsItem::sole()->volcano_code);
        Http::assertSent(fn (Request $r) => str_contains($r->url(), 'limit=10'));
    }

    public function test_volcano_report_keeps_official_text(): void
    {
        config(['magma.report_volcanoes' => ['TST']]);
        $this->magma([self::MAGMA.'/api/v2/volcano/var/TST' => Http::response(['data' => [[
            'gunung_api' => ['nama' => 'Contoh'],
            'laporan_terakhir' => ['noticenumber' => '202601011800', 'tanggal' => '2026-01-01',
                'visual' => ['deskripsi' => 'Asap kawah nihil.', 'lainnya' => 'Guguran lava 1.900 m.'],
                'gempa' => ['deskripsi' => ['14 kali gempa Hybrid.']],
                'rekomendasi' => '1. Tidak beraktivitas di daerah potensi bahaya. Suhu 18&deg;C'],
            'url' => self::MAGMA.'/api/v2/volcano/var/TST/x',
            'share' => ['url' => 'https://example.test/laporan'],
        ]]])]);

        // Stored before the content column existed: the next fetch fills the text in.
        NewsItem::create(['kind' => 'laporan_aktivitas', 'external_id' => '202601011800',
            'title' => 'Laporan aktivitas Contoh 2026-01-01', 'url' => self::MAGMA.'/api/v2/volcano/var/TST/x', 'published_at' => '2026-01-01']);

        app(HazardFetcher::class)->run('magma.volcano-report');

        $news = NewsItem::sole();
        $this->assertSame('Laporan aktivitas Contoh 2026-01-01', $news->title);
        $this->assertSame('1. Tidak beraktivitas di daerah potensi bahaya. Suhu 18°C', $news->content['rekomendasi']);
        $this->assertSame('Asap kawah nihil. Guguran lava 1.900 m.', $news->content['visual']);
        $this->assertSame('https://example.test/laporan', $news->url); // public page, not the token-only API URL
    }

    public function test_failure_is_recorded_not_thrown(): void
    {
        $this->magma([self::MAGMA.'/*' => Http::response([], 500)]);

        $this->assertFalse(app(HazardFetcher::class)->run('magma.eruption'));
        $state = SourceState::find('magma.eruption');
        $this->assertNull($state->fetched_at);
        $this->assertStringContainsString('HTTP 500', $state->error);
    }

    public function test_alert_rules(): void
    {
        $this->assertNull(AlertRules::volcano(1));
        $this->assertSame(3, AlertRules::volcano(4));
        $this->assertFalse(AlertRules::tsunamiPotential('Tidak berpotensi tsunami'));
        $this->assertNull(AlertRules::earthquake('Tidak berpotensi tsunami', ''));
        $this->assertSame(1, AlertRules::weather('Moderate'));
        $this->assertNull(AlertRules::weather('Minor'));
    }
}
