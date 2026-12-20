{{--
    Menu de navigation MyTrash.
    Partiel inclus deux fois par layouts/admin.blade.php : une première fois dans la
    sidebar fixe (>= 992 px), une seconde dans l'offcanvas mobile (< 992 px).
    Aucun identifiant n'est défini ici pour éviter tout doublon dans le DOM.

    Le menu par rôle est inchangé :
    - super_admin : Tableau de bord, Carte, Signalements, Ménages, Comptes + groupe Administration ;
    - sector_admin : Tableau de bord, Carte, Signalements, Ménages, Éboueurs (sans groupe Administration).
--}}
@php
    // Deux groupes de menu, construits une seule fois pour rester déclaratifs
    $mainItems = [
        ['route' => 'dashboard', 'icon' => 'ti-layout-dashboard', 'label' => 'Tableau de bord'],
        ['route' => 'admin.map.page', 'icon' => 'ti-map', 'label' => 'Carte'],
        ['route' => 'admin.reports', 'icon' => 'ti-alert-triangle', 'label' => 'Signalements'],
        ['route' => 'admin.households', 'icon' => 'ti-home-2', 'label' => 'Ménages'],
        ['route' => 'admin.users', 'icon' => 'ti-users', 'label' => $roleSlug === 'sector_admin' ? 'Éboueurs' : 'Comptes'],
    ];

    // Groupe Administration : super_admin uniquement
    $adminItems = $roleSlug === 'super_admin' ? [
        ['route' => 'admin.sectors', 'icon' => 'ti-map-pin', 'label' => 'Secteurs'],
        ['route' => 'admin.sector-change-requests', 'icon' => 'ti-arrows-exchange', 'label' => 'Demandes de secteur'],
        ['route' => 'admin.audit-logs', 'icon' => 'ti-shield-check', 'label' => "Journal d'audit"],
    ] : [];
@endphp

{{-- Marque : icône corbeille pleine + nom en serif --}}
<a href="{{ route('dashboard') }}" class="mt-brand">
{{-- asset() part de public/ : le fichier est donc public/images/logo.png --}}
    <img src="{{ asset('images/logo.png') }}" alt="" width="25">
    <span class="mt-brand-text">
        <span class="mt-brand-name">MyTrash</span>
    </span>
</a>

<nav class="mt-nav" aria-label="Navigation principale">
    <p class="mt-nav-group">Menu principal</p>
    @foreach($mainItems as $item)
        <a href="{{ route($item['route']) }}"
           class="mt-nav-link {{ request()->routeIs($item['route']) ? 'is-active' : '' }}"
           title="{{ $item['label'] }}"
           @if(request()->routeIs($item['route'])) aria-current="page" @endif>
            <span class="mt-nav-icon"><i class="ti {{ $item['icon'] }}" aria-hidden="true"></i></span>
            <span class="mt-nav-text">{{ $item['label'] }}</span>
        </a>
    @endforeach

    @if(count($adminItems) > 0)
        <p class="mt-nav-group">Administration</p>
        @foreach($adminItems as $item)
            <a href="{{ route($item['route']) }}"
               class="mt-nav-link {{ request()->routeIs($item['route']) ? 'is-active' : '' }}"
               title="{{ $item['label'] }}"
               @if(request()->routeIs($item['route'])) aria-current="page" @endif>
                <span class="mt-nav-icon"><i class="ti {{ $item['icon'] }}" aria-hidden="true"></i></span>
                <span class="mt-nav-text">{{ $item['label'] }}</span>
            </a>
        @endforeach
    @endif
</nav>

{{-- Pied : profil et déconnexion (formulaire POST avec jeton CSRF) --}}
<div class="mt-sidebar-foot">
    {{-- « Mon profil » prend l'état actif sur la page de profil (seule classe ajoutée) --}}
    <a href="{{ route('profile.edit') }}"
       class="mt-nav-link {{ request()->routeIs('profile.edit') ? 'is-active' : '' }}"
       @if(request()->routeIs('profile.edit')) aria-current="page" @endif
       title="Mon profil">
        <span class="mt-nav-icon"><i class="ti ti-user" aria-hidden="true"></i></span>
        <span class="mt-nav-text">Mon profil</span>
    </a>
    <form action="{{ route('logout') }}" method="POST" class="mt-sidebar-form">
        @csrf
        <button type="submit" class="mt-logout-btn" title="Déconnexion">
            <span class="mt-nav-icon"><i class="ti ti-logout" aria-hidden="true"></i></span>
            <span class="mt-nav-text">Déconnexion</span>
        </button>
    </form>
</div>
