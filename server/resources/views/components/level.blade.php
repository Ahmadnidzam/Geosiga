@props(['level', 'status'])
{{-- Status text is shown verbatim from MAGMA; color only reinforces it. --}}
<span {{ $attributes->merge(['class' => 'level level-'.max(1, min(4, (int) $level))]) }}>
    <span aria-hidden="true" class="inline-block size-2 rounded-full bg-current opacity-70"></span>{{ $status }}
</span>
