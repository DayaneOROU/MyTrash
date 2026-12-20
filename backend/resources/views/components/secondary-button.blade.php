{{-- Bouton secondaire : blanc bordé, compatible avec le thème MyTrash. --}}
<button {{ $attributes->merge(['type' => 'button', 'class' => 'mt-btn-submit is-secondary']) }}>
    {{ $slot }}
</button>
