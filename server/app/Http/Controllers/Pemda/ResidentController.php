<?php

namespace App\Http\Controllers\Pemda;

use App\Http\Controllers\Controller;
use App\Models\Device;
use App\Models\HelpRequest;
use App\Models\PemdaAccessLog;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/*
 * Named residents in the pemda's own region, only while the region is affected
 * (keputusan "Data warga untuk pemda" + "Wilayah terdampak"). Every view is logged per resident;
 * there is no export and the page is never cached.
 */
class ResidentController extends Controller
{
    public function index(Request $request): Response
    {
        $region = $request->user()->region;
        $threats = $region->activeThreats();
        $residents = $threats ? $region->consentingDevices()->load(['helpRequests' => fn ($q) => $q->whereNull('resolved_at')]) : collect();

        $now = now();
        PemdaAccessLog::insert($residents->map(fn (Device $d) => [
            'user_id' => $request->user()->id, 'device_id' => $d->id, 'action' => 'view_list', 'created_at' => $now,
        ])->all());

        $points = $residents->map(fn (Device $d) => [
            'lat' => $d->latitude, 'lng' => $d->longitude,
            'label' => ($d->name ?? 'Tanpa nama').($d->helpRequests->isNotEmpty() ? ' — MINTA BANTUAN' : ''),
            'kind' => $d->helpRequests->isNotEmpty() ? 'help' : 'resident',
        ])->values();

        return response()->view('pemda.residents', [
            'region' => $region,
            'threats' => $threats,
            'residents' => $residents->sortByDesc(fn (Device $d) => $d->helpRequests->isNotEmpty())->values(),
            'points' => $points,
        ])->header('Cache-Control', 'no-store, private');
    }

    public function resolve(Request $request, HelpRequest $help): RedirectResponse
    {
        $region = $request->user()->region;
        abort_unless($region->contains($help->latitude, $help->longitude) && $region->activeThreats(), 404);

        $help->update(['resolved_at' => now()]);
        PemdaAccessLog::create(['user_id' => $request->user()->id, 'device_id' => $help->device_id, 'action' => 'resolve_help']);

        return back()->with('status', 'Permintaan bantuan ditandai sudah ditangani.');
    }
}
