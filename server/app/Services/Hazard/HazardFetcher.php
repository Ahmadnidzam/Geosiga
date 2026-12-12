<?php

namespace App\Services\Hazard;

use App\Models\HazardAlert;
use App\Models\NewsItem;
use App\Models\SourceState;
use App\Models\VolcanoStatus;
use App\Services\Bmkg\BmkgClient;
use App\Services\Magma\MagmaClient;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use InvalidArgumentException;
use RuntimeException;
use Throwable;

// Scheduled feed fetching (BE-04), change detection and tiers (BE-05), official releases as news (BE-10).
// Only endpoints listed in the official MAGMA API documentation are used.
class HazardFetcher
{
    /**
     * Task => interval in minutes. MAGMA budget: 1,440 x 2 + 480 + 288 x 2 + 288 per
     * report volcano + ≤24 logins ≈ 4,250 requests/day of the 5,000 allowed
     * (Technical Provisions 3.1); PollingBudgetTest keeps it under 85%.
     */
    public const TASKS = [
        'magma.volcano-status' => 1,
        'magma.eruption' => 1,
        'magma.ground-movement' => 3,
        'magma.press-release' => 5,
        'magma.earthquake-review' => 5,
        'magma.volcano-report' => 5,
        'bmkg.earthquake' => 1,
        'bmkg.weather' => 1,
    ];

    /** Data is stale after three missed polls, minimum 5 minutes (Technical Provisions 8.4). */
    public static function maxAgeMinutes(string $task): int
    {
        return max(5, 3 * self::TASKS[$task]);
    }

    private const ZONES = ['WIB' => 'Asia/Jakarta', 'WITA' => 'Asia/Makassar', 'WIT' => 'Asia/Jayapura'];

    public function __construct(private MagmaClient $magma, private BmkgClient $bmkg) {}

    /** Run one task and record its outcome; failures never throw, so other tasks keep running. */
    public function run(string $task): bool
    {
        $job = match ($task) {
            'magma.volcano-status' => $this->volcanoStatus(...),
            'magma.eruption' => $this->eruption(...),
            'magma.ground-movement' => $this->groundMovement(...),
            'magma.press-release' => $this->pressRelease(...),
            'magma.earthquake-review' => $this->earthquakeReview(...),
            'magma.volcano-report' => $this->volcanoReport(...),
            'bmkg.earthquake' => $this->bmkgEarthquake(...),
            'bmkg.weather' => $this->bmkgWeather(...),
            default => throw new InvalidArgumentException("Unknown task {$task}"),
        };

        try {
            $job();
            SourceState::updateOrCreate(['key' => $task], ['fetched_at' => now(), 'error' => null, 'error_at' => null]);

            return true;
        } catch (Throwable $e) {
            SourceState::updateOrCreate(['key' => $task], ['error' => Str::limit($e->getMessage(), 250), 'error_at' => now()]);
            report($e);

            return false;
        }
    }

    private function volcanoStatus(): void
    {
        $groups = $this->magma->get('api/v2/volcano/list/status-date')['latest'] ?? null;
        if (! is_array($groups) || $groups === []) {
            throw new RuntimeException('MAGMA status-date: unexpected shape');
        }

        foreach ($groups as $group) {
            $level = (int) $group['level'];
            $status = (string) $group['status'];

            foreach ($group['daftar_gunungapi'] ?? [] as $volcano) {
                $name = trim((string) $volcano['name']);
                $date = $volcano['date'] ?? null;
                $previous = VolcanoStatus::firstWhere('name', $name);
                VolcanoStatus::updateOrCreate(['name' => $name], ['level' => $level, 'status' => $status, 'valid_from' => $date]);

                // Alert on every level >= II and on any drop (users get the all-clear guidance).
                $dropped = $previous !== null && $previous->level > $level;
                if ($level < 2 && ! $dropped) {
                    continue;
                }
                // MAGMA moves `date` forward daily while the level stays; only a level change is a new alert.
                $last = HazardAlert::where('kind', 'volcano')->where('area', $name)->latest('id')->first();
                if ($last !== null && (int) (explode(':', $last->external_id)[1] ?? 0) === $level) {
                    continue;
                }
                [$lat, $lng] = Volcanoes::point($name) ?? [null, null];
                HazardAlert::create([
                    'kind' => 'volcano',
                    // The same level can come back later the same day, so the id ends with the detection time.
                    'external_id' => "{$name}:{$level}:".now()->format('YmdHisv'),
                    'latitude' => $lat,
                    'longitude' => $lng,
                    'source' => 'MAGMA',
                    'tier' => AlertRules::volcano($level),
                    'official_level' => $status,
                    'title' => $dropped ? "Tingkat aktivitas {$name} turun: {$status}" : "{$name}: {$status}",
                    'area' => $name,
                    'published_at' => $date ? Carbon::parse($date, 'Asia/Jakarta') : now(),
                ]);
            }
        }
    }

    private function groundMovement(): void
    {
        $data = $this->magma->get('api/v2/ground-movement/latest')['data'] ?? null;
        $report = $data['laporan'] ?? null;
        if (! is_array($report) || empty($report['id'])) {
            throw new RuntimeException('MAGMA ground-movement: unexpected shape');
        }

        $published = $this->time($report['iso_datetime'] ?? null, $report['local_datetime'] ?? null, $report['time_zone'] ?? null);
        $url = $data['share']['url'] ?? null;
        HazardAlert::firstOrCreate(['kind' => 'ground_movement', 'external_id' => $report['id']], [
            'source' => 'MAGMA',
            'tier' => AlertRules::groundMovement(),
            'title' => $report['judul'],
            'description' => $report['deskripsi'] ?? null,
            'area' => $report['judul'],
            'url' => $url,
            'published_at' => $published,
            'raw' => $data,
        ]);
        $this->news('tanggapan_gerakan_tanah', $report['id'], $report['judul'], $url, $published);
    }

    private function eruption(): void
    {
        $data = $this->magma->get('api/v2/volcano/ven/latest')['data'] ?? null;
        if (! is_array($data) || empty($data['id'])) {
            throw new RuntimeException('MAGMA ven/latest: unexpected shape');
        }

        $this->news(
            'pemberitahuan_letusan',
            $data['id'],
            "Pemberitahuan letusan {$data['nama_gunung_api']}",
            $data['share']['url'] ?? null,
            $this->time($data['iso_datetime'] ?? null, $data['local_datetime'] ?? null, $data['time_zone'] ?? null),
            $data['code_ga'] ?? null,
        );
    }

    private function pressRelease(): void
    {
        $items = $this->magma->get('api/v2/press-release', ['page' => 1, 'limit' => 10])['data'] ?? null;
        if (! is_array($items)) {
            throw new RuntimeException('MAGMA press-release: unexpected shape');
        }

        foreach ($items as $item) {
            $this->news('laporan_khusus', $item['id'], $item['title'], $item['detail_url'] ?? null,
                Carbon::parse($item['date']), $item['volcano']['code'] ?? null);
        }
    }

    private function earthquakeReview(): void
    {
        $data = $this->magma->get('api/v2/earthquake-tsunami/latest')['data'] ?? null;
        if (! is_array($data) || empty($data['id'])) {
            throw new RuntimeException('MAGMA earthquake-tsunami/latest: unexpected shape');
        }

        // Public page only: data.url is the token-only API endpoint, useless to citizens.
        $this->news('kajian_gempa', $data['id'], $data['judul'], $data['share']['url'] ?? null,
            $this->time(null, $data['local_datetime'] ?? $data['date'] ?? null, $data['time_zone'] ?? null));
    }

    private function volcanoReport(): void
    {
        foreach (config('magma.report_volcanoes') as $code) {
            $latest = $this->magma->get('api/v2/volcano/var/'.rawurlencode($code))['data'][0] ?? null;
            $report = $latest['laporan_terakhir'] ?? null;
            if (! is_array($report) || empty($report['noticenumber'])) {
                throw new RuntimeException("MAGMA var/{$code}: unexpected shape");
            }

            $name = $latest['gunung_api']['nama'] ?? $code;
            // Official text kept for AI summaries and steps; never shown as our own words.
            $content = array_filter([
                'visual' => $this->plain(($report['visual']['deskripsi'] ?? '').' '.($report['visual']['lainnya'] ?? '')),
                'gempa' => $this->plain(implode(' ', (array) ($report['gempa']['deskripsi'] ?? []))),
                'rekomendasi' => $this->plain((string) ($report['rekomendasi'] ?? '')),
            ]);
            $this->news('laporan_aktivitas', $report['noticenumber'], "Laporan aktivitas {$name} {$report['tanggal']}",
                $latest['share']['url'] ?? $latest['url'] ?? null, Carbon::parse($report['tanggal'], 'Asia/Jakarta'), $code, $content);
        }
    }

    private function bmkgEarthquake(): void
    {
        $this->storeQuake($this->bmkg->latestQuake());
        foreach ($this->bmkg->feltQuakes() as $quake) {
            $this->storeQuake($quake);
        }
    }

    private function storeQuake(array $quake): void
    {
        $potensi = (string) ($quake['Potensi'] ?? '');
        $felt = (string) ($quake['Dirasakan'] ?? '');
        [$lat, $lng] = array_pad(array_map('floatval', explode(',', (string) ($quake['Coordinates'] ?? ''))), 2, null);

        // autogempa (with Potensi) and gempadirasakan describe the same event: merge, never lower the tier.
        $alert = HazardAlert::firstOrNew(['kind' => 'earthquake', 'external_id' => $quake['DateTime']]);
        $alert->fill([
            'source' => 'BMKG',
            'official_level' => "M {$quake['Magnitude']}",
            'title' => "Gempa M {$quake['Magnitude']} {$quake['Wilayah']}",
            'latitude' => $lat,
            'longitude' => $lng,
            'published_at' => Carbon::parse($quake['DateTime']),
            'raw' => array_merge($alert->raw ?? [], $quake),
        ]);
        if ($potensi !== '') {
            $alert->description = $potensi;
        }
        if ($felt !== '') {
            $alert->area = $felt;
        }
        $alert->tier = max($alert->tier ?? 0, AlertRules::earthquake($potensi, $felt) ?? 0) ?: null;
        $alert->save();
    }

    private function bmkgWeather(): void
    {
        foreach ($this->bmkg->weatherWarnings() as $warning) {
            if ($warning['guid'] === '' || HazardAlert::where(['kind' => 'weather', 'external_id' => $warning['guid']])->exists()) {
                continue;
            }

            $cap = $this->bmkg->capAlert($warning['link']);
            HazardAlert::create([
                'kind' => 'weather',
                'external_id' => $warning['guid'],
                'source' => 'BMKG',
                'tier' => AlertRules::weather($cap['severity']),
                'official_level' => $cap['severity'],
                'title' => $warning['title'],
                'description' => $warning['description'],
                'area' => implode(', ', $cap['areas']),
                'url' => $warning['link'],
                'published_at' => Carbon::parse($cap['effective'] ?: $warning['published_at']),
                'expires_at' => $cap['expires'] !== '' ? Carbon::parse($cap['expires']) : null,
                'raw' => $cap,
            ]);
        }
    }

    private function news(string $kind, string $id, string $title, ?string $url, Carbon $published, ?string $volcano = null, array $content = []): void
    {
        $item = NewsItem::firstOrCreate(['kind' => $kind, 'external_id' => $id], [
            'title' => Str::limit($title, 250),
            'url' => $url,
            'volcano_code' => $volcano,
            'content' => $content ?: null,
            'published_at' => $published,
        ]);
        // Rows stored by earlier code lack the official text or keep a token-only API link; refresh from this fetch.
        if ($content && ! $item->content) {
            $item->content = $content;
        }
        if (str_contains((string) $item->url, '/data/api/')) {
            $item->url = $url;
        }
        $item->save();
    }

    private function plain(string $text): string
    {
        return trim(preg_replace('/\s+/u', ' ', html_entity_decode(strip_tags($text), ENT_QUOTES | ENT_HTML5, 'UTF-8')));
    }

    /** Prefer an ISO timestamp; otherwise read local time in its Indonesian zone (WIB/WITA/WIT). */
    private function time(?string $iso, ?string $local, ?string $zone): Carbon
    {
        if ($iso) {
            return Carbon::parse($iso);
        }
        if ($local) {
            return Carbon::parse($local, self::ZONES[strtoupper((string) $zone)] ?? 'Asia/Jakarta');
        }

        throw new RuntimeException('Missing timestamp');
    }
}
