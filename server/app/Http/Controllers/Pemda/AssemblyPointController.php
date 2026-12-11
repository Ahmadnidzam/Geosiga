<?php

namespace App\Http\Controllers\Pemda;

use App\Http\Controllers\Controller;
use App\Models\AssemblyPoint;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class AssemblyPointController extends Controller
{
    public function index(Request $request): View
    {
        $region = $request->user()->region;

        return view('pemda.assembly.index', ['region' => $region, 'items' => $region->assemblyPoints()->orderBy('name')->get()]);
    }

    public function create(Request $request): View
    {
        return view('pemda.assembly.form', ['region' => $request->user()->region, 'item' => new AssemblyPoint]);
    }

    public function store(Request $request): RedirectResponse
    {
        $request->user()->region->assemblyPoints()->create($this->validated($request));

        return redirect()->route('pemda.assembly.index')->with('status', 'Titik kumpul disimpan.');
    }

    public function edit(Request $request, AssemblyPoint $assembly): View
    {
        $this->own($request, $assembly);

        return view('pemda.assembly.form', ['region' => $request->user()->region, 'item' => $assembly]);
    }

    public function update(Request $request, AssemblyPoint $assembly): RedirectResponse
    {
        $this->own($request, $assembly);
        $assembly->update($this->validated($request));

        return redirect()->route('pemda.assembly.index')->with('status', 'Titik kumpul diperbarui.');
    }

    public function destroy(Request $request, AssemblyPoint $assembly): RedirectResponse
    {
        $this->own($request, $assembly);
        $assembly->delete();

        return redirect()->route('pemda.assembly.index')->with('status', 'Titik kumpul dihapus.');
    }

    private function validated(Request $request): array
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:120'],
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
            'capacity' => ['nullable', 'integer', 'min:1', 'max:1000000'],
            'description' => ['nullable', 'string', 'max:2000'],
        ]);
        if (! $request->user()->region->contains((float) $data['latitude'], (float) $data['longitude'])) {
            back()->withErrors(['latitude' => 'Titik berada di luar wilayah '.$request->user()->region->name.'.'])->withInput()->throwResponse();
        }

        return $data;
    }

    private function own(Request $request, AssemblyPoint $item): void
    {
        abort_unless($item->region_id === $request->user()->region_id, 404);
    }
}
