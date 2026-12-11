<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\EducationMaterial;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

// Education for the mobile app (BE-09); materials are kept on the device for offline reading (MB-09).
class EducationController extends Controller
{
    public function index(): JsonResponse
    {
        $items = EducationMaterial::with('region:id,name')->latest('updated_at')->limit(100)->get()
            ->map(fn (EducationMaterial $m) => $this->present($m));

        return response()->json(['materials' => $items]);
    }

    public function show(EducationMaterial $material): JsonResponse
    {
        return response()->json($this->present($material->load('region:id,name')) + ['body' => $material->body]);
    }

    public function file(EducationMaterial $material): StreamedResponse
    {
        abort_unless($material->file_path && Storage::disk('local')->exists($material->file_path), 404);

        return Storage::disk('local')->download($material->file_path, basename($material->file_path), [
            'Content-Type' => $material->file_mime,
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }

    private function present(EducationMaterial $m): array
    {
        return [
            'id' => $m->id,
            'kind' => $m->kind,
            'title' => $m->title,
            'source' => 'Pemda/BPBD '.$m->region->name,
            'has_file' => $m->file_path !== null,
            'file_mime' => $m->file_mime,
            'file_size' => $m->file_size,
            'updated_at' => $m->updated_at?->toIso8601String(),
        ];
    }
}
