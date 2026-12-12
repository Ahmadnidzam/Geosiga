<x-layouts.public title="Unduh APK · GEOSIGA" description="Unduh aplikasi GEOSIGA untuk Android 13 ke atas.">
    <section class="px-2 sm:px-4">
        <div class="relative isolate overflow-hidden rounded-[2rem] sm:rounded-[2.5rem] bg-forest text-white">
            <img src="/img/merapi.webp" alt="" width="1493" height="640" class="absolute inset-0 -z-20 size-full object-cover">
            <div class="absolute inset-0 -z-10 bg-gradient-to-r from-basalt/95 via-basalt/75 to-basalt/20 max-lg:to-basalt/75"></div>
            <div class="on-dark max-w-6xl mx-auto px-6 py-14 lg:py-16 grid lg:grid-cols-[1fr_auto] gap-14 items-center">
                <div>
                    <h1 class="!text-white text-5xl lg:text-7xl">Unduh GEOSIGA</h1>
                    <p class="mt-4 text-lg">Android 13 ke atas{{ $apkMb ? " · {$apkMb} MB" : '' }}</p>
                    @if ($apkMb)
                        <a href="/geosiga.apk" download class="btn-primary mt-8"><x-icon d="M12 3v12M7 10l5 5 5-5M4 20h16" />Unduh APK</a>
                    @else
                        <p role="status" class="mt-8 inline-flex items-center min-h-12 px-6 rounded-full bg-white/15 font-bold">APK belum tersedia</p>
                    @endif
                    <ol class="mt-12 grid sm:grid-cols-3 gap-6 max-w-2xl">
                        @foreach (['Unduh berkasnya', 'Buka, izinkan pemasangan', 'Pasang dan jalankan'] as $step)
                            <li class="border-t border-white/30 pt-4"><span class="font-display font-bold text-3xl">{{ $loop->iteration }}</span><p class="mt-1">{{ $step }}</p></li>
                        @endforeach
                    </ol>
                </div>
                <x-phone class="mx-auto" />
            </div>
        </div>
    </section>
</x-layouts.public>
