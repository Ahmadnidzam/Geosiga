<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>{{ $title ?? 'Panel' }} · GEOSIGA Pemda</title>
    <link rel="icon" href="/favicon.ico" sizes="any">
    <link rel="apple-touch-icon" href="/apple-touch-icon.png">
    @vite(['resources/css/app.css', 'resources/js/app.js'])
</head>
<body class="min-h-dvh lg:grid lg:grid-cols-[17rem_1fr]">
    <a href="#isi" class="sr-only focus:not-sr-only focus:fixed focus:top-2 focus:left-2 focus:z-50 btn-primary">Lompat ke isi</a>

    <header class="contours text-paper lg:min-h-dvh lg:sticky lg:top-0 flex flex-col no-print">
        <div class="px-5 pt-6 pb-4">
            <p class="font-display text-2xl tracking-tight text-paper flex items-center gap-2.5">
                <img src="/logo-geosiga.png" alt="" class="size-9 rounded-lg" width="36" height="36">GEOSIGA
            </p>
            <p class="eyebrow !text-paper/60 mt-1">Panel Pemda/BPBD</p>
            <p class="mt-4 font-bold leading-snug">{{ auth()->user()->region->name }}</p>
            <p class="text-sm text-paper/70">{{ auth()->user()->name }}</p>
        </div>
        @php
            $nav = [
                ['pemda.dashboard', 'pemda.dashboard', 'Ringkasan', 'M3 12h4l3-8 4 16 3-8h4'],
                ['pemda.residents', 'pemda.residents', 'Warga terdampak', 'M16 19v-1a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v1M9 10a3 3 0 1 0 0-6 3 3 0 0 0 0 6M22 19v-1a4 4 0 0 0-3-3.9M16 4.1a3 3 0 0 1 0 5.8'],
                ['pemda.assembly.index', 'pemda.assembly.*', 'Titik kumpul', 'M12 21s-7-6.3-7-12a7 7 0 0 1 14 0c0 5.7-7 12-7 12zM12 11a2 2 0 1 0 0-4 2 2 0 0 0 0 4'],
                ['pemda.guides.index', 'pemda.guides.*', 'Panduan lokal', 'M4 4h11l5 5v11H4zM14 4v6h6M8 13h8M8 17h5'],
                ['pemda.education.index', 'pemda.education.*', 'Edukasi', 'M2 7l10-4 10 4-10 4zM6 9v6c3 2 9 2 12 0V9'],
            ];
        @endphp
        <nav aria-label="Menu utama" class="px-3 flex lg:flex-col gap-1 overflow-x-auto pb-3 lg:pb-0">
            @foreach ($nav as [$route, $pattern, $label, $icon])
                <a href="{{ route($route) }}" class="nav-link shrink-0" @if (request()->routeIs($pattern)) aria-current="page" @endif>
                    <svg aria-hidden="true" class="size-5 shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="{{ $icon }}"/></svg>
                    {{ $label }}
                </a>
            @endforeach
        </nav>
        <form method="POST" action="{{ route('logout') }}" class="px-3 py-5 mt-auto hidden lg:block border-t border-white/10">
            @csrf
            <button class="nav-link w-full">Keluar</button>
        </form>
    </header>

    <main id="isi" tabindex="-1" class="px-5 py-8 lg:px-10 lg:py-10 max-w-6xl w-full">
        @if (session('status'))
            <p role="status" class="mb-6 sheet border-l-4 !border-l-accent px-4 py-3 font-bold">{{ session('status') }}</p>
        @endif
        {{ $slot }}
        <form method="POST" action="{{ route('logout') }}" class="mt-10 lg:hidden no-print">
            @csrf
            <button class="btn-quiet">Keluar</button>
        </form>
    </main>
</body>
</html>
