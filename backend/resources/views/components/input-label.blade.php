@props(['value'])

{{-- Libellé de champ : petites majuscules espacées, encre foncée (style MyTrash). --}}
<label {{ $attributes->merge(['class' => 'mt-label']) }}>
    {{ $value ?? $slot }}
</label>
