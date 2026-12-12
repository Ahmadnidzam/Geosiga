<?php

namespace App\Services\Hazard;

use App\Models\Region;
use App\Models\SourceState;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Storage;
use Throwable;

/*
 * PVMBG hazard map tiles (BE-15). Fetches 256x256 EPSG:3857 GetMap tiles exactly as in the
 * official documentation, one zoom, only over a region's bounding box, at most once a day,
 * and keeps them on the server. Zones are shown as published; nothing is redrawn or predicted.
 */
class HazardMap
{
    private const BLOCKED_KEY = 'pvmbg:blocked';

    private const HALF = 20037508.342789244; // Web Mercator half-width in metres

    /** @return array{layer: string, label: string, role: string} with {year}/{month} filled */
    public static function layer(string $key): array
    {
        $cfg = config("geosiga.hazard_map.layers.{$key}");
        $now = now('Asia/Jakarta');
        $cfg['layer'] = str_replace(['{year}', '{month}'], [$now->year, $now->month], $cfg['layer']);

        return $cfg;
    }

    /** @return array{zoom: int, x_min: int, x_max: int, y_min: int, y_max: int} */
    public static function tileRange(Region $region): array
    {
        $z = (int) config('geosiga.hazard_map.zoom');
        $xs = $ys = [];
        $coords = $region->boundary['coordinates'];
        array_walk_recursive($coords, function ($v, $k) use (&$xs, &$ys) {
            $k === 0 ? $xs[] = $v : $ys[] = $v;
        });
        [$x1, $y1] = self::tileOf(max($ys), min($xs), $z);
        [$x2, $y2] = self::tileOf(min($ys), max($xs), $z);

        return ['zoom' => $z, 'x_min' => $x1, 'x_max' => $x2, 'y_min' => $y1, 'y_max' => $y2];
    }

    /** @return array{int, int} slippy-map tile x, y */
    public static function tileOf(float $lat, float $lng, int $z): array
    {
        $n = 2 ** $z;
        $r = deg2rad($lat);

        return [(int) floor(($lng + 180) / 360 * $n), (int) floor((1 - log(tan($r) + 1 / cos($r)) / M_PI) / 2 * $n)];
    }

    public static function path(string $key, int $z, int $x, int $y): string
    {
        return "hazard-map/{$key}/{$z}/{$x}/{$y}.png";
    }

    /** Fetch every layer's tiles and legend for a region. Returns tiles stored per layer. */
    public function refresh(Region $region, int $pauseMs = 300): array
    {
        $range = self::tileRange($region);
        $done = [];
        foreach (array_keys(config('geosiga.hazard_map.layers')) as $key) {
            $state = SourceState::firstOrNew(['key' => "pvmbg.map.{$key}"]);
            try {
                $count = 0;
                for ($x = $range['x_min']; $x <= $range['x_max']; $x++) {
                    for ($y = $range['y_min']; $y <= $range['y_max']; $y++) {
                        $this->fetchTile($key, $range['zoom'], $x, $y);
                        $count++;
                        usleep($pauseMs * 1000);
                    }
                }
                $this->fetchLegend($key);
                $state->fill(['fetched_at' => now(), 'error' => null, 'error_at' => null])->save();
                $done[$key] = $count;
            } catch (Throwable $e) {
                // Older tiles stay; the app shows their own (stale) time.
                Log::warning('Hazard map layer failed', ['layer' => $key, 'reason' => $e->getMessage()]);
                $state->fill(['error' => mb_substr($e->getMessage(), 0, 250), 'error_at' => now()])->save();
                if (str_contains($e->getMessage(), 'HTTP 403')) {
                    break; // rejected by the provider's firewall: stop everything, never retry in a loop
                }
            }
        }

        return $done;
    }

    /** @return array{zoom: int, x_min: int, x_max: int, y_min: int, y_max: int} 5 x 5 tiles around a point */
    public static function rangeAround(float $lat, float $lng): array
    {
        $z = (int) config('geosiga.hazard_map.zoom');
        [$x, $y] = self::tileOf($lat, $lng, $z);

        return ['zoom' => $z, 'x_min' => $x - 2, 'x_max' => $x + 2, 'y_min' => $y - 2, 'y_max' => $y + 2];
    }

    /**
     * Zones that shape a route (avoid, penalty) for one small box; tiles younger than a day are reused.
     * A layer that cannot be fetched completely is left out, so the app never shows a half zone as whole.
     */
    public function fetchRange(array $range, int $pauseMs = 300): array
    {
        $layers = [];
        foreach (config('geosiga.hazard_map.layers') as $key => $cfg) {
            if ($cfg['role'] === 'show') {
                continue;
            }
            $oldest = now()->timestamp;
            for ($x = $range['x_min']; $x <= $range['x_max']; $x++) {
                for ($y = $range['y_min']; $y <= $range['y_max']; $y++) {
                    $path = self::path($key, $range['zoom'], $x, $y);
                    if (! $this->fresh($path)) {
                        if (! $this->mayCall()) {
                            continue 3;
                        }
                        try {
                            $this->fetchTile($key, $range['zoom'], $x, $y);
                        } catch (Throwable $e) {
                            $this->rejected($e);

                            continue 3;
                        }
                        usleep($pauseMs * 1000);
                    }
                    $oldest = min($oldest, Storage::lastModified($path));
                }
            }
            $layers[] = self::describe($key, Carbon::createFromTimestamp($oldest));
        }

        return $layers;
    }

    /** Layer entry for the app: source label, role, time and stale flag (8.1, 8.4). */
    public static function describe(string $key, Carbon $fetched): array
    {
        return self::layer($key) + [
            'key' => $key,
            'fetched_at' => $fetched->toIso8601String(),
            'stale' => $fetched->lt(now()->subHours((int) config('geosiga.hazard_map.max_age_hours'))),
            'tile_path' => "hazard-map/{$key}/{z}/{x}/{y}.png",
            'legend_path' => "hazard-map/{$key}/legend.png",
        ];
    }

    /**
     * One tile for the national map, fetched on first view and kept for a day. Null when it cannot be
     * had now or the stored copy is too old to pass as current (8.4).
     */
    public function liveTile(string $key, int $z, int $x, int $y): ?string
    {
        $path = self::path($key, $z, $x, $y);
        $live = config('geosiga.hazard_map.live');
        [$x1, $y1] = self::tileOf(7, 94, $z);
        [$x2, $y2] = self::tileOf(-12, 142, $z);
        if ($z < $live['min_zoom'] || $z > $live['max_zoom'] || $x < $x1 || $x > $x2 || $y < $y1 || $y > $y2) {
            return null;
        }

        return $this->ensure($path, fn () => $this->fetchTile($key, $z, $x, $y));
    }

    public function liveLegend(string $key): ?string
    {
        return $this->ensure("hazard-map/{$key}/legend.png", fn () => $this->fetchLegend($key));
    }

    private function ensure(string $path, callable $fetch): ?string
    {
        if (! $this->fresh($path) && $this->mayCall()) {
            try {
                // At most three calls to PVMBG at a time; others wait briefly.
                Cache::lock('pvmbg:slot:'.(crc32($path) % 3), 15)->block(5, function () use ($path, $fetch) {
                    $this->fresh($path) || $fetch();
                });
            } catch (Throwable $e) {
                $this->rejected($e);
            }
        }
        $maxAge = (int) config('geosiga.hazard_map.max_age_hours') * 3600;

        return Storage::exists($path) && Storage::lastModified($path) >= now()->timestamp - $maxAge ? $path : null;
    }

    private function fresh(string $path): bool
    {
        return Storage::exists($path) && Storage::lastModified($path) >= now()->timestamp - 86400;
    }

    /** Own quota plus a one-hour stop after the provider's firewall says no. */
    private function mayCall(): bool
    {
        $live = config('geosiga.hazard_map.live');

        return ! Cache::has(self::BLOCKED_KEY)
            && RateLimiter::attempt('pvmbg:minute', $live['per_minute'], fn () => true, 60)
            && RateLimiter::attempt('pvmbg:day', $live['per_day'], fn () => true, 86400);
    }

    private function rejected(Throwable $e): void
    {
        Log::warning('Hazard tile failed', ['reason' => $e->getMessage()]);
        if (str_contains($e->getMessage(), 'HTTP 403')) {
            Cache::put(self::BLOCKED_KEY, true, now()->addHour());
        }
    }

    private function fetchTile(string $key, int $z, int $x, int $y): void
    {
        Storage::put(self::path($key, $z, $x, $y), $this->get([
            'service' => 'WMS', 'request' => 'GetMap', 'layers' => self::layer($key)['layer'], 'styles' => '',
            'format' => 'image/png', 'transparent' => 'true', 'version' => '1.1.1', 'tiled' => 'true',
            'width' => 256, 'height' => 256, 'srs' => 'EPSG:3857',
            'bbox' => implode(',', self::bbox($z, $x, $y)),
        ]));
    }

    private function fetchLegend(string $key): void
    {
        Storage::put("hazard-map/{$key}/legend.png", $this->get([
            'service' => 'WMS', 'version' => '1.1.1', 'request' => 'GetLegendGraphic',
            'layer' => self::layer($key)['layer'], 'format' => 'image/png',
        ]));
    }

    /** @return list<float> minx, miny, maxx, maxy in EPSG:3857 metres */
    public static function bbox(int $z, int $x, int $y): array
    {
        $size = 2 * self::HALF / 2 ** $z;

        return [-self::HALF + $x * $size, self::HALF - ($y + 1) * $size, -self::HALF + ($x + 1) * $size, self::HALF - $y * $size];
    }

    /** Parameters in the same order as the documentation examples. */
    private function get(array $query): string
    {
        $res = Http::timeout(12)->get(config('geosiga.hazard_map.wms_url'), $query);
        if (! $res->successful() || ! str_starts_with((string) $res->header('Content-Type'), 'image/png')) {
            throw new \RuntimeException("WMS {$query['request']} failed: HTTP {$res->status()}");
        }

        return $res->body();
    }
}
