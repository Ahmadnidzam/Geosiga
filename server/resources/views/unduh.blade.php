<x-layouts.public title="Unduh APK · GEOSIGA" description="Unduh aplikasi GEOSIGA untuk Android 13 ke atas.">
    <section class="relative pb-10">
        <svg aria-hidden="true" class="trail absolute inset-0 size-full max-lg:hidden" viewBox="0 0 1440 760" preserveAspectRatio="none" fill="none">
            <path pathLength="1" vector-effect="non-scaling-stroke" d="M-10 470C110 360 260 370 330 450c10-150 260-200 400-70 60 60 70 130 30 130-60 0-30-290 200-350 190-50 340 80 490 240"/>
        </svg>
        <div class="wrap relative pt-10 lg:pt-14 grid lg:grid-cols-[1fr_auto] gap-14 items-center">
            <div class="lg:self-stretch flex flex-col justify-between gap-12">
                <div>
                    <h1 class="display text-[clamp(3rem,9vw,8.5rem)]">Unduh<span class="block text-accent">Geosiga</span></h1>
                    <p class="mt-5 text-lg">Android 13 ke atas{{ $apkMb ? " · {$apkMb} MB" : '' }}</p>
                    @if ($apkMb)
                        <a href="/geosiga.apk?v={{ filemtime(public_path('geosiga.apk')) }}" download class="btn-primary mt-7 !min-h-16 !px-12 text-lg">Unduh APK</a>
                    @else
                        <p role="status" class="mt-7 inline-flex items-center min-h-16 px-10 rounded-full border border-rule bg-white text-lg font-semibold text-ink-soft">APK belum tersedia</p>
                    @endif
                </div>
                <ol class="grid sm:grid-cols-3 max-sm:divide-y sm:divide-x divide-rule bg-white">
                    @foreach (['Unduh berkasnya', 'Izinkan pemasangan', 'Pasang dan buka'] as $step)
                        <li class="max-sm:py-3 max-sm:flex items-center gap-5 sm:px-6 sm:first:pl-0"><span class="block text-5xl font-medium">{{ $loop->iteration }}</span><span class="block sm:mt-2">{{ $step }}</span></li>
                    @endforeach
                </ol>
            </div>
            <div class="flex justify-center">
                <x-phone class="relative z-10 mt-16" />
                <x-phone screen="route" class="-ml-32 mb-16 max-sm:hidden" />
            </div>
        </div>
    </section>
</x-layouts.public>
