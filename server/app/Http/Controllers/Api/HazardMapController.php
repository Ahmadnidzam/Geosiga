<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Region;
use App\Models\SourceState;
use App\Services\Hazard\HazardMap;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

// Cached PVMBG hazard map tiles for the app (BE-15). Source, update time and stale flag on every layer (8.1, 8.4).
class HazardMapController extends Controller
{
    public function show(Region $region): JsonResponse
    {
        $range = HazardMap::tileRange($region);
        $maxAge = (int) config('geosiga.hazard_map.max_age_hours');
        $layers = [];
        foreach (array_keys(config('geosiga.hazard_map.layers')) as $key) {
            $fetched = SourceState::find("pvmbg.map.{$key}")?->fetched_at;
            if ($fetched === null) {
                continue; // never fetched: nothing to show
            }
            $layers[] = HazardMap::layer($key) + [
                'key' => $key,
                'fetched_at' => $fetched->toIso8601String(),
                'stale' => $fetched->lt(now()->subHours($maxAge)),
                'tile_path' => "hazard-map/{$key}/{z}/{x}/{y}.png",
                'legend_path' => "hazard-map/{$key}/legend.png",
            ];
        }

        return response()->json([
            'tiles' => $range,
            'layers' => $layers,
            'meta' => [
                'source' => 'Sumber: MAGMA Indonesia, PVMBG',
                'disclaimer' => 'Zona ditampilkan apa adanya dari PVMBG. GEOSIGA bukan kanal peringatan resmi PVMBG.',
            ],
        ]);
    }

    public function tile(string $key, int $z, int $x, int $y): StreamedResponse
    {
        return $this->png(HazardMap::path($key, $z, $x, $y));
    }

    public function legend(string $key): StreamedResponse
    {
        return $this->png("hazard-map/{$key}/legend.png");
    }

    private function png(string $path): StreamedResponse
    {
        abort_unless(Storage::exists($path), 404);

        return Storage::response($path, null, ['Content-Type' => 'image/png', 'Cache-Control' => 'public, max-age=86400']);
    }
}
