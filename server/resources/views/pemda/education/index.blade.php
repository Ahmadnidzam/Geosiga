<x-layouts.panel title="Edukasi">
    <div class="flex flex-wrap items-end justify-between gap-4">
        <div>
            <p class="eyebrow">Pra-bencana</p>
            <h1 class="display text-4xl lg:text-6xl mt-1">Materi edukasi</h1>
            <p class="mt-2 max-w-xl text-ink-soft">Tampil di menu Edukasi aplikasi warga dan bisa dibaca tanpa internet setelah terunduh.</p>
        </div>
        <a href="{{ route('pemda.education.create') }}" class="btn-primary">Tambah materi</a>
    </div>
    <div class="mt-8 sheet overflow-x-auto">
        <table class="table-ledger">
            <caption class="sr-only">Daftar materi edukasi</caption>
            <thead><tr><th scope="col">Judul</th><th scope="col">Jenis</th><th scope="col">Lampiran</th><th scope="col">Diperbarui</th><th scope="col"><span class="sr-only">Aksi</span></th></tr></thead>
            <tbody>
                @forelse ($items as $m)
                    <tr>
                        <td class="font-bold">{{ $m->title }}</td>
                        <td data-label="Jenis">{{ $kinds[$m->kind] ?? 'Umum' }}</td>
                        <td class="data text-sm" data-label="Lampiran">{{ $m->file_mime ? strtoupper(Str::after($m->file_mime, '/')).' · '.number_format($m->file_size / 1024, 0, ',', '.').' KB' : '—' }}</td>
                        <td class="data text-sm" data-label="Diperbarui">{{ $m->updated_at->timezone('Asia/Jakarta')->format('d/m/Y') }}</td>
                        <td class="text-right"><a href="{{ route('pemda.education.edit', $m) }}" class="btn-quiet">Ubah<span class="sr-only"> {{ $m->title }}</span></a></td>
                    </tr>
                @empty
                    <tr><td colspan="5" class="py-10 text-center text-ink-soft">Belum ada materi edukasi.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>
</x-layouts.panel>
