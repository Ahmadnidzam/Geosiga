<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\Hazard\AreaPack;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

// Roads and zones around an affected point (BE-17). The point itself is not stored.
class AreaController extends Controller
{
    public function show(Request $request, AreaPack $areas): JsonResponse
    {
        $at = $request->validate([
            'lat' => ['required', 'numeric', 'between:-11.5,6.5'],
            'lng' => ['required', 'numeric', 'between:94.5,141.5'],
        ]);

        return response()->json($areas->request((float) $at['lat'], (float) $at['lng']) + ['meta' => [
            'source' => 'Jalan: © OpenStreetMap contributors (ODbL). Zona: MAGMA Indonesia, PVMBG.',
            'disclaimer' => 'GEOSIGA bukan kanal peringatan resmi PVMBG.',
        ]]);
    }

    public function file(string $key, string $file): BinaryFileResponse
    {
        $path = "areas/{$key}/{$file}.bin";
        abort_unless(Storage::exists($path), 404);

        return response()->file(Storage::path($path), ['Content-Type' => 'application/octet-stream']);
    }
}
