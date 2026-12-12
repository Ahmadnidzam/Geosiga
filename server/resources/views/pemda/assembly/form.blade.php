<x-layouts.panel :title="$item->exists ? 'Ubah titik kumpul' : 'Tambah titik kumpul'">
    <a href="{{ route('pemda.assembly.index') }}" class="text-accent font-bold underline underline-offset-4">← Titik kumpul</a>
    <h1 class="display text-4xl lg:text-6xl mt-3">{{ $item->exists ? 'Ubah titik kumpul' : 'Tambah titik kumpul' }}</h1>

    <form method="POST" action="{{ $item->exists ? route('pemda.assembly.update', $item) : route('pemda.assembly.store') }}" class="mt-6 sheet p-5 lg:p-8 grid lg:grid-cols-[1fr_1.2fr] gap-8">
        @csrf
        @if ($item->exists) @method('PUT') @endif
        <div class="space-y-5">
            <div>
                <label for="name" class="label">Nama tempat <span aria-hidden="true">*</span></label>
                <input id="name" name="name" required maxlength="120" class="field" value="{{ old('name', $item->name) }}" @error('name') aria-invalid="true" aria-describedby="name-error" @enderror>
                <x-field-error name="name" />
            </div>
            <fieldset>
                <legend class="label">Koordinat <span aria-hidden="true">*</span></legend>
                <div class="grid grid-cols-2 gap-3">
                    <div><label for="latitude" class="text-sm">Lintang</label><input id="latitude" name="latitude" inputmode="decimal" required class="field data" value="{{ old('latitude', $item->latitude) }}" @error('latitude') aria-invalid="true" aria-describedby="latitude-error" @enderror></div>
                    <div><label for="longitude" class="text-sm">Bujur</label><input id="longitude" name="longitude" inputmode="decimal" required class="field data" value="{{ old('longitude', $item->longitude) }}"></div>
                </div>
                <p class="hint">Klik peta untuk mengisi, atau ketik angka desimal (contoh −7.58100, 110.29200). Titik harus di dalam {{ $region->name }}.</p>
                <x-field-error name="latitude" /><x-field-error name="longitude" />
            </fieldset>
            <div>
                <label for="capacity" class="label">Kapasitas (orang)</label>
                <input id="capacity" name="capacity" type="number" min="1" class="field data" value="{{ old('capacity', $item->capacity) }}">
                <x-field-error name="capacity" />
            </div>
            <div>
                <label for="description" class="label">Keterangan</label>
                <textarea id="description" name="description" rows="4" maxlength="2000" class="field">{{ old('description', $item->description) }}</textarea>
                <p class="hint">Mis. fasilitas, akses jalan, penanggung jawab lokasi.</p>
            </div>
            <div class="flex gap-3"><button class="btn-primary">Simpan</button><a href="{{ route('pemda.assembly.index') }}" class="btn-quiet">Batal</a></div>
        </div>
        <div class="map min-h-[28rem]" role="application" aria-label="Peta pemilih koordinat; klik untuk mengisi lintang dan bujur"
             data-map='@json(['boundary' => $region->boundary, 'pick' => '#latitude,#longitude'])'></div>
    </form>

    @if ($item->exists)
        <form method="POST" action="{{ route('pemda.assembly.destroy', $item) }}" class="mt-12 pt-6 border-t border-rule" data-confirm="Hapus titik kumpul {{ $item->name }}? Warga tidak lagi mendapat rute ke titik ini.">
            @csrf @method('DELETE')
            <button class="btn-danger">Hapus titik kumpul</button>
        </form>
    @endif
</x-layouts.panel>
