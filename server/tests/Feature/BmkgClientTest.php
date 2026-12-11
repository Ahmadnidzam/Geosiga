<?php

namespace Tests\Feature;

use App\Services\Bmkg\BmkgClient;
use Illuminate\Support\Facades\Http;
use RuntimeException;
use Tests\TestCase;

// Synthetic data shaped like BMKG open data; no real requests.
class BmkgClientTest extends TestCase
{
    private const QUAKE = [
        'Tanggal' => '01 Jan 2026', 'Jam' => '10:00:00 WIB', 'DateTime' => '2026-01-01T03:00:00+00:00',
        'Coordinates' => '-7.5,110.4', 'Magnitude' => '4.0', 'Kedalaman' => '10 km',
        'Wilayah' => 'Contoh wilayah', 'Dirasakan' => 'III Contoh',
    ];

    public function test_latest_and_felt_quakes(): void
    {
        Http::fake([
            '*/autogempa.json' => Http::response(['Infogempa' => ['gempa' => self::QUAKE]]),
            '*/gempadirasakan.json' => Http::response(['Infogempa' => ['gempa' => [self::QUAKE, self::QUAKE]]]),
        ]);
        $client = app(BmkgClient::class);

        $this->assertSame('4.0', $client->latestQuake()['Magnitude']);
        $this->assertCount(2, $client->feltQuakes());
    }

    public function test_weather_warnings_from_rss(): void
    {
        Http::fake(['*/alerts/nowcast/id' => Http::response(<<<'XML'
            <?xml version="1.0" encoding="UTF-8"?>
            <rss version="2.0"><channel><title>Contoh</title>
              <item><title>Hujan Lebat di Jawa Tengah</title><link>https://example.test/CJT1_alert.xml</link>
                <description>Contoh deskripsi</description><guid>g-1</guid><pubDate>Thu, 01 Jan 2026 10:00:00 +0700</pubDate></item>
            </channel></rss>
            XML)]);

        $warnings = app(BmkgClient::class)->weatherWarnings();

        $this->assertSame('Hujan Lebat di Jawa Tengah', $warnings[0]['title']);
        $this->assertSame('g-1', $warnings[0]['guid']);
    }

    public function test_bad_bodies_throw(): void
    {
        Http::fake([
            '*/autogempa.json' => Http::response('not json'),
            '*/alerts/nowcast/id' => Http::response('<html>'),
        ]);
        $client = app(BmkgClient::class);

        foreach ([fn () => $client->latestQuake(), fn () => $client->weatherWarnings()] as $call) {
            try {
                $call();
                $this->fail('Expected RuntimeException');
            } catch (RuntimeException) {
                $this->addToAssertionCount(1);
            }
        }
    }

    public function test_local_per_minute_quota(): void
    {
        config(['services.bmkg.per_minute' => 1]);
        Http::fake(['*' => Http::response(['Infogempa' => ['gempa' => self::QUAKE]])]);
        $client = app(BmkgClient::class);
        $client->latestQuake();

        $this->expectExceptionMessage('per-minute quota');
        $client->latestQuake();
    }
}
