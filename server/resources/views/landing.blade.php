@php
    $phases = [
        ['sebelum', 'Sebelum', 'Belajar dan berlatih.'],
        ['saat', 'Saat', 'Peringatan, langkah, dan rute.'],
        ['sesudah', 'Sesudah', 'Berita resmi terbaru.'],
    ];
    // Names only: PVMBG, Badan Geologi and ESDM logos are not allowed (Technical Provisions 8.5).
    $sources = [
        ['MAGMA Indonesia', 'PVMBG', 'https://magma.esdm.go.id'], ['BMKG', 'Data Terbuka', 'https://data.bmkg.go.id'],
        ['BNPB', 'Panduan', 'https://bnpb.go.id'], ['OpenStreetMap', 'Peta dan jalan', 'https://www.openstreetmap.org/copyright'],
    ];
@endphp
<x-layouts.public title="GEOSIGA · Siap, pahami, selamat" description="Aplikasi pendamping warga saat bencana geologi. Data MAGMA Indonesia dan BMKG.">
    <section class="wrap pt-8 lg:pt-10">
        <div class="flex flex-wrap items-start justify-between gap-x-10 gap-y-6">
            <h1 class="display text-[clamp(2.9rem,10vw,10rem)]">Siap, pahami<span class="block text-accent">Selamat</span></h1>
            <div class="w-full sm:w-[17rem] lg:pt-4">
                <p class="text-lg leading-snug">Pendamping warga saat bencana geologi.</p>
                <a href="{{ route('download') }}" class="btn-primary w-full mt-5 !min-h-16 text-lg">Unduh APK</a>
            </div>
        </div>
        <img src="/img/merapi.webp" alt="Lukisan Gunung Merapi dan sawah terasering" width="1493" height="640" fetchpriority="high"
             class="mt-8 w-full h-[clamp(16rem,35vw,32rem)] object-cover object-[50%_40%] rounded-2xl lg:rounded-3xl">
    </section>

    <section id="video" class="wrap scroll-mt-8 pt-20 lg:pt-28">
        <h2 class="display text-[clamp(2.5rem,5.6vw,5.5rem)]">Lihat cara<br>kerjanya</h2>
        <iframe src="https://www.youtube-nocookie.com/embed/SvcBGSWxbro" title="Video demo GEOSIGA" loading="lazy" allowfullscreen
                allow="encrypted-media; picture-in-picture; web-share" referrerpolicy="strict-origin-when-cross-origin"
                class="mt-10 w-full aspect-video rounded-2xl lg:rounded-3xl bg-ink"></iframe>
        <p class="mt-4"><a href="https://youtu.be/SvcBGSWxbro" target="_blank" rel="noopener" class="underline">Tonton di YouTube<span class="sr-only"> (tab baru)</span></a></p>
    </section>

    <section id="aplikasi" class="relative scroll-mt-4 mt-20 lg:mt-28">
        {{-- One hand-drawn trail, passing behind the phones. --}}
        <svg aria-hidden="true" class="trail absolute inset-0 size-full max-lg:hidden" viewBox="0 0 1440 760" preserveAspectRatio="none" fill="none">
            <path pathLength="1" d="M-10 500C90 380 250 380 316 460c-10-170 260-250 420-100 70 70 90 130 50 130-70 0-40-290 190-360 190-50 330 80 480 250"/>
        </svg>
        <div class="wrap relative grid lg:grid-cols-[1fr_auto] gap-14 items-end">
            <div class="lg:self-stretch flex flex-col justify-between gap-14 lg:gap-40">
                <div>
                    <h2 class="display text-[clamp(2.5rem,5.6vw,5.5rem)]">Tetap jalan<br>tanpa sinyal</h2>
                    <p class="mt-5 text-lg">Peta, rute, dan langkah tersimpan di HP.</p>
                    <a href="#fitur" class="btn-primary mt-7">Lihat fitur</a>
                </div>
                @include('landing-status')
            </div>
            <div class="flex justify-center">
                <x-phone screen="route" class="relative z-10 sm:mt-24" />
                <x-phone class="-ml-32 mb-24 max-sm:hidden" />
            </div>
        </div>
    </section>

    <section id="fitur" class="wrap scroll-mt-8 pt-24 lg:pt-36">
        <div class="flex flex-wrap items-end justify-between gap-6">
            <h2 class="display text-[clamp(2.5rem,5.6vw,5.5rem)]">Menemani<br>setiap saat</h2>
            <p class="text-lg max-w-56 lg:pb-2">Sebelum, saat, dan sesudah bencana.</p>
        </div>
        <ul class="mt-10 grid md:grid-cols-3 gap-4">
            @foreach ($phases as [$img, $name, $text])
                <li class="sheet p-3.5 pb-7">
                    <img src="/img/fase-{{ $img }}.webp" alt="" loading="lazy" width="960" height="1200" class="w-full aspect-[1.08] object-cover object-[50%_65%] rounded-xl">
                    <h3 class="mt-6 px-1 text-3xl font-medium">{{ $name }}</h3>
                    <p class="mt-2 px-1 text-ink-soft">{{ $text }}</p>
                </li>
            @endforeach
        </ul>
    </section>

    <section class="relative mt-24 lg:mt-36">
        <svg aria-hidden="true" class="trail absolute inset-0 size-full max-lg:hidden" viewBox="0 0 1440 640" preserveAspectRatio="none" fill="none">
            <path pathLength="1" d="M-10 430C60 250 250 120 440 130c220 10 330 190 300 430-10 50-60 40-50 0 30-60 290-20 370 50 80-70 260-90 400-30"/>
        </svg>
        <div class="wrap relative grid lg:grid-cols-2 gap-16 items-center">
            <div class="relative mx-auto w-[17rem]">
                <div aria-hidden="true" class="max-sm:hidden">
                    <div class="tilt -left-32 top-16 -rotate-6 bg-accent text-white"><x-icon class="size-8" d="M6 16V11a6 6 0 0 1 12 0v5l2 2H4zM10 21h4M3 8a9 9 0 0 1 3-5M21 8a9 9 0 0 0-3-5" /><span>Suara<br>dan getar</span></div>
                    <div class="tilt -left-28 bottom-14 rotate-[9deg] bg-[#354450] text-white"><span class="text-4xl font-medium leading-none">A<span class="text-xl">a</span></span><span>Teks<br>besar</span></div>
                </div>
                <x-phone class="relative" />
                <div aria-hidden="true" class="tilt max-sm:hidden -right-28 top-52 rotate-6 bg-[#aacad4]"><x-icon class="size-8" d="M4 5h16v11H10l-5 4v-4H4zM9 10.5v.01M12 10.5v.01M15 10.5v.01" /><span>Asisten<br>AI</span></div>
            </div>
            <div class="relative">
                <h2 class="display text-[clamp(2.5rem,5vw,5rem)]">Satu aplikasi<br>untuk semua</h2>
                <ul class="mt-7 text-lg divide-y divide-rule border-y border-rule bg-white max-w-lg">
                    @foreach (['Peringatan' => 'Sesuai lokasi', 'Rute' => 'Menghindari zona PVMBG', 'Asisten AI' => 'Dari data resmi', 'Akses' => 'Suara, getar, teks besar'] as $name => $text)
                        <li class="py-3 flex justify-between gap-6"><span class="font-semibold">{{ $name }}</span><span class="text-ink-soft text-right">{{ $text }}</span></li>
                    @endforeach
                </ul>
                <a href="{{ route('download') }}" class="btn-primary mt-8">Unduh APK</a>
            </div>
        </div>
    </section>

    <section id="sumber" class="wrap scroll-mt-8 pt-24 lg:pt-36">
        <h2 class="display text-[clamp(2.5rem,5.6vw,5.5rem)]">Sumber data</h2>
        <ul class="mt-10 grid sm:grid-cols-2 lg:grid-cols-4 gap-4">
            @foreach ($sources as [$name, $role, $url])
                <li><a href="{{ $url }}" target="_blank" rel="noopener" class="sheet h-full min-h-28 lg:min-h-40 p-6 flex flex-col justify-between hover:border-accent transition-colors duration-150">
                    <span class="text-2xl font-medium leading-tight">{{ $name }}</span><span class="text-ink-soft">{{ $role }}<span class="sr-only"> (tab baru)</span></span>
                </a></li>
            @endforeach
        </ul>
    </section>

    <section class="wrap pt-24 lg:pt-36">
        <div class="relative isolate overflow-hidden rounded-2xl lg:rounded-3xl min-h-[26rem] p-7 lg:p-12">
            <img src="/img/merapi.webp" alt="" loading="lazy" width="1493" height="640" class="absolute inset-0 -z-20 size-full object-cover">
            <div class="absolute inset-0 -z-10 bg-gradient-to-br from-white/75 to-transparent to-55%"></div>
            <h2 class="display text-[clamp(2.5rem,5vw,5rem)]">Siapkan<br>sekarang</h2>
            <a href="{{ route('download') }}" class="btn-primary mt-7">Unduh APK</a>
            <p class="glass right-7 bottom-28 lg:right-12">Android 13+</p>
            <p class="glass right-16 bottom-8 lg:right-36">Bisa offline</p>
        </div>
    </section>
</x-layouts.public>
