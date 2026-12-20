@props(['status'])

{{-- Message de statut de session : aplat opaque (vert de succès par défaut). --}}
@if ($status)
    <div {{ $attributes->merge(['class' => 'mt-auth-alert is-success']) }} role="status">
        {{ $status }}
    </div>
@endif
