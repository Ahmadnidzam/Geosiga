{{-- Official status, verbatim from MAGMA, with source, update time and notice (Technical Provisions 8.1-8.4). --}}
<h2 class="text-xl">Status gunung api</h2>
@if ($volcanoes->isEmpty())
    <p class="mt-2 font-bold text-ink">Data terkini tidak tersedia.</p>
    <a href="https://magma.esdm.go.id" target="_blank" rel="noopener" class="inline-flex items-center min-h-11 text-accent font-bold underline underline-offset-4">Cek MAGMA Indonesia</a>
@else
    <ul class="mt-3 space-y-2">
        @foreach ($volcanoes->take(3) as $v)
            <li class="flex items-center justify-between gap-3"><span class="font-bold text-ink">{{ $v->name }}</span><x-level :level="$v->level" :status="$v->status" /></li>
        @endforeach
    </ul>
@endif
<p class="mt-3 pt-3 border-t border-rule text-xs text-ink-soft">
    Sumber: MAGMA Indonesia, PVMBG.
    @if ($fetchedAt) Diperbarui <time datetime="{{ $fetchedAt->toIso8601String() }}">{{ $fetchedAt->timezone('Asia/Jakarta')->format('d/m/Y H.i') }} WIB</time>. @endif
    Bukan kanal peringatan resmi PVMBG.
</p>
