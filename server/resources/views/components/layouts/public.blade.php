@props(['title', 'description'])
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>{{ $title }}</title>
    <meta name="description" content="{{ $description }}">
    <meta name="theme-color" content="#f1f5f4">
    <link rel="icon" href="/favicon.ico" sizes="any">
    <link rel="apple-touch-icon" href="/apple-touch-icon.png">
    @vite(['resources/css/app.css', 'resources/js/app.js'])
</head>
<body class="min-h-dvh flex flex-col">
    <a href="#isi" class="sr-only focus:not-sr-only focus:fixed focus:top-2 focus:left-2 focus:z-50 btn-primary">Lompat ke isi</a>

    <header class="px-4 sm:px-6 py-3 flex items-center justify-between gap-3">
        <a href="{{ route('landing') }}" class="flex items-center gap-2.5 min-h-11 font-display font-bold text-xl tracking-tight text-basalt">
            <img src="/logo-geosiga.png" alt="" class="size-10 rounded-xl" width="40" height="40">GEOSIGA
        </a>
        <nav aria-label="Menu utama" class="hidden md:flex gap-1 font-bold">
            @foreach (['fitur' => 'Fitur', 'aplikasi' => 'Aplikasi', 'sumber' => 'Sumber'] as $id => $label)
                <a href="{{ route('landing') }}#{{ $id }}" class="px-4 min-h-11 inline-flex items-center rounded-full hover:bg-white transition-colors duration-150">{{ $label }}</a>
            @endforeach
        </nav>
        <div class="flex gap-2">
            <a href="{{ route('login') }}" class="btn-quiet">Masuk</a>
            <a href="{{ route('download') }}" class="btn-primary max-sm:hidden">Unduh APK</a>
        </div>
    </header>

    <main id="isi" tabindex="-1" class="flex-1">{{ $slot }}</main>

    <footer class="px-4 sm:px-6 py-8 text-sm text-ink-soft flex flex-wrap justify-between gap-x-10 gap-y-3">
        <p>GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG.</p>
        <p>Darurat? <a href="tel:112" class="font-bold text-accent underline underline-offset-4">Hubungi 112</a></p>
    </footer>
</body>
</html>
