<?php

namespace App\Http\Controllers\Pemda;

use App\Http\Controllers\Controller;
use App\Models\LocalGuide;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class LocalGuideController extends Controller
{
    public const KINDS = ['volcano' => 'Gunung api', 'earthquake' => 'Gempa bumi', 'tsunami' => 'Tsunami', 'ground_movement' => 'Gerakan tanah', 'weather' => 'Cuaca ekstrem'];

    public function index(Request $request): View
    {
        return view('pemda.guides.index', ['items' => $request->user()->region->localGuides()->latest('updated_at')->get(), 'kinds' => self::KINDS]);
    }

    public function create(): View
    {
        return view('pemda.guides.form', ['item' => new LocalGuide, 'kinds' => self::KINDS]);
    }

    public function store(Request $request): RedirectResponse
    {
        $request->user()->region->localGuides()->create($this->validated($request));

        return redirect()->route('pemda.guides.index')->with('status', 'Panduan disimpan.');
    }

    public function edit(Request $request, LocalGuide $guide): View
    {
        $this->own($request, $guide);

        return view('pemda.guides.form', ['item' => $guide, 'kinds' => self::KINDS]);
    }

    public function update(Request $request, LocalGuide $guide): RedirectResponse
    {
        $this->own($request, $guide);
        $guide->update($this->validated($request));

        return redirect()->route('pemda.guides.index')->with('status', 'Panduan diperbarui.');
    }

    public function destroy(Request $request, LocalGuide $guide): RedirectResponse
    {
        $this->own($request, $guide);
        $guide->delete();

        return redirect()->route('pemda.guides.index')->with('status', 'Panduan dihapus.');
    }

    private function validated(Request $request): array
    {
        return $request->validate([
            'kind' => ['nullable', Rule::in(array_keys(self::KINDS))],
            'title' => ['required', 'string', 'max:160'],
            'body' => ['required', 'string', 'max:10000'],
        ]);
    }

    private function own(Request $request, LocalGuide $item): void
    {
        abort_unless($item->region_id === $request->user()->region_id, 404);
    }
}
