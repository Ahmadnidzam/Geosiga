@props(['at' => null])
{{-- Required on every hazard view (Ketentuan Teknis 8.1). --}}
<p {{ $attributes->merge(['class' => 'text-sm text-ink-soft']) }}>
    Sumber: MAGMA Indonesia, PVMBG; Data Terbuka BMKG.
    @if ($at) Diperbarui <time class="data" datetime="{{ $at->toIso8601String() }}">{{ $at->timezone('Asia/Jakarta')->format('d/m/Y H.i') }} WIB</time>. @endif
    GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG.
</p>
