<?php

namespace App\Http\Controllers\Pemda;

use App\Http\Controllers\Controller;
use App\Models\HelpRequest;
use App\Models\SourceState;
use App\Models\VolcanoStatus;
use App\Services\Hazard\HazardFetcher;
use Illuminate\Http\Request;
use Illuminate\View\View;

class DashboardController extends Controller
{
    public function __invoke(Request $request): View
    {
        $region = $request->user()->region;
        $state = SourceState::find('magma.volcano-status');
        $devices = $region->consentingDevices();
        $openHelp = HelpRequest::whereNull('resolved_at')->get()
            ->filter(fn (HelpRequest $h) => $region->contains($h->latitude, $h->longitude))->count();

        return view('pemda.dashboard', [
            'region' => $region,
            'volcanoes' => VolcanoStatus::whereIn('name', $region->volcanoes)->orderByDesc('level')->get(),
            'fetchedAt' => $state?->fetched_at,
            'stale' => $state?->fetched_at === null
                || $state->fetched_at->lt(now()->subMinutes(HazardFetcher::maxAgeMinutes('magma.volcano-status'))),
            'threats' => $region->activeThreats(),
            'stats' => [
                'pemda_consent' => $devices->count(),
                'verified' => $devices->whereNotNull('phone_verified_at')->count(),
                'open_help' => $openHelp,
                'assembly_points' => $region->assemblyPoints()->count(),
            ],
            'points' => $region->assemblyPoints()->get(['name', 'latitude', 'longitude'])
                ->map(fn ($p) => ['lat' => $p->latitude, 'lng' => $p->longitude, 'label' => $p->name]),
        ]);
    }
}
