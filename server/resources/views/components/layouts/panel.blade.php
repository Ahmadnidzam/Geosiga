@php $exit = 'M9 4H5v16h4M15 8l4 4-4 4M19 12H9'; @endphp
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
<body class="min-h-dvh lg:grid lg:grid-cols-[18rem_1fr]">
    <a href="#isi" class="sr-only focus:not-sr-only focus:fixed focus:top-2 focus:left-2 focus:z-50 btn-primary">Lompat ke isi</a>

    <header class="contours on-dark text-white m-2 lg:m-4 lg:mr-0 rounded-[2rem] lg:h-[calc(100dvh-2rem)] lg:sticky lg:top-4 flex flex-col overflow-hidden no-print">
        <div class="px-5 pt-4 lg:pt-6 pb-3 lg:pb-5 flex items-center gap-3 lg:block">
            <a href="{{ route('landing') }}" class="flex items-center gap-2.5 min-h-11 font-display font-bold text-2xl tracking-tight">
                <img src="/logo-geosiga.png" alt="" class="size-10 rounded-xl" width="40" height="40"><span class="max-lg:sr-only">GEOSIGA</span>
            </a>
            <div class="min-w-0 flex-1 lg:mt-5">
                <p class="font-bold leading-snug">{{ auth()->user()->region->name }}</p>
                <p class="text-sm text-white/75">Panel Pemda/BPBD · {{ auth()->user()->name }}</p>
            </div>
            <form method="POST" action="{{ route('logout') }}" class="lg:hidden">
                @csrf
                <button class="nav-link"><x-icon :d="$exit" /><span class="sr-only">Keluar</span></button>
            </form>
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
                    <x-icon :d="$icon" />
                    {{ $label }}
                </a>
            @endforeach
        </nav>
        <form method="POST" action="{{ route('logout') }}" class="px-3 py-5 mt-auto hidden lg:block border-t border-white/10">
            @csrf
            <button class="nav-link w-full"><x-icon :d="$exit" />Keluar</button>
        </form>
    </header>

    <main id="isi" tabindex="-1" class="px-4 py-6 lg:px-8 lg:py-4 max-w-7xl min-w-0 w-full">
        @if (session('status'))
            <p role="status" class="mb-6 sheet border-l-4 !border-l-accent px-4 py-3 font-bold">{{ session('status') }}</p>
        @endif
        {{ $slot }}
    </main>
</body>
</html>
