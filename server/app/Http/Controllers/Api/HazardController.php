<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AssemblyPoint;
use App\Models\GuidanceTemplate;
use App\Models\HazardAlert;
use App\Models\NewsItem;
use App\Models\Region;
use App\Models\SourceState;
use App\Models\VolcanoStatus;
use App\Services\Ai\GuidanceWriter;
use App\Services\Hazard\AlertTargeting;
use App\Services\Hazard\HazardFetcher;
use App\Services\Hazard\Volcanoes;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

// Read-only JSON for the mobile app (BE-06). Every payload carries source, fetch time,
// a stale flag and the "not an official warning channel" notice (Technical Provisions 8.1, 8.4).
class HazardController extends Controller
{
    private const DISCLAIMER = 'GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG. Ikuti arahan petugas dan kanal resmi.';

    public function status(): JsonResponse
    {
        $volcanoes = VolcanoStatus::orderByDesc('level')->orderBy('name')
            ->get(['name', 'level', 'status', 'valid_from'])
            ->each(function (VolcanoStatus $v) {
                [$v->latitude, $v->longitude] = Volcanoes::point($v->name) ?? [null, null];
            });

        return $this->respond(['volcanoes' => $volcanoes], ['magma.volcano-status']);
    }

    /**
     * Optional ?region=slug or ?lat=&lng= adds "for_you" per alert so the app can raise an
     * in-app notification when push is unavailable (MB-04 fallback). The point is not stored.
     */
    public function alerts(Request $request, AlertTargeting $targeting): JsonResponse
    {
        $where = $request->validate([
            'region' => ['sometimes', 'string', 'exists:regions,slug'],
            'lat' => ['sometimes', 'required_with:lng', 'numeric', 'between:-90,90'],
            'lng' => ['sometimes', 'required_with:lat', 'numeric', 'between:-180,180'],
        ]);
        $alerts = HazardAlert::active()
            ->orderByRaw('tier IS NULL, tier DESC')
            ->latest('published_at')
            ->limit(100)
            ->get(['id', 'kind', 'external_id', 'source', 'tier', 'official_level', 'title', 'description', 'area',
                'latitude', 'longitude', 'url', 'published_at', 'expires_at', 'created_at', 'raw']);

        $region = isset($where['region']) ? Region::firstWhere('slug', $where['region']) : null;
        $regions = Region::all();
        foreach ($alerts as $alert) {
            if ($region) {
                $alert->for_you = $region->concerns($alert);
            } elseif (isset($where['lat'])) {
                $alert->for_you = $targeting->concernsPoint($alert, (float) $where['lat'], (float) $where['lng'], $regions);
            }
            [$alert->latitude, $alert->longitude] = $alert->point() ?? [null, null];
            $alert->makeHidden('external_id');
        }

        return $this->respond(['alerts' => $alerts],
            ['magma.volcano-status', 'magma.ground-movement', 'bmkg.earthquake', 'bmkg.weather']);
    }

    /** Extra shapes for the national map: BMKG warning polygons and every pemda assembly point. */
    public function map(): JsonResponse
    {
        $weather = HazardAlert::where('kind', 'weather')->whereNotNull('tier')->where('expires_at', '>', now())->get()
            ->map(fn (HazardAlert $a) => ['id' => $a->id, 'tier' => $a->tier, 'polygons' => $a->polygons()]);

        return $this->respond([
            'weather' => $weather,
            'assembly_points' => AssemblyPoint::with('region:id,name')->orderBy('name')->get()
                ->map(fn (AssemblyPoint $p) => $p->only(['name', 'latitude', 'longitude', 'description']) + ['region' => $p->region->name]),
        ], ['bmkg.weather']);
    }

    public function news(): JsonResponse
    {
        $news = NewsItem::latest('published_at')->limit(30)
            ->get(['id', 'kind', 'title', 'url', 'volcano_code', 'published_at', 'ai_summary'])
            ->each(fn ($n) => $n->setAttribute('ai_summary_label', $n->ai_summary
                ? 'Ringkasan AI dari isi laporan resmi; baca sumber aslinya untuk rincian.' : null));

        return $this->respond(['news' => $news],
            ['magma.press-release', 'magma.eruption', 'magma.volcano-report', 'magma.ground-movement', 'magma.earthquake-review']);
    }

    /** Steps for one alert, written by AI from valid sources (BE-07; template when AI is off or fails). */
    public function alertGuidance(Request $request, HazardAlert $alert, GuidanceWriter $writer): JsonResponse
    {
        $slug = $request->validate(['region' => ['sometimes', 'string', 'exists:regions,slug']])['region'] ?? null;
        $guidance = $writer->forAlert($alert, $slug ? Region::firstWhere('slug', $slug) : null);
        abort_if($guidance === null, 404, 'Belum ada arahan untuk jenis peringatan ini.');

        return response()->json([
            'alert' => ['id' => $alert->id, 'kind' => $alert->kind, 'tier' => $alert->tier, 'official_level' => $alert->official_level, 'title' => $alert->title],
            'guidance' => $guidance + ['label' => $guidance['mode'] === 'ai'
                ? 'Disusun AI hanya dari sumber di bawah; periksa dan ikuti arahan petugas.'
                : ($guidance['is_example'] ? 'CONTOH templat, belum disahkan tim/pemda.' : 'Templat arahan.')],
            'meta' => ['disclaimer' => self::DISCLAIMER, 'generated_at' => now()->toIso8601String()],
        ]);
    }

    /** Action-step templates for the offline package; the app labels is_example ones "CONTOH". */
    public function guidance(): JsonResponse
    {
        return response()->json([
            'templates' => GuidanceTemplate::orderBy('kind')->orderBy('tier')
                ->get(['kind', 'tier', 'title', 'steps', 'source', 'source_url', 'is_example', 'updated_at']),
            'meta' => ['disclaimer' => self::DISCLAIMER],
        ]);
    }

    /** @param list<string> $tasks feeds behind this payload */
    private function respond(array $data, array $tasks): JsonResponse
    {
        $states = SourceState::whereIn('key', $tasks)->get()->keyBy('key');
        $feeds = [];
        foreach ($tasks as $task) {
            $fetchedAt = $states[$task]->fetched_at ?? null;
            $maxAge = HazardFetcher::maxAgeMinutes($task);
            $feeds[$task] = [
                'fetched_at' => $fetchedAt?->toIso8601String(),
                'stale' => $fetchedAt === null || $fetchedAt->lt(now()->subMinutes($maxAge)),
            ];
        }

        $sources = [];
        foreach ($tasks as $task) {
            $sources[str_starts_with($task, 'bmkg.') ? 'BMKG' : 'MAGMA Indonesia, PVMBG'] = true;
        }

        return response()->json($data + [
            'meta' => [
                'source' => 'Sumber: '.implode('; ', array_keys($sources)),
                'disclaimer' => self::DISCLAIMER,
                'stale' => in_array(true, array_column($feeds, 'stale'), true),
                'feeds' => $feeds,
                'generated_at' => now()->toIso8601String(),
            ],
        ]);
    }
}
