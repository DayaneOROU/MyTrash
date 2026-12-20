{{-- Bouton d'action principal : aplat vert profond, texte blanc. --}}
<button {{ $attributes->merge(['type' => 'submit', 'class' => 'mt-btn-submit']) }}>
    {{ $slot }}
</button>
