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
        $layers = [];
        foreach (array_keys(config('geosiga.hazard_map.layers')) as $key) {
            $fetched = SourceState::find("pvmbg.map.{$key}")?->fetched_at;
            if ($fetched === null) {
                continue; // never fetched: nothing to show
            }
            $layers[] = HazardMap::describe($key, $fetched);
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

    /** Layers of the national online map; its tiles are never older than max_age_hours (8.4). */
    public function national(): JsonResponse
    {
        return response()->json([
            'layers' => array_map(fn (string $key) => collect(HazardMap::layer($key))->only('label')->all() + [
                'key' => $key,
                'tile_path' => "hazard-live/{$key}/{z}/{x}/{y}.png",
                'legend_path' => "hazard-live/{$key}/legend.png",
            ], array_keys(config('geosiga.hazard_map.layers'))),
            'max_zoom' => config('geosiga.hazard_map.live.max_zoom'),
            'min_zoom' => config('geosiga.hazard_map.live.min_zoom'),
            'meta' => [
                'source' => 'Sumber: MAGMA Indonesia, PVMBG',
                'disclaimer' => 'Zona ditampilkan apa adanya dari PVMBG, diambil paling lama '
                    .config('geosiga.hazard_map.max_age_hours').' jam terakhir. GEOSIGA bukan kanal peringatan resmi PVMBG.',
            ],
        ]);
    }

    public function liveTile(HazardMap $map, string $key, int $z, int $x, int $y): StreamedResponse
    {
        return $this->live($map->liveTile($key, $z, $x, $y));
    }

    public function liveLegend(HazardMap $map, string $key): StreamedResponse
    {
        return $this->live($map->liveLegend($key));
    }

    /** An unavailable zone is an error, never an empty tile that would read as "no zone here". */
    private function live(?string $path): StreamedResponse
    {
        abort_if($path === null, 503, 'Peta zona PVMBG belum bisa dimuat.');

        return Storage::response($path, null, ['Content-Type' => 'image/png', 'Cache-Control' => 'public, max-age=3600']);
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
