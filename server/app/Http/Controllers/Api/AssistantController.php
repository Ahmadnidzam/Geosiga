<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Region;
use App\Services\Ai\OnlineAssistant;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

// Online assistant (BE-14). mode "unavailable" tells the app to answer with its offline assistant.
class AssistantController extends Controller
{
    public function ask(Request $request, OnlineAssistant $assistant): JsonResponse
    {
        $in = $request->validate([
            'question' => ['required', 'string', 'min:3', 'max:300'],
            'region' => ['sometimes', 'nullable', 'string', 'exists:regions,slug'],
        ]);
        $meta = [
            'disclaimer' => 'GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG. Ikuti arahan petugas dan kanal resmi.',
            'label' => 'AI daring (z.ai), hanya dari data resmi yang tersimpan di GEOSIGA.',
        ];
        if (! config('geosiga.ai.enabled')) {
            return response()->json(['mode' => 'unavailable', 'meta' => $meta]);
        }
        $region = isset($in['region']) ? Region::firstWhere('slug', $in['region']) : null;
        $result = $assistant->ask($in['question'], $region);

        return response()->json($result === null
            ? ['mode' => 'unavailable', 'meta' => $meta]
            : ['mode' => 'ai', ...$result, 'meta' => $meta + ['generated_at' => now()->toIso8601String()]]);
    }
}
