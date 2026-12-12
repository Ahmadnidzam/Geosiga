<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Masuk · GEOSIGA Pemda</title>
    <link rel="icon" href="/favicon.ico" sizes="any">
    <link rel="apple-touch-icon" href="/apple-touch-icon.png">
    @vite(['resources/css/app.css', 'resources/js/app.js'])
</head>
<body class="min-h-dvh grid max-lg:grid-rows-[auto_1fr] lg:grid-cols-[1.2fr_1fr]">
    <section class="on-dark relative isolate overflow-hidden m-2 lg:m-4 rounded-[2rem] lg:rounded-[2.5rem] text-white p-7 lg:p-12 min-h-64 flex flex-col justify-between gap-10 bg-forest">
        <img src="/img/merapi.webp" alt="" width="1493" height="640" class="absolute inset-0 -z-20 size-full object-cover">
        <div class="absolute inset-0 -z-10 bg-gradient-to-t from-basalt/90 via-basalt/30 to-basalt/40"></div>
        <a href="{{ route('landing') }}" class="self-start flex items-center gap-3 min-h-11 font-display font-bold text-xl">
            <img src="/logo-geosiga.png" alt="" class="size-11 rounded-xl" width="44" height="44">GEOSIGA
        </a>
        <div>
            <h1 class="!text-white text-4xl lg:text-6xl">Panel Pemda/BPBD</h1>
            <p class="mt-4 text-sm max-w-md">Status mengikuti MAGMA Indonesia (PVMBG) dan BMKG apa adanya. GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG.</p>
        </div>
    </section>

    <main class="flex items-center justify-center px-6 py-12">
        <form method="POST" action="{{ url('/masuk') }}" class="w-full max-w-sm reveal" novalidate>
            @csrf
            <h2 class="text-4xl">Masuk</h2>
            <p class="text-ink-soft mt-2">Akun dibuat admin GEOSIGA. Tidak ada pendaftaran mandiri.</p>

            <div class="mt-8">
                <label for="email" class="label">Email dinas</label>
                <input id="email" name="email" type="email" autocomplete="username" required autofocus value="{{ old('email') }}"
                       class="field" @error('email') aria-invalid="true" aria-describedby="email-error" @enderror>
                @error('email') <p id="email-error" role="alert" class="error">{{ $message }}</p> @enderror
            </div>
            <div class="mt-5">
                <label for="password" class="label">Kata sandi</label>
                <input id="password" name="password" type="password" autocomplete="current-password" required class="field">
            </div>
            <label class="mt-5 flex items-center gap-3 min-h-11 cursor-pointer">
                <input type="checkbox" name="remember" value="1" class="size-5 accent-accent"> Ingat saya di perangkat ini
            </label>
            <button class="btn-primary w-full mt-6">Masuk</button>
        </form>
    </main>
</body>
</html>
