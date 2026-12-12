<?php

namespace App\Http\Controllers;

use App\Models\SourceState;
use App\Models\VolcanoStatus;
use App\Services\Hazard\HazardFetcher;
use Illuminate\View\View;

// Public pages (UI-09): what GEOSIGA is, its data sources, login and APK download.
class LandingController extends Controller
{
    private const FEED = 'magma.volcano-status';

    public function index(): View
    {
        $fetchedAt = SourceState::find(self::FEED)?->fetched_at;
        $stale = $fetchedAt === null || $fetchedAt->lt(now()->subMinutes(HazardFetcher::maxAgeMinutes(self::FEED)));

        return view('landing', [
            'fetchedAt' => $fetchedAt,
            // Old statuses are never shown as current (Technical Provisions 8.4).
            'volcanoes' => $stale ? collect() : VolcanoStatus::orderByDesc('level')->orderBy('name')->get(['name', 'level', 'status']),
        ]);
    }

    public function download(): View
    {
        // The release APK is copied to public/ on the server, never committed.
        $apk = public_path('geosiga.apk');

        return view('unduh', ['apkMb' => is_file($apk) ? (int) ceil(filesize($apk) / 1048576) : null]);
    }
}
