<?php

namespace App\Services\Hazard;

use App\Jobs\BuildArea;
use App\Models\HazardAlert;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Process;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

/*
 * Roads (OpenStreetMap) and PVMBG zones around an affected user, for places outside the map bundled
 * in the app (BE-17). Areas are shared per grid cell, so the server learns only a ~5 km square and
 * neighbours reuse one build.
 */
class AreaPack
{
    private const CELL_DEG = 0.05;

    private const HALF_BOX_DEG = 0.11; // ~12 km around the cell centre

    private const DAILY_KEY = 'area:builds';

    /** Kinds that come with an evacuation route; weather warnings only bring steps. */
    private const ROUTE_KINDS = ['volcano', 'earthquake', 'ground_movement'];

    public function __construct(private AlertTargeting $targeting, private HazardMap $zones) {}

    /** Cell centre as "lat_lng"; the precise point is never stored. */
    public static function key(float $lat, float $lng): string
    {
        $snap = fn (float $v) => number_format(round($v / self::CELL_DEG) * self::CELL_DEG, 2, '.', '');

        return $snap($lat).'_'.$snap($lng);
    }

    /** @return array{status: string}&array<string, mixed> status: ready|preparing|unavailable|not_affected */
    public function request(float $lat, float $lng): array
    {
        $key = self::key($lat, $lng);
        $meta = $this->meta($key);
        if ($meta !== null && ! $this->expired($meta)) {
            return ['status' => 'ready'] + $meta;
        }
        // Old roads stay usable while the server cannot refresh them; zones keep their own stale flag.
        $fallback = $meta === null ? ['status' => 'unavailable'] : ['status' => 'ready'] + $meta;
        if (! $this->affected($lat, $lng)) {
            return $meta === null ? ['status' => 'not_affected'] : $fallback;
        }
        if (Cache::has("area:failed:{$key}")) {
            return $fallback;
        }
        if (Cache::add("area:building:{$key}", true, now()->addMinutes(10))) {
            if (! RateLimiter::attempt(self::DAILY_KEY, config('geosiga.area.builds_per_day'), fn () => true, 86400)) {
                Cache::forget("area:building:{$key}");

                return $fallback;
            }
            BuildArea::dispatch($key);
        }

        return $meta === null ? ['status' => 'preparing'] : $fallback;
    }

    public function build(string $key): void
    {
        [$lat, $lng] = array_map('floatval', explode('_', $key));
        $dir = "areas/{$key}";
        $graph = "{$dir}/graph.bin";
        if (! Storage::exists($graph) || Storage::lastModified($graph) < now()->subDays(config('geosiga.area.road_days'))->timestamp) {
            Storage::makeDirectory($dir);
            $h = self::HALF_BOX_DEG;
            $run = Process::timeout(500)->run([
                config('geosiga.area.python'), '-I', base_path('../tools/map-assets/build_magelang.py'),
                '--box='.implode(',', [$lat - $h, $lng - $h, $lat + $h, $lng + $h]), '--out='.Storage::path($dir),
            ]);
            if (! $run->successful() || ! Storage::exists($graph)) {
                throw new RuntimeException('Road build failed: '.mb_substr($run->errorOutput(), -300));
            }
        }

        $range = HazardMap::rangeAround($lat, $lng);
        $layers = $this->zones->fetchRange($range);
        // Without every zone to avoid, a "safe" point could lie inside one: better no computed route at all.
        $avoid = array_keys(array_filter(config('geosiga.hazard_map.layers'), fn ($l) => $l['role'] === 'avoid'));
        if (array_diff($avoid, array_column($layers, 'key')) !== []) {
            throw new RuntimeException("PVMBG zones incomplete for area {$key}");
        }
        Storage::put("{$dir}/area.json", json_encode([
            'key' => $key,
            'center' => [$lat, $lng],
            'half_deg' => self::HALF_BOX_DEG,
            'roads_at' => Carbon::createFromTimestamp(Storage::lastModified($graph))->toIso8601String(),
            'tiles' => $range,
            'layers' => $layers,
            'built_at' => now()->toIso8601String(),
        ]));
    }

    private function meta(string $key): ?array
    {
        return Storage::json("areas/{$key}/area.json");
    }

    private function expired(array $meta): bool
    {
        return Carbon::parse($meta['built_at'])->lt(now()->subDay());
    }

    private function affected(float $lat, float $lng): bool
    {
        return HazardAlert::active()->where('tier', '>=', 2)->whereIn('kind', self::ROUTE_KINDS)->get()
            ->contains(fn (HazardAlert $a) => $this->targeting->concernsPoint($a, $lat, $lng));
    }
}
