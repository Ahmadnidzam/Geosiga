@props(['d'])
<svg aria-hidden="true" {{ $attributes->merge(['class' => 'shrink-0 '.($attributes->has('class') ? '' : 'size-5')]) }} viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="{{ $d }}"/></svg>
