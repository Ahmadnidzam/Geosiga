<?php

namespace App\Http\Controllers\Pemda;

use App\Http\Controllers\Controller;
use App\Models\EducationMaterial;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

// Education materials (AD-02); files go to the private disk and are served by the API (BE-09).
class EducationController extends Controller
{
    public function index(Request $request): View
    {
        $items = EducationMaterial::where('region_id', $request->user()->region_id)->latest('updated_at')->get();

        return view('pemda.education.index', ['items' => $items, 'kinds' => LocalGuideController::KINDS]);
    }

    public function create(): View
    {
        return view('pemda.education.form', ['item' => new EducationMaterial, 'kinds' => LocalGuideController::KINDS]);
    }

    public function store(Request $request): RedirectResponse
    {
        $data = $this->validated($request);
        $material = new EducationMaterial($data + ['region_id' => $request->user()->region_id, 'user_id' => $request->user()->id]);
        $this->attach($request, $material);
        $material->save();

        return redirect()->route('pemda.education.index')->with('status', 'Materi disimpan.');
    }

    public function edit(Request $request, EducationMaterial $education): View
    {
        $this->own($request, $education);

        return view('pemda.education.form', ['item' => $education, 'kinds' => LocalGuideController::KINDS]);
    }

    public function update(Request $request, EducationMaterial $education): RedirectResponse
    {
        $this->own($request, $education);
        $education->fill($this->validated($request));
        $this->attach($request, $education);
        $education->save();

        return redirect()->route('pemda.education.index')->with('status', 'Materi diperbarui.');
    }

    public function destroy(Request $request, EducationMaterial $education): RedirectResponse
    {
        $this->own($request, $education);
        $education->delete();

        return redirect()->route('pemda.education.index')->with('status', 'Materi dihapus.');
    }

    private function validated(Request $request): array
    {
        return $request->validate([
            'kind' => ['nullable', Rule::in(array_keys(LocalGuideController::KINDS))],
            'title' => ['required', 'string', 'max:160'],
            'body' => ['required', 'string', 'max:20000'],
            'file' => EducationMaterial::FILE_RULES,
        ]);
    }

    private function attach(Request $request, EducationMaterial $material): void
    {
        $file = $request->file('file');
        if ($file === null) {
            return;
        }
        $old = $material->file_path;
        $material->fill([
            'file_path' => $file->store('edukasi', 'local'), // random name; original name is never used on disk
            'file_mime' => $file->getMimeType(),
            'file_size' => $file->getSize(),
        ]);
        if ($old) {
            Storage::disk('local')->delete($old);
        }
    }

    private function own(Request $request, EducationMaterial $item): void
    {
        abort_unless($item->region_id === $request->user()->region_id, 404);
    }
}
