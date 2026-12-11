<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Region;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

// Public region data: manual region choice (MB-12) and the evacuation package (MB-05, MB-11).
class RegionController extends Controller
{
    /** Optional ?lat=&lng= keeps only regions containing that point (the point is not stored). */
    public function index(Request $request): JsonResponse
    {
        $at = $request->validate([
            'lat' => ['sometimes', 'required_with:lng', 'numeric', 'between:-90,90'],
            'lng' => ['sometimes', 'required_with:lat', 'numeric', 'between:-180,180'],
        ]);
        $regions = Region::orderBy('name')->get();
        if (isset($at['lat'])) {
            $regions = $regions->filter(fn (Region $r) => $r->contains((float) $at['lat'], (float) $at['lng']))->values();
        }

        return response()->json(['regions' => $regions->map->only(['slug', 'name', 'province', 'volcanoes'])]);
    }

    public function show(Region $region): JsonResponse
    {
        return response()->json([
            'slug' => $region->slug,
            'name' => $region->name,
            'province' => $region->province,
            'volcanoes' => $region->volcanoes,
            'boundary' => $region->boundary,
            'assembly_points' => $region->assemblyPoints()->orderBy('name')->get(['id', 'name', 'latitude', 'longitude', 'capacity', 'description']),
            'local_guides' => $region->localGuides()->latest('updated_at')->get(['id', 'kind', 'title', 'body', 'updated_at']),
            'source' => 'Pemda/BPBD '.$region->name,
            'generated_at' => now()->toIso8601String(),
        ]);
    }
}
