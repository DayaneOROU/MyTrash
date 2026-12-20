@props(['messages'])

{{-- Erreurs de validation : aplat rouge plein, texte blanc (aucune transparence). --}}
@if ($messages)
    <ul {{ $attributes->merge(['class' => 'mt-auth-error']) }} role="alert">
        @foreach ((array) $messages as $message)
            <li>{{ $message }}</li>
        @endforeach
    </ul>
@endif
