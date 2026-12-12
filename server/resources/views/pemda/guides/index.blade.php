<x-layouts.panel title="Panduan lokal">
    <div class="flex flex-wrap items-end justify-between gap-4">
        <div>
            <p class="eyebrow">Arahan pemda</p>
            <h1 class="display text-4xl lg:text-6xl mt-1">Panduan lokal</h1>
            <p class="mt-2 max-w-xl text-ink-soft">Langkah khusus wilayah (jalur, kontak, kebiasaan setempat) yang ditampilkan di samping arahan umum saat ada peringatan.</p>
        </div>
        <a href="{{ route('pemda.guides.create') }}" class="btn-primary">Tulis panduan</a>
    </div>
    <ul class="mt-8 grid md:grid-cols-2 gap-4">
        @forelse ($items as $g)
            <li class="sheet p-5 flex flex-col">
                <p class="eyebrow">{{ $kinds[$g->kind] ?? 'Umum' }}</p>
                <h2 class="text-xl mt-1">{{ $g->title }}</h2>
                <p class="mt-2 text-ink-soft line-clamp-3">{{ $g->body }}</p>
                <div class="mt-4 pt-3 border-t border-rule flex items-center justify-between gap-3">
                    <span class="text-sm text-ink-soft">Diperbarui <span class="data">{{ $g->updated_at->timezone('Asia/Jakarta')->format('d/m/Y') }}</span></span>
                    <a href="{{ route('pemda.guides.edit', $g) }}" class="btn-quiet">Ubah<span class="sr-only"> {{ $g->title }}</span></a>
                </div>
            </li>
        @empty
            <li class="sheet p-10 text-center text-ink-soft md:col-span-2">Belum ada panduan lokal.</li>
        @endforelse
    </ul>
</x-layouts.panel>
