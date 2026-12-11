<?php

namespace App\Services\Hazard;

use App\Models\Region;
use App\Models\SourceState;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Throwable;

/*
 * PVMBG hazard map tiles (BE-15). Fetches 256x256 EPSG:3857 GetMap tiles exactly as in the
 * official documentation, one zoom, only over a region's bounding box, at most once a day,
 * and keeps them on the server. Zones are shown as published; nothing is redrawn or predicted.
 */
class HazardMap
{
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
            $layer = self::layer($key)['layer'];
            $state = SourceState::firstOrNew(['key' => "pvmbg.map.{$key}"]);
            try {
                $count = 0;
                for ($x = $range['x_min']; $x <= $range['x_max']; $x++) {
                    for ($y = $range['y_min']; $y <= $range['y_max']; $y++) {
                        Storage::put(self::path($key, $range['zoom'], $x, $y), $this->get([
                            'service' => 'WMS', 'request' => 'GetMap', 'layers' => $layer, 'styles' => '',
                            'format' => 'image/png', 'transparent' => 'true', 'version' => '1.1.1', 'tiled' => 'true',
                            'width' => 256, 'height' => 256, 'srs' => 'EPSG:3857',
                            'bbox' => implode(',', self::bbox($range['zoom'], $x, $y)),
                        ]));
                        $count++;
                        usleep($pauseMs * 1000);
                    }
                }
                Storage::put("hazard-map/{$key}/legend.png", $this->get([
                    'service' => 'WMS', 'version' => '1.1.1', 'request' => 'GetLegendGraphic',
                    'layer' => $layer, 'format' => 'image/png',
                ]));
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

    /** @return list<float> minx, miny, maxx, maxy in EPSG:3857 metres */
    public static function bbox(int $z, int $x, int $y): array
    {
        $size = 2 * self::HALF / 2 ** $z;

        return [-self::HALF + $x * $size, self::HALF - ($y + 1) * $size, -self::HALF + ($x + 1) * $size, self::HALF - $y * $size];
    }

    /** Parameters in the same order as the documentation examples. */
    private function get(array $query): string
    {
        $res = Http::timeout(30)->get(config('geosiga.hazard_map.wms_url'), $query);
        if (! $res->successful() || ! str_starts_with((string) $res->header('Content-Type'), 'image/png')) {
            throw new \RuntimeException("WMS {$query['request']} failed: HTTP {$res->status()}");
        }

        return $res->body();
    }
}
