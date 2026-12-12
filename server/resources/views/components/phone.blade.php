{{-- Drawn app screen, labelled SIMULASI because it is not a real alert. --}}
<div {{ $attributes->merge(['class' => 'w-[17.5rem] rounded-[2.6rem] bg-[#0b1512] p-2.5 shadow-2xl shadow-black/40']) }} role="img" aria-label="Contoh layar aplikasi GEOSIGA dalam mode simulasi: langkah aksi dan menu utama">
    <div aria-hidden="true" class="rounded-[2.1rem] overflow-hidden bg-paper text-ink">
        <div class="h-52 bg-cover bg-[50%_55%]" style="background-image:url('/img/merapi-tegak.webp')">
            <p class="bg-ink text-white text-center text-xs font-bold py-1.5">SIMULASI</p>
        </div>
        <div class="relative -mt-12 mx-3 rounded-2xl bg-white p-4 shadow-lg shadow-black/10">
            <p class="font-display font-bold leading-tight">Apa yang harus saya lakukan?</p>
            <ol class="mt-3 space-y-2 text-sm">
                @foreach (['Pakai masker', 'Bawa tas siaga', 'Ikuti rute evakuasi'] as $step)
                    <li class="flex items-center gap-2.5"><span class="size-6 rounded-full bg-accent text-white text-xs font-bold grid place-items-center">{{ $loop->iteration }}</span>{{ $step }}</li>
                @endforeach
            </ol>
            <p class="mt-4 rounded-full bg-accent text-white text-center text-sm font-bold py-2.5">Lihat rute</p>
        </div>
        <div class="grid grid-cols-5 px-2 pt-5 pb-5 text-[0.65rem] text-center text-ink-soft">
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
    </div>
</div>
