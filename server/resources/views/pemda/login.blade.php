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
<body class="min-h-dvh grid lg:grid-cols-[1.1fr_1fr]">
    <section class="contours text-paper px-8 py-10 lg:px-14 lg:py-16 flex flex-col justify-between gap-10">
        <div>
            <img src="/logo-geosiga.png" alt="" class="size-16 rounded-xl mb-6" width="64" height="64">
            <p class="eyebrow !text-paper/60">Panel Pemda/BPBD</p>
            <h1 class="!text-paper text-5xl lg:text-7xl mt-3 leading-[0.95]">GEOSIGA</h1>
            <p class="mt-6 max-w-md text-lg text-paper/85">Siapkan titik kumpul, panduan, dan materi edukasi, serta jangkau warga yang menyetujui saat wilayah Anda terdampak bencana geologi.</p>
        </div>
        <p class="text-sm text-paper/70 max-w-md">Status gunung api dan peringatan mengikuti MAGMA Indonesia (PVMBG) dan BMKG apa adanya. GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG.</p>
    </section>

    <main class="flex items-center justify-center px-6 py-12">
        <form method="POST" action="{{ url('/masuk') }}" class="w-full max-w-sm reveal" novalidate>
            @csrf
            <h2 class="text-3xl">Masuk</h2>
            <p class="text-ink-soft mt-1">Akun dibuat oleh admin GEOSIGA untuk tiap pemda. Tidak ada pendaftaran mandiri.</p>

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
