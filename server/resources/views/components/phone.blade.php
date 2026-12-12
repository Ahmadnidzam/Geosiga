@props(['screen' => 'home'])
{{-- Drawn app screens, labelled SIMULASI because nothing here is a real alert. --}}
<div {{ $attributes->merge(['class' => 'w-[17rem] shrink-0 rounded-[2.8rem] bg-ink p-2 shadow-[0_30px_60px_-20px_rgb(28_24_23/0.45)]']) }} role="img"
     aria-label="{{ $screen === 'route' ? 'Contoh layar rute evakuasi GEOSIGA, mode simulasi' : 'Contoh layar beranda GEOSIGA, mode simulasi: langkah aksi dan menu utama' }}">
    <div aria-hidden="true" class="relative h-[34.5rem] rounded-[2.35rem] overflow-hidden bg-white text-ink flex flex-col">
        <p class="absolute top-3 inset-x-0 z-10 mx-auto w-fit rounded-full bg-ink text-white text-[0.65rem] font-bold px-4 py-1.5">SIMULASI</p>
        @if ($screen === 'route')
            <svg class="absolute inset-0 size-full" viewBox="0 82 256 460" preserveAspectRatio="xMidYMid slice" fill="none" stroke-linecap="round" stroke-linejoin="round">
                <path fill="#e8ebe6" d="M0 0h256v552H0z"/>
                <path fill="#cfdccb" d="M0 60c50-10 70 30 110 24s40-60 90-70h56v110c-40 20-90 10-120 40S40 210 0 190zM256 300c-40 0-60 30-60 70s30 60 60 60z"/>
                <path stroke="#b9d3dd" stroke-width="9" d="M-5 330c40-20 70 20 110 0s60-70 160-50"/>
                <path stroke="#fff" stroke-width="9" d="M-5 250c60 0 90-30 130-30s80 30 140 10M60-5c0 60 30 110 20 170s-40 110-20 200M190-5c-10 80 20 150 0 230s-50 90-40 170M-5 110c80 20 160-10 270 20"/>
                <path stroke="#fff" stroke-width="5" d="M120 60v100M20 180l60 10M200 150l60-20M130 330l130 20"/>
                <path stroke="#fff" stroke-width="11" d="M76 128c10 50-10 78 48 92 50 10 78 8 70 60-6 34-40 40-42 76"/>
                <path stroke="var(--color-accent)" stroke-width="6" d="M76 128c10 50-10 78 48 92 50 10 78 8 70 60-6 34-40 40-42 76"/>
                <circle cx="76" cy="128" r="11" fill="#366d8c" stroke="#fff" stroke-width="4"/>
                <circle cx="152" cy="356" r="15" fill="var(--color-accent)" stroke="#fff" stroke-width="3"/>
                <path stroke="#fff" stroke-width="2.4" d="M148 363v-14l10 4-10 4"/>
            </svg>
            <div class="relative mt-auto m-2 rounded-[1.9rem] bg-ink text-white p-3.5">
                <p class="text-center font-semibold">Titik kumpul</p>
                <div class="mt-3 grid grid-cols-2 rounded-2xl bg-white/10 py-2.5 text-center">
                    <p class="text-[0.65rem] text-white/75">Jarak<span class="block text-lg font-semibold text-white">2,8 km</span></p>
                    <p class="text-[0.65rem] text-white/75">Jalan kaki<span class="block text-lg font-semibold text-white">35 mnt</span></p>
                </div>
                <p class="mt-3 rounded-full bg-accent text-center text-sm font-semibold py-2.5">Mulai</p>
            </div>
        @else
            <div class="h-52 shrink-0 bg-cover bg-[50%_30%]" style="background-image:url('/img/merapi.webp')"></div>
            <div class="relative -mt-10 mx-3 rounded-3xl bg-white border border-rule p-4">
                <p class="font-semibold leading-tight">Apa yang harus saya lakukan?</p>
                <ol class="mt-3 space-y-2 text-xs">
                    @foreach (['Pakai masker', 'Bawa tas siaga', 'Ikuti rute evakuasi'] as $step)
                        <li class="flex items-center gap-2.5"><span class="size-6 rounded-full bg-accent text-white font-semibold grid place-items-center">{{ $loop->iteration }}</span>{{ $step }}</li>
                    @endforeach
                </ol>
                <p class="mt-3 rounded-full bg-accent text-white text-center text-sm font-semibold py-2.5">Lihat rute</p>
            </div>
            <p class="px-5 mt-4 text-sm font-semibold">Edukasi</p>
            <div class="mt-2 px-3 grid grid-cols-2 gap-2">
                @foreach (['sebelum', 'sesudah'] as $img)
                    <span class="h-14 rounded-xl bg-cover bg-[50%_60%]" style="background-image:url('/img/fase-{{ $img }}.webp')"></span>
                @endforeach
            </div>
            <div class="mt-auto grid grid-cols-5 px-2 pb-4 text-[0.58rem] text-center text-ink-soft">
                @foreach ([
                    'Beranda' => 'M3 11l9-8 9 8v10h-6v-6H9v6H3z',
                    'Peta' => 'M9 4L3 6v14l6-2 6 2 6-2V4l-6 2zM9 4v14M15 6v14',
                    'Evakuasi' => 'M6 21a2 2 0 1 0 0-4 2 2 0 0 0 0 4M18 7a2 2 0 1 0 0-4 2 2 0 0 0 0 4M8 19h7a4 4 0 0 0 0-8H9a3 3 0 0 1 0-6h7',
                    'Berita' => 'M4 5h13v14H6a2 2 0 0 1-2-2zM17 9h3v8a2 2 0 0 1-3 2M8 9h5M8 13h5',
                    'Waspada' => 'M12 4l9 16H3zM12 10v4M12 17v.01',
                ] as $label => $icon)
                    <span @class(['flex flex-col items-center gap-1', 'text-accent font-bold' => $loop->first])><x-icon :d="$icon" />{{ $label }}</span>
                @endforeach
            </div>
        @endif
    </div>
</div>
