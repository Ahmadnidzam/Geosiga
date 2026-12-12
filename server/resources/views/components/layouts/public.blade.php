@props(['title', 'description'])
@php $links = ['aplikasi' => 'Aplikasi', 'fitur' => 'Fitur', 'sumber' => 'Sumber']; @endphp
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>{{ $title }}</title>
    <meta name="description" content="{{ $description }}">
    <meta name="theme-color" content="#ffffff">
    <link rel="icon" href="/favicon.ico" sizes="any">
    <link rel="apple-touch-icon" href="/apple-touch-icon.png">
    @vite(['resources/css/app.css', 'resources/js/app.js'])
</head>
<body class="min-h-dvh flex flex-col overflow-x-clip">
    <a href="#isi" class="sr-only focus:not-sr-only focus:fixed focus:top-2 focus:left-2 focus:z-50 btn-primary">Lompat ke isi</a>

    <header class="border-b border-rule">
        <div class="wrap py-4 flex md:grid md:grid-cols-[1fr_auto_1fr] items-center justify-between gap-3">
            <a href="{{ route('landing') }}" class="flex items-center gap-2.5 min-h-11 font-bold text-lg">
                <img src="/logo-geosiga.png" alt="" class="size-9 rounded-lg" width="36" height="36">GEOSIGA
            </a>
            <nav aria-label="Menu utama" class="hidden md:flex gap-4 lg:gap-8">
                @foreach ($links as $id => $label)
                    <a href="{{ route('landing') }}#{{ $id }}" class="px-3 min-h-11 inline-flex items-center hover:text-accent transition-colors duration-150">{{ $label }}</a>
                @endforeach
            </nav>
            <div class="flex items-center justify-end gap-2 whitespace-nowrap">
                <a href="{{ route('login') }}" class="btn max-sm:px-2 hover:text-accent">Masuk</a>
                <a href="{{ route('download') }}" class="btn-outline max-sm:px-4">Unduh APK</a>
            </div>
        </div>
    </header>

    <main id="isi" tabindex="-1" class="flex-1 outline-none">{{ $slot }}</main>

    <footer class="wrap py-8 text-sm text-ink-soft flex flex-wrap items-center justify-between gap-x-10 gap-y-3">
        <p>GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG.</p>
        <p>Darurat? <a href="tel:112" class="font-semibold text-accent underline underline-offset-4">Hubungi 112</a></p>
    </footer>
</body>
</html>
