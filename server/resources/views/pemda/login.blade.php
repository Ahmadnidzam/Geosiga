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
    <section class="relative isolate overflow-hidden m-3 lg:m-5 rounded-2xl lg:rounded-3xl p-6 lg:p-10 min-h-72 flex flex-col justify-between gap-10">
        <img src="/img/merapi.webp" alt="" width="1493" height="640" class="absolute inset-0 -z-20 size-full object-cover">
        <div class="absolute inset-x-0 top-0 -z-10 h-1/2 bg-gradient-to-b from-white/80 to-transparent"></div>
        <div class="absolute inset-x-0 bottom-0 -z-10 h-1/2 bg-gradient-to-t from-ink/90 to-transparent"></div>
        <div>
            <a href="{{ route('landing') }}" class="inline-flex items-center gap-2.5 min-h-11 font-bold text-lg">
                <img src="/logo-geosiga.png" alt="" class="size-9 rounded-lg" width="36" height="36">GEOSIGA
            </a>
            <h1 class="display text-[clamp(2.5rem,5.6vw,5.5rem)] mt-3">Panel<br>Pemda/BPBD</h1>
        </div>
        <p class="text-sm text-white max-w-md">Status mengikuti MAGMA Indonesia (PVMBG) dan BMKG apa adanya. GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG.</p>
    </section>

    <main class="flex items-center justify-center px-6 py-12">
        <form method="POST" action="{{ url('/masuk') }}" class="w-full max-w-sm reveal" novalidate>
            @csrf
            <h2 class="display text-5xl">Masuk</h2>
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
