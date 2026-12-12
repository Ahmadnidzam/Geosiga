<x-layouts.panel title="Titik kumpul">
    <div class="flex flex-wrap items-end justify-between gap-4">
        <div>
            <p class="eyebrow">{{ $region->name }}</p>
            <h1 class="display text-4xl lg:text-6xl mt-1">Titik kumpul</h1>
            <p class="mt-2 max-w-xl text-ink-soft">Tujuan evakuasi yang dipakai aplikasi warga untuk menghitung rute. Ikut terunduh di paket evakuasi offline.</p>
        </div>
        <a href="{{ route('pemda.assembly.create') }}" class="btn-primary">Tambah titik kumpul</a>
    </div>

    <div class="mt-8 sheet overflow-x-auto">
        <table class="table-ledger">
            <caption class="sr-only">Daftar titik kumpul</caption>
            <thead><tr><th scope="col">Nama</th><th scope="col">Koordinat</th><th scope="col">Kapasitas</th><th scope="col"><span class="sr-only">Aksi</span></th></tr></thead>
            <tbody>
                @forelse ($items as $p)
                    <tr>
                        <td class="max-sm:!block"><span class="font-bold">{{ $p->name }}</span>@if ($p->description)<br><span class="text-sm text-ink-soft">{{ Str::limit($p->description, 90) }}</span>@endif</td>
                        <td class="data text-sm whitespace-nowrap" data-label="Koordinat">{{ number_format($p->latitude, 5) }}, {{ number_format($p->longitude, 5) }}</td>
                        <td class="data" data-label="Kapasitas">{{ $p->capacity ? number_format($p->capacity, 0, ',', '.').' orang' : '—' }}</td>
                        <td class="text-right whitespace-nowrap">
                            <a href="{{ route('pemda.assembly.edit', $p) }}" class="btn-quiet">Ubah<span class="sr-only"> {{ $p->name }}</span></a>
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="4" class="py-10 text-center text-ink-soft">Belum ada titik kumpul. Tambahkan minimal satu agar warga mendapat rute evakuasi.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>
</x-layouts.panel>
