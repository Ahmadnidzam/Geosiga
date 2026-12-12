<x-layouts.panel :title="$item->exists ? 'Ubah panduan' : 'Tulis panduan'">
    <a href="{{ route('pemda.guides.index') }}" class="text-accent font-bold underline underline-offset-4">← Panduan lokal</a>
    <h1 class="display text-4xl lg:text-6xl mt-3">{{ $item->exists ? 'Ubah panduan' : 'Tulis panduan' }}</h1>
    <form method="POST" action="{{ $item->exists ? route('pemda.guides.update', $item) : route('pemda.guides.store') }}" class="mt-6 sheet p-5 lg:p-8 max-w-3xl space-y-5">
        @csrf
        @if ($item->exists) @method('PUT') @endif
        <div>
            <label for="kind" class="label">Jenis bencana</label>
            <select id="kind" name="kind" class="field">
                <option value="">Umum (semua jenis)</option>
                @foreach ($kinds as $k => $label) <option value="{{ $k }}" @selected(old('kind', $item->kind) === $k)>{{ $label }}</option> @endforeach
            </select>
        </div>
        <div>
            <label for="title" class="label">Judul <span aria-hidden="true">*</span></label>
            <input id="title" name="title" required maxlength="160" class="field" value="{{ old('title', $item->title) }}" @error('title') aria-invalid="true" aria-describedby="title-error" @enderror>
            <x-field-error name="title" />
        </div>
        <div>
            <label for="body" class="label">Isi panduan <span aria-hidden="true">*</span></label>
            <textarea id="body" name="body" rows="12" required maxlength="10000" class="field" aria-describedby="body-hint" @error('body') aria-invalid="true" @enderror>{{ old('body', $item->body) }}</textarea>
            <p id="body-hint" class="hint">Tulis langkah singkat, satu per baris. Jangan menulis prakiraan status gunung api; status selalu mengikuti MAGMA.</p>
            <x-field-error name="body" />
        </div>
        <div class="flex gap-3"><button class="btn-primary">Simpan</button><a href="{{ route('pemda.guides.index') }}" class="btn-quiet">Batal</a></div>
    </form>
    @if ($item->exists)
        <form method="POST" action="{{ route('pemda.guides.destroy', $item) }}" class="mt-12 pt-6 border-t border-rule" data-confirm="Hapus panduan ini?">
            @csrf @method('DELETE')
            <button class="btn-danger">Hapus panduan</button>
        </form>
    @endif
</x-layouts.panel>
