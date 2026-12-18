{{-- Layout du panneau d'administration MyTrash (Tabler + thème public/css/mytrash.css) --}}
@php
    // Utilisateur connecté, utilisé pour le menu et la barre du haut
    $authUser = auth()->user();

    // Initiales de l'avatar : première lettre des deux premiers mots du nom
    $nameWords = preg_split('/\s+/u', trim((string) $authUser->name)) ?: [];
    $initials = '';
    foreach (array_slice($nameWords, 0, 2) as $word) {
        $initials .= mb_strtoupper(mb_substr($word, 0, 1));
    }
    if ($initials === '') {
        $initials = '?';
    }

    // Libellé lisible du rôle et secteur affichés dans la barre du haut
    $roleSlug = $authUser->role?->name;
    $roleLabel = $authUser->role?->label ?? ($roleSlug ?? '');
    $sectorLabel = $authUser->sector?->name ?? 'Tous les secteurs';
@endphp
<!DOCTYPE html>
<html lang="fr" class="light">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">
    <title>@yield('title', 'MyTrash')</title>

    {{-- Feuilles de style Tabler (vendor non modifié) puis thème MyTrash --}}
    <link rel="stylesheet" href="{{ asset('vendor/tabler/css/tabler.min.css') }}">
    <link rel="stylesheet" href="{{ asset('vendor/tabler/css/tabler-vendors.min.css') }}">
    <link rel="stylesheet" href="{{ asset('vendor/tabler/css/tabler-icons.css') }}">
    <link rel="stylesheet" href="{{ asset('css/mytrash.css') }}">
</head>
<body class="layout-fluid">
    <div class="page">
        {{-- Sidebar : fond vert foncé (thème mytrash.css) --}}
        <aside class="navbar navbar-vertical navbar-expand-lg" data-bs-theme="dark">
            <div class="container-fluid flex-column flex-nowrap">
                {{-- Bouton de repli mobile --}}
                <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#sidebar-menu" aria-label="Afficher le menu">
                    <span class="navbar-toggler-icon"></span>
                </button>

                {{-- Logo + nom de l'application --}}
                <h1 class="navbar-brand navbar-brand-autodark mb-0">
                    <a href="{{ route('dashboard') }}" class="brand-link">
                        {{-- Icône Tabler « poubelle » --}}
                        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                            <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                            <path d="M4 7h16" />
                            <path d="M10 11v6" />
                            <path d="M14 11v6" />
                            <path d="M5 7l1 12a2 2 0 0 0 2 2h8a2 2 0 0 0 2 -2l1 -12" />
                            <path d="M9 7v-3a1 1 0 0 1 1 -1h4a1 1 0 0 1 1 1v3" />
                        </svg>
                        <span>MyTrash</span>
                    </a>
                </h1>

                {{-- Menu par rôle (inchangé) --}}
                <div class="collapse navbar-collapse" id="sidebar-menu">
                    <ul class="navbar-nav pt-lg-2">
                        <li class="nav-item">
                            <a class="nav-link {{ request()->routeIs('dashboard') ? 'active' : '' }}" href="{{ route('dashboard') }}" @if(request()->routeIs('dashboard')) aria-current="page" @endif>
                                <span class="nav-link-icon">
                                    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                        <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                                        <path d="M4 4h6v6h-6z" />
                                        <path d="M14 4h6v6h-6z" />
                                        <path d="M4 14h6v6h-6z" />
                                        <path d="M14 14h6v6h-6z" />
                                    </svg>
                                </span>
                                <span class="nav-link-title">Tableau de bord</span>
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link {{ request()->routeIs('admin.map.page') ? 'active' : '' }}" href="{{ route('admin.map.page') }}" @if(request()->routeIs('admin.map.page')) aria-current="page" @endif>
                                <span class="nav-link-icon">
                                    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                        <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                                        <path d="M3 7l6 -3l6 3l6 -3v13l-6 3l-6 -3l-6 3v-13" />
                                        <path d="M9 4v13" />
                                        <path d="M15 7v13" />
                                    </svg>
                                </span>
                                <span class="nav-link-title">Carte</span>
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link {{ request()->routeIs('admin.reports') ? 'active' : '' }}" href="{{ route('admin.reports') }}" @if(request()->routeIs('admin.reports')) aria-current="page" @endif>
                                <span class="nav-link-icon">
                                    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                        <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                                        <path d="M14 3v4a1 1 0 0 0 1 1h4" />
                                        <path d="M17 21h-10a2 2 0 0 1 -2 -2v-14a2 2 0 0 1 2 -2h7l5 5v11a2 2 0 0 1 -2 2z" />
                                        <path d="M9 13h6" />
                                        <path d="M9 17h6" />
                                    </svg>
                                </span>
                                <span class="nav-link-title">Signalements</span>
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link {{ request()->routeIs('admin.households') ? 'active' : '' }}" href="{{ route('admin.households') }}" @if(request()->routeIs('admin.households')) aria-current="page" @endif>
                                <span class="nav-link-icon">
                                    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                        <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                                        <path d="M5 12l-2 0l9 -9l9 9l-2 0" />
                                        <path d="M5 12v7a2 2 0 0 0 2 2h10a2 2 0 0 0 2 -2v-7" />
                                        <path d="M9 21v-6a2 2 0 0 1 2 -2h2a2 2 0 0 1 2 2v6" />
                                    </svg>
                                </span>
                                <span class="nav-link-title">Ménages</span>
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link {{ request()->routeIs('admin.users') ? 'active' : '' }}" href="{{ route('admin.users') }}" @if(request()->routeIs('admin.users')) aria-current="page" @endif>
                                <span class="nav-link-icon">
                                    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                        <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                                        <path d="M9 7m-4 0a4 4 0 1 0 8 0a4 4 0 1 0 -8 0" />
                                        <path d="M3 21v-2a4 4 0 0 1 4 -4h4a4 4 0 0 1 4 4v2" />
                                        <path d="M16 3.13a4 4 0 0 1 0 7.75" />
                                        <path d="M21 21v-2a4 4 0 0 0 -3 -3.85" />
                                    </svg>
                                </span>
                                {{-- Libellé adapté au rôle : « Éboueurs » pour un admin de secteur --}}
                                <span class="nav-link-title">{{ $roleSlug === 'sector_admin' ? 'Éboueurs' : 'Comptes' }}</span>
                            </a>
                        </li>
                        @if($roleSlug === 'super_admin')
                            <li class="nav-item">
                                <a class="nav-link {{ request()->routeIs('admin.sectors') ? 'active' : '' }}" href="{{ route('admin.sectors') }}" @if(request()->routeIs('admin.sectors')) aria-current="page" @endif>
                                    <span class="nav-link-icon">
                                        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                            <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                                            <path d="M4 12l6 -6l4 4l6 -6" />
                                            <path d="M4 18l6 -6l4 4l6 -6" />
                                        </svg>
                                    </span>
                                    <span class="nav-link-title">Secteurs</span>
                                </a>
                            </li>
                            <li class="nav-item">
                                <a class="nav-link {{ request()->routeIs('admin.sector-change-requests') ? 'active' : '' }}" href="{{ route('admin.sector-change-requests') }}" @if(request()->routeIs('admin.sector-change-requests')) aria-current="page" @endif>
                                    <span class="nav-link-icon">
                                        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                            <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                                            <path d="M12 12m-9 0a9 9 0 1 0 18 0a9 9 0 1 0 -18 0" />
                                            <path d="M12 10m-3 0a3 3 0 1 0 6 0a3 3 0 1 0 -6 0" />
                                            <path d="M6 12h12" />
                                        </svg>
                                    </span>
                                    <span class="nav-link-title">Demandes de secteur</span>
                                </a>
                            </li>
                            <li class="nav-item">
                                <a class="nav-link {{ request()->routeIs('admin.audit-logs') ? 'active' : '' }}" href="{{ route('admin.audit-logs') }}" @if(request()->routeIs('admin.audit-logs')) aria-current="page" @endif>
                                    <span class="nav-link-icon">
                                        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                            <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                                            <path d="M12 3l8 4.5l0 9l-8 4.5l-8 -4.5l0 -9l8 -4.5" />
                                            <path d="M12 12l8 -4.5" />
                                            <path d="M12 12l0 8.5" />
                                            <path d="M12 12l-8 -4.5" />
                                            <path d="M12 16.5a4.5 4.5 0 1 0 0 -9a4.5 4.5 0 0 0 0 9" />
                                        </svg>
                                    </span>
                                    <span class="nav-link-title">Journal d'audit</span>
                                </a>
                            </li>
                        @endif
                    </ul>
                </div>
            </div>
        </aside>

        {{-- Contenu principal --}}
        <div class="page-wrapper">
            {{-- Barre du haut : titre de la page, cloche, avatar, profil, déconnexion --}}
            <header class="mt-topbar">
                <h1 class="page-title">@yield('title', 'Tableau de bord')</h1>

                <div class="mt-topbar-right">
                    {{-- Cloche : le badge est rempli par api.js depuis GET /api/admin/stats --}}
                    <a href="{{ route('admin.reports') }}" id="notif-bell" class="notif-btn" title="Signalements en attente" aria-label="Voir les signalements en attente">
                        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                            <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                            <path d="M10 5a2 2 0 1 1 4 0a7 7 0 0 1 4 6v3a4 4 0 0 0 2 3h-16a4 4 0 0 0 2 -3v-3a7 7 0 0 1 4 -6" />
                            <path d="M9 17v1a3 3 0 0 0 6 0v-1" />
                        </svg>
                        {{-- Badge numérique, masqué (d-none) quand pending_reports vaut 0 --}}
                        <span id="notif-badge" class="notif-badge d-none" aria-live="polite">0</span>
                    </a>

                    {{-- Avatar à initiales + nom, rôle et secteur --}}
                    <div class="mt-user">
                        <span class="avatar-initials" aria-hidden="true">{{ $initials }}</span>
                        <div class="mt-user-text d-none d-md-block">
                            <div class="mt-user-name">{{ $authUser->name }}</div>
                            <div class="mt-user-meta">{{ $roleLabel }} · {{ $sectorLabel }}</div>
                        </div>
                    </div>

                    <a href="{{ route('profile.edit') }}" class="btn btn-sm btn-outline-secondary">Mon profil</a>

                    {{-- Déconnexion : formulaire POST avec jeton CSRF --}}
                    <form action="{{ route('logout') }}" method="POST" class="m-0">
                        @csrf
                        <button type="submit" class="btn btn-sm btn-outline-danger">Déconnexion</button>
                    </form>
                </div>
            </header>

            {{-- Zone de contenu des pages --}}
            <div class="page-body">
                <div class="container-xl">
                    @yield('content')
                </div>
            </div>

            {{-- Pied de page --}}
            <footer class="footer footer-transparent d-print-none">
                <div class="container-xl">
                    <div class="row text-center align-items-center flex-row-reverse">
                        <div class="col-12 col-lg-auto mt-3 mt-lg-0">
                            <ul class="list-inline list-inline-dots mb-0">
                                <li class="list-inline-item">MyTrash &copy; 2026</li>
                            </ul>
                        </div>
                    </div>
                </div>
            </footer>
        </div>
    </div>

    {{-- Scripts : Tabler puis le client API partagé --}}
    <script src="{{ asset('vendor/tabler/js/tabler.min.js') }}"></script>
    <script src="{{ asset('js/api.js') }}"></script>
    <script>
        // Cloche de notifications : un seul appel non bloquant au chargement.
        // La promesse est partagée dans api.js : le dashboard réutilise le même appel.
        document.addEventListener('DOMContentLoaded', function () {
            if (document.getElementById('notif-badge')) {
                fetchAdminStats().catch(function () {
                    // Erreur déjà signalée par apiFetch (toast) : rien à faire ici.
                });
            }
        });
    </script>
</body>
</html>
