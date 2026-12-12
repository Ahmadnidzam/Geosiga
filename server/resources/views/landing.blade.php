@php
    $phases = [
        ['Sebelum', 'Belajar dan berlatih.', 'sebelum', 'from-[#14382e]'],
        ['Saat', 'Peringatan, langkah, rute.', 'saat', 'from-[#7a2b00]'],
        ['Sesudah', 'Berita resmi terbaru.', 'sesudah', 'from-[#1d4a63]'],
    ];
    $features = [
        ['Peringatan bertingkat', 'Suara, getar, layar penuh.', 'M6 16V11a6 6 0 0 1 12 0v5l2 2H4zM10 21h4M3 8a9 9 0 0 1 3-5M21 8a9 9 0 0 0-3-5'],
        ['Rute evakuasi', 'Menghindari zona bahaya PVMBG.', 'M6 21a2 2 0 1 0 0-4 2 2 0 0 0 0 4M18 7a2 2 0 1 0 0-4 2 2 0 0 0 0 4M8 19h7a4 4 0 0 0 0-8H9a3 3 0 0 1 0-6h7'],
        ['Paket offline', 'Peta, rute, dan langkah tersimpan.', 'M12 3v12M7 10l5 5 5-5M4 20h16'],
        ['Asisten AI', 'Menjawab dari data resmi.', 'M4 5h16v11H10l-5 4v-4H4zM9 10.5v.01M12 10.5v.01M15 10.5v.01'],
        ['Untuk semua', 'Suara, teks besar, kontras tinggi.', 'M12 6a2 2 0 1 0 0-4 2 2 0 0 0 0 4M4 8l8 2 8-2M12 10v5M12 15l-4 7M12 15l4 7'],
    ];
    // Names only: PVMBG, Badan Geologi and ESDM logos are not allowed (Technical Provisions 8.5).
    $sources = [
        'Data' => [
            ['MAGMA Indonesia, PVMBG', 'https://magma.esdm.go.id'], ['BMKG', 'https://data.bmkg.go.id'],
            ['BNPB', 'https://bnpb.go.id'], ['OpenStreetMap', 'https://www.openstreetmap.org/copyright'],
        ],
        'Teknologi' => [
            ['Flutter', 'https://flutter.dev'], ['Laravel', 'https://laravel.com'], ['MapLibre', 'https://maplibre.org'],
            ['llama.cpp', 'https://github.com/ggml-org/llama.cpp'], ['z.ai', 'https://z.ai'], ['Firebase', 'https://firebase.google.com'],
        ],
    ];
    $arrow = 'M12 3v12M7 10l5 5 5-5M4 20h16';
@endphp
<x-layouts.public title="GEOSIGA · Siap, pahami, selamat" description="Aplikasi pendamping warga saat bencana geologi. Data MAGMA Indonesia dan BMKG.">
    <section class="px-2 sm:px-4">
        <div class="relative overflow-hidden rounded-[2rem] sm:rounded-[2.5rem] bg-forest h-[calc(100dvh-6rem)] min-h-[35rem] max-h-[50rem]">
            <h1 class="sr-only">GEOSIGA</h1>
            {{-- Sky, then the name, then the mountain cut-out: the name stands behind Merapi. --}}
            @foreach ([
                ['hidden [@media(min-aspect-ratio:3/2)]:block', 1493, 640, 'merapi', 226, 207, 930, '#fff'],
                ['[@media(min-aspect-ratio:3/2)]:hidden', 756, 965, 'merapi-tegak', 530, 95, 425, 'var(--color-accent)'],
            ] as [$show, $w, $h, $img, $y, $size, $len, $fill])
                <svg aria-hidden="true" class="absolute inset-0 size-full {{ $show }}" viewBox="0 0 {{ $w }} {{ $h }}" preserveAspectRatio="xMidYMid slice">
                    <image href="/img/{{ $img }}.webp" width="{{ $w }}" height="{{ $h }}"/>
                    <text x="{{ $w / 2 }}" y="{{ $y }}" text-anchor="middle" textLength="{{ $len }}" font-size="{{ $size }}" font-weight="800" fill="{{ $fill }}" class="rise font-display">GEOSIGA</text>
                    <image href="/img/{{ $img }}-depan.webp" width="{{ $w }}" height="{{ $h }}"/>
                </svg>
            @endforeach
            <div class="absolute inset-x-0 bottom-0 h-1/2 bg-gradient-to-t from-basalt/90 to-transparent"></div>

            <div class="on-dark absolute inset-x-0 bottom-0 p-5 sm:p-8 lg:p-10 flex flex-wrap items-end justify-between gap-6">
                <div class="text-white">
                    <p class="font-display font-bold text-4xl lg:text-5xl leading-none tracking-tight">Siap. Pahami. Selamat.</p>
                    <p class="mt-3 text-lg text-white/90">Pendamping warga saat bencana geologi.</p>
                    <a href="{{ route('download') }}" class="btn-primary mt-6"><x-icon :d="$arrow" />Unduh APK</a>
                </div>
                <div class="rounded-3xl bg-white p-5 w-full sm:w-[23rem] max-sm:hidden">@include('landing-status')</div>
            </div>
        </div>
        <div class="sheet mt-3 p-5 sm:hidden">@include('landing-status')</div>
    </section>

    <section id="fitur" class="scroll-mt-4 max-w-7xl mx-auto px-4 sm:px-6 py-20 lg:py-28">
        <h2 class="text-4xl lg:text-6xl max-w-xl">Menemani di setiap saat.</h2>
        <ul class="mt-10 grid md:grid-cols-3 gap-4">
            @foreach ($phases as [$name, $text, $img, $tint])
                <li class="relative isolate overflow-hidden rounded-[2rem] aspect-[4/5] flex items-end p-7 text-white bg-forest">
                    <img src="/img/fase-{{ $img }}.webp" alt="" loading="lazy" width="960" height="1200" class="absolute inset-0 -z-20 size-full object-cover">
                    <div class="absolute inset-0 -z-10 bg-gradient-to-t {{ $tint }} via-transparent to-transparent"></div>
                    <div>
                        <h3 class="!text-white text-4xl">{{ $name }}</h3>
                        <p class="mt-2 text-lg">{{ $text }}</p>
                    </div>
                </li>
            @endforeach
        </ul>
    </section>

    <section id="aplikasi" class="scroll-mt-4 px-2 sm:px-4">
        <div class="contours rounded-[2rem] sm:rounded-[2.5rem] text-white px-6 py-16 lg:p-20">
            <div class="max-w-6xl mx-auto grid lg:grid-cols-[auto_1fr] gap-14 lg:gap-24 items-center">
                <x-phone class="mx-auto" />
                <div>
                    <h2 class="!text-white text-4xl lg:text-6xl">Tetap berguna tanpa sinyal.</h2>
                    <ul class="mt-10">
                        @foreach ($features as [$name, $text, $icon])
                            <li class="flex items-center gap-5 py-4 border-t border-white/15">
                                <x-icon :d="$icon" class="size-7 text-[#ffb27d]" />
                                <div class="sm:flex flex-1 items-baseline justify-between gap-6">
                                    <h3 class="!text-white text-xl lg:text-2xl">{{ $name }}</h3>
                                    <p class="text-white/80 sm:text-right">{{ $text }}</p>
                                </div>
                            </li>
                        @endforeach
                    </ul>
                </div>
            </div>
        </div>
    </section>

    <section id="sumber" class="scroll-mt-4 max-w-7xl mx-auto px-4 sm:px-6 py-20 lg:py-28">
        <h2 class="text-4xl lg:text-6xl">Sumber dan teknologi.</h2>
        @foreach ($sources as $group => $items)
            <div class="mt-10 grid md:grid-cols-[10rem_1fr] gap-4 items-start">
                <h3 class="text-xl md:pt-3">{{ $group }}</h3>
                <ul class="flex flex-wrap gap-3">
                    @foreach ($items as [$name, $url])
                        <li><a href="{{ $url }}" target="_blank" rel="noopener" @class([
                            'inline-flex items-center rounded-full bg-white border border-rule font-display font-bold text-basalt hover:border-accent hover:text-accent transition-colors duration-150',
                            'min-h-16 px-7 text-xl lg:text-2xl' => $group === 'Data', 'min-h-12 px-5' => $group !== 'Data',
                        ])>{{ $name }}<span class="sr-only"> (tab baru)</span></a></li>
                    @endforeach
                </ul>
            </div>
        @endforeach
    </section>

    <section class="px-2 sm:px-4">
        <div class="on-dark rounded-[2rem] sm:rounded-[2.5rem] bg-accent text-white px-6 py-14 lg:px-20 lg:py-20 flex flex-wrap items-center justify-between gap-8">
            <h2 class="!text-white text-4xl lg:text-6xl max-w-2xl">Siapkan sebelum sinyal hilang.</h2>
            <a href="{{ route('download') }}" class="btn bg-white text-accent hover:bg-accent-wash"><x-icon :d="$arrow" />Unduh APK</a>
        </div>
    </section>
</x-layouts.public>
