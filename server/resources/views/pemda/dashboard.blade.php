<x-layouts.panel title="Ringkasan">
    <div class="relative isolate overflow-hidden rounded-[2rem] bg-forest text-white p-6 lg:p-8 min-h-64 flex flex-wrap items-end justify-between gap-6">
        <img src="/img/merapi.webp" alt="" width="1493" height="640" class="absolute inset-0 -z-20 size-full object-cover object-[50%_35%]">
        <div class="absolute inset-0 -z-10 bg-gradient-to-t from-basalt/95 via-basalt/55 to-transparent"></div>
        <div>
            <p class="font-bold">Ringkasan situasi</p>
            <h1 class="!text-white text-4xl lg:text-5xl mt-1">{{ $region->name }}</h1>
        </div>
        <x-source-note :at="$fetchedAt" class="max-w-md !text-white" />
    </div>

    @if ($stale)
        <p role="alert" class="mt-6 sheet border-l-4 !border-l-danger px-4 py-3">
            <strong>Data status gunung api tidak terkini.</strong>
            {{ $fetchedAt ? 'Terakhir diperbarui '.$fetchedAt->timezone('Asia/Jakarta')->format('d/m/Y H.i').' WIB.' : 'Belum pernah diperbarui.' }}
            Jangan dipakai sebagai keadaan saat ini; cek kanal resmi MAGMA Indonesia.
        </p>
    @endif

    {{-- Only while the region is affected: the residents page is closed otherwise. --}}
    @if ($threats && $stats['open_help'])
        <section aria-label="Permintaan bantuan" class="on-dark mt-4 rounded-3xl bg-danger text-white p-5 lg:px-8 flex flex-wrap items-center justify-between gap-4">
            <p class="font-display font-bold text-2xl">{{ number_format($stats['open_help'], 0, ',', '.') }} permintaan bantuan belum ditangani</p>
            <a href="{{ route('pemda.residents') }}" class="btn bg-white text-danger hover:bg-danger-wash">Lihat dan hubungi</a>
        </section>
    @endif

    <section aria-label="Statistik" class="mt-4 grid grid-cols-2 lg:grid-cols-4 gap-4">
        @foreach ([
            ['pemda_consent', 'Warga menyetujui berbagi data', 'pemda.residents'],
            ['verified', 'Nomor HP terverifikasi', 'pemda.residents'],
            ['open_help', 'Permintaan bantuan terbuka', 'pemda.residents'],
            ['assembly_points', 'Titik kumpul', 'pemda.assembly.index'],
        ] as [$key, $label, $to])
            <a href="{{ route($to) }}" class="sheet p-5 lg:p-6 reveal hover:bg-accent-wash transition-colors duration-150">
                <p class="data font-display font-bold text-5xl tracking-tight text-basalt">{{ number_format($stats[$key], 0, ',', '.') }}</p>
                <p class="mt-1 text-sm text-ink-soft">{{ $label }}</p>
            </a>
        @endforeach
    </section>

    <div class="mt-4 grid xl:grid-cols-[2fr_3fr] gap-4">
    <section aria-labelledby="threat-h" class="sheet p-6 reveal">
        <h2 id="threat-h" class="text-2xl">Status wilayah</h2>
        @if ($threats)
            <p class="mt-2 font-bold text-danger">Wilayah terdampak. Data warga yang menyetujui dapat dibuka di halaman Warga terdampak.</p>
            <ul class="mt-3 space-y-1 list-disc pl-5">
                @foreach ($threats as $t) <li>{{ $t }}</li> @endforeach
            </ul>
        @else
            <p class="mt-2">Tidak ada peringatan tingkat 2 ke atas untuk wilayah ini. Data warga perorangan tertutup; hanya statistik yang tampil.</p>
        @endif

        <h3 class="eyebrow mt-6">Gunung api yang memengaruhi wilayah</h3>
        <ul class="mt-3 flex flex-wrap gap-3">
            @forelse ($volcanoes as $v)
                <li class="flex items-center gap-3"><span class="font-bold">{{ $v->name }}</span> <x-level :level="$v->level" :status="$v->status" />
                    @if ($v->valid_from) <span class="text-sm text-ink-soft">sejak <span class="data">{{ $v->valid_from->format('d/m/Y') }}</span></span> @endif
                </li>
            @empty
                <li class="text-ink-soft">Data status belum tersedia.</li>
            @endforelse
        </ul>
    </section>

    <section aria-labelledby="map-h" class="sheet p-6">
        <div class="flex flex-wrap items-baseline justify-between gap-2">
            <h2 id="map-h" class="text-2xl">Peta wilayah dan titik kumpul</h2>
            <a href="{{ route('pemda.assembly.create') }}" class="btn-quiet">Tambah titik kumpul</a>
        </div>
        <div class="map mt-4" role="img" aria-label="Peta batas {{ $region->name }} dengan {{ $stats['assembly_points'] }} titik kumpul"
             data-map='@json(['boundary' => $region->boundary, 'points' => $points])'></div>
        <p class="mt-2 text-sm text-ink-soft">Batas wilayah dan peta dasar © kontributor OpenStreetMap (ODbL), tile OpenFreeMap.</p>
    </section>
    </div>
</x-layouts.panel>
