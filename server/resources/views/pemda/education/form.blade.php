<x-layouts.panel :title="$item->exists ? 'Ubah materi' : 'Tambah materi'">
    <a href="{{ route('pemda.education.index') }}" class="text-accent font-bold underline underline-offset-4">← Materi edukasi</a>
    <h1 class="display text-4xl lg:text-6xl mt-3">{{ $item->exists ? 'Ubah materi' : 'Tambah materi' }}</h1>
    <form method="POST" enctype="multipart/form-data" action="{{ $item->exists ? route('pemda.education.update', $item) : route('pemda.education.store') }}" class="mt-6 sheet p-5 lg:p-8 max-w-3xl space-y-5">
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
            <label for="body" class="label">Isi materi <span aria-hidden="true">*</span></label>
            <textarea id="body" name="body" rows="12" required maxlength="20000" class="field" @error('body') aria-invalid="true" aria-describedby="body-error" @enderror>{{ old('body', $item->body) }}</textarea>
            <x-field-error name="body" />
        </div>
        <div>
            <label for="file" class="label">Lampiran (opsional)</label>
            <input id="file" name="file" type="file" accept=".pdf,.jpg,.jpeg,.png,.webp" class="field py-2" aria-describedby="file-hint" @error('file') aria-invalid="true" @enderror>
            <p id="file-hint" class="hint">PDF, JPG, PNG, atau WEBP, maksimal 5 MB. @if ($item->file_path) Lampiran sekarang: {{ strtoupper(Str::after($item->file_mime, '/')) }}; unggah berkas baru untuk menggantinya. @endif</p>
            <x-field-error name="file" />
        </div>
        <div class="flex gap-3"><button class="btn-primary">Simpan</button><a href="{{ route('pemda.education.index') }}" class="btn-quiet">Batal</a></div>
    </form>
    @if ($item->exists)
        <form method="POST" action="{{ route('pemda.education.destroy', $item) }}" class="mt-12 pt-6 border-t border-rule" data-confirm="Hapus materi ini beserta lampirannya?">
            @csrf @method('DELETE')
            <button class="btn-danger">Hapus materi</button>
        </form>
    @endif
</x-layouts.panel>
