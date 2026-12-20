@props(['disabled' => false])

{{--
    Champ de saisie MyTrash.
    Les props et l'API du composant Breeze sont conservées (name, id, type, value,
    autocomplete, required, disabled…) : seules les classes changent.
--}}
<input @disabled($disabled) {{ $attributes->merge(['class' => 'mt-input']) }}>
