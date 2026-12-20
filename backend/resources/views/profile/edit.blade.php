@extends('layouts.admin')

@section('title', 'Mon profil')

@section('content')
@php
    // Compte connecté et libellés affichés en lecture seule
    $user = auth()->user();
    $roleLabel = $user->role?->label ?? '—';
    $sectorName = $user->sector?->name;

    // Le middleware « password.changed » redirige ici avec un statut quand un
    // changement de mot de passe est obligatoire : on l'affiche en orange plein.
    $requiresPasswordChange = (bool) $user->must_change_password
        || request('status') === 'password_change_required';
    $flashStatus = session('status');
@endphp

    <div class="mt-profile">

        {{-- Bandeau orange : changement de mot de passe obligatoire --}}
        @if($requiresPasswordChange)
            <div class="mt-profile-banner" role="alert">
                <i class="ti ti-alert-triangle" aria-hidden="true"></i>
                <span>Vous devez changer votre mot de passe avant d'accéder au reste du panneau.</span>
            </div>
        @elseif($flashStatus)
            {{-- Message de succès (ex. « Mot de passe mis à jour. ») --}}
            <div class="mt-profile-banner is-success" role="status">
                <i class="ti ti-check" aria-hidden="true"></i>
                <span>{{ $flashStatus }}</span>
            </div>
        @endif

        <div class="row g-4">
            {{-- Bloc 1 : informations du compte, en lecture seule --}}
            <div class="col-12 col-xl-5">
                <section class="mt-panel h-100">
                    <div class="mt-panel-head">
                        <h2 class="mt-panel-title">Informations</h2>
                    </div>
                    <div class="mt-panel-body">
                        <div class="mt-profile-field">
                            <span class="mt-label">Nom</span>
                            <p class="mt-profile-value">{{ $user->name }}</p>
                        </div>

                        <div class="mt-profile-field">
                            <span class="mt-label">Adresse e-mail</span>
                            <p class="mt-profile-value">{{ $user->email }}</p>
                        </div>

                        <div class="mt-profile-field">
                            <span class="mt-label">Rôle</span>
                            <p class="mt-profile-value">
                                <span class="mt-badge is-collected">{{ $roleLabel }}</span>
                            </p>
                        </div>

                        <div class="mt-profile-field">
                            <span class="mt-label">Secteur</span>
                            <p class="mt-profile-value">
                                @if($sectorName)
                                    <span class="mt-badge is-pending">{{ $sectorName }}</span>
                                @else
                                    <span class="mt-profile-muted">Tous les secteurs</span>
                                @endif
                            </p>
                        </div>

                        {{-- Aucune route de mise à jour du profil n'existe (profile.update absent) :
                             ces informations sont donc affichées en lecture seule. --}}
                        <p class="mt-hint mb-0">
                            Le nom et l'adresse e-mail d'un compte sont gérés par un administrateur.
                        </p>
                    </div>
                </section>
            </div>

            {{-- Bloc 2 : changement du mot de passe --}}
            <div class="col-12 col-xl-7">
                <section class="mt-panel h-100">
                    <div class="mt-panel-head">
                        <h2 class="mt-panel-title">Mot de passe</h2>
                    </div>
                    <div class="mt-panel-body">
                        @include('profile.partials.update-password-form')
                    </div>
                </section>
            </div>
        </div>
    </div>
@endsection
