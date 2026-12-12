{{-- Official status, verbatim from MAGMA, with source, update time and notice (Technical Provisions 8.1-8.4). --}}
<section aria-labelledby="status-h" class="relative bg-white">
    <h3 id="status-h" class="text-lg font-semibold">Status gunung api</h3>
    @if ($volcanoes->isEmpty())
        <p class="mt-3 text-2xl font-medium">Data terkini tidak tersedia.</p>
        <a href="https://magma.esdm.go.id" target="_blank" rel="noopener" class="inline-flex items-center min-h-11 text-accent font-semibold underline underline-offset-4">Cek MAGMA Indonesia</a>
    @else
        <ul class="mt-4 grid sm:grid-cols-3 max-sm:divide-y sm:divide-x divide-rule">
            @foreach ($volcanoes->take(3) as $v)
                <li class="max-sm:py-3 max-sm:flex items-center justify-between gap-4 sm:px-5 sm:first:pl-0">
                    <p class="text-3xl lg:text-4xl font-medium tracking-tight">{{ $v->name }}</p>
                    <x-level :level="$v->level" :status="$v->status" class="sm:mt-3" />
                </li>
            @endforeach
        </ul>
    @endif
    <p class="mt-4 text-xs text-ink-soft max-w-lg">
        Sumber: MAGMA Indonesia, PVMBG.
        @if ($fetchedAt) Diperbarui <time datetime="{{ $fetchedAt->toIso8601String() }}">{{ $fetchedAt->timezone('Asia/Jakarta')->format('d/m/Y H.i') }} WIB</time>. @endif
        Bukan kanal peringatan resmi PVMBG.
    </p>
</section>
