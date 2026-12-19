{{--
    Layout du panneau d'administration MyTrash.
    S'appuie sur Tabler (public/vendor/tabler/, jamais modifié) et sur le thème
    public/css/mytrash.css. Aucune logique métier ici : le menu dépend du rôle,
    les compteurs viennent de /api/admin/stats via public/js/api.js.
--}}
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

    // Rôle et secteur affichés dans la barre du haut
    $roleSlug = $authUser->role?->name;
    $roleLabel = $authUser->role?->label ?? ($roleSlug ?? '');
    $sectorName = $authUser->sector?->name;

    // Sous-titre de la barre du haut : secteur de l'utilisateur s'il en a un
    $pageSubtitle = 'Gestion des collectes'.($sectorName ? ' · '.$sectorName : '');

    // Titre de la page (les vues fournissent @section('title')).
    // Attention : Blade échappe DÉJÀ la valeur passée à @section('title', $value)
    // (Factory::startSection applique e()). On décode donc une fois ici, puis
    // l'affichage ré-échappe : sans cela « Journal d'audit » s'affichait
    // « Journal d&#039;audit » (double échappement).
    $pageTitle = trim(strip_tags($__env->yieldContent('title')));
    $pageTitle = html_entity_decode($pageTitle, ENT_QUOTES, 'UTF-8') ?: 'Tableau de bord';
@endphp
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">
    <title>{{ $pageTitle }} — MyTrash</title>

    {{-- Polices locales (public/vendor/fonts/) : aucun CDN à l'exécution --}}
    <link rel="preload" href="{{ asset('vendor/fonts/inter-var-latin.woff2') }}" as="font" type="font/woff2" crossorigin>
    <link rel="preload" href="{{ asset('vendor/fonts/fraunces-var-latin.woff2') }}" as="font" type="font/woff2" crossorigin>

    {{-- Styles Tabler, icônes, puis thème MyTrash --}}
    <link rel="stylesheet" href="{{ asset('vendor/tabler/css/tabler.min.css') }}">
    <link rel="stylesheet" href="{{ asset('vendor/tabler/css/tabler-vendors.min.css') }}">
    <link rel="stylesheet" href="{{ asset('vendor/tabler/css/tabler-icons.css') }}">
    <link rel="stylesheet" href="{{ asset('css/mytrash.css') }}">

    <script>
        // Applique l'état replié de la sidebar AVANT le premier rendu pour éviter
        // un saut visuel. Choix mémorisé, valeur par défaut : menu ouvert.
        (function () {
            try {
                if (localStorage.getItem('mytrash.sidebar') === 'collapsed') {
                    document.documentElement.classList.add('mt-collapsed');
                }
            } catch (e) {
                // localStorage indisponible (navigation privée stricte) : menu ouvert
            }
        })();
    </script>
</head>
{{-- La classe de page est fournie par la vue (ex. mt-page-map pour la carte plein cadre) --}}
<body class="@yield('body-class')">
    <div class="mt-shell">
        {{-- Sidebar fixe : visible à partir de 992 px --}}
        <aside class="mt-sidebar" id="mt-sidebar" aria-label="Navigation principale">
            @include('layouts.partials.sidebar')
        </aside>

        {{-- Même menu en offcanvas Bootstrap natif pour les écrans étroits --}}
        <div class="offcanvas offcanvas-start mt-offcanvas" tabindex="-1" id="mt-offcanvas" aria-labelledby="mt-offcanvas-title">
            <div class="visually-hidden" id="mt-offcanvas-title">Navigation principale</div>
            @include('layouts.partials.sidebar')
        </div>

        <div class="mt-main">
            {{-- Barre du haut : bouton de menu, titre, cloche, actualiser, avatar --}}
            <header class="mt-topbar">
                <div class="mt-topbar-left">
                    {{-- Repli / déploiement de la sidebar (écrans larges) --}}
                    <button type="button"
                            id="mt-sidebar-toggle"
                            class="mt-icon-btn d-none d-lg-inline-flex"
                            aria-controls="mt-sidebar"
                            aria-expanded="true"
                            aria-label="Replier le menu">
                        <i class="ti ti-layout-sidebar-left-collapse" aria-hidden="true"></i>
                    </button>

                    {{-- Ouverture du menu en offcanvas (écrans étroits) --}}
                    <button type="button"
                            class="mt-icon-btn d-lg-none"
                            data-bs-toggle="offcanvas"
                            data-bs-target="#mt-offcanvas"
                            aria-controls="mt-offcanvas"
                            aria-expanded="false"
                            aria-label="Ouvrir le menu">
                        <i class="ti ti-menu-2" aria-hidden="true"></i>
                    </button>

                    <div class="mt-page-heading">
                        <h1 class="mt-page-title">{{ $pageTitle }}</h1>
                        <p class="mt-page-sub">{{ $pageSubtitle }}</p>
                    </div>
                </div>

                <div class="mt-topbar-right">
                    {{-- Cloche : badge rempli par api.js depuis GET /api/admin/stats --}}
                    <a href="{{ route('admin.reports') }}"
                       class="mt-bell"
                       title="Signalements en attente"
                       aria-label="Voir les signalements en attente">
                        <i class="ti ti-bell" aria-hidden="true"></i>
                        <span id="notif-badge" class="mt-bell-badge d-none" aria-live="polite">0</span>
                    </a>

                    {{-- Actualiser : recharge les données de la page (aucun polling) --}}
                    <button type="button" id="mt-refresh" class="mt-btn-primary" title="Actualiser les données">
                        <i class="ti ti-refresh" aria-hidden="true"></i>
                        <span class="d-none d-sm-inline">Actualiser</span>
                    </button>

                    {{-- Utilisateur : avatar à initiales, nom et rôle --}}
                    <div class="mt-user">
                        <span class="mt-avatar" aria-hidden="true">{{ $initials }}</span>
                        <div class="mt-user-text">
                            <div class="mt-user-name">{{ $authUser->name }}</div>
                            <div class="mt-user-meta">{{ $roleLabel }}</div>
                        </div>
                    </div>
                </div>
            </header>

            {{-- Contenu des pages --}}
            <main class="mt-content">
                @yield('content')
            </main>

            <footer class="mt-footer">
                MyTrash — Gestion des collectes urbaines
            </footer>
        </div>
    </div>

    {{-- Scripts : Tabler (composants Bootstrap), client API partagé, puis le layout --}}
    <script src="{{ asset('vendor/tabler/js/tabler.min.js') }}"></script>
    <script src="{{ asset('js/api.js') }}"></script>
    <script>
        document.addEventListener('DOMContentLoaded', function () {
            var root = document.documentElement;
            var toggle = document.getElementById('mt-sidebar-toggle');

            /**
             * Applique l'état de la sidebar et met à jour le bouton (libellé + aria).
             * @param {boolean} collapsed - true pour replier la sidebar en rail d'icônes
             */
            function setCollapsed(collapsed) {
                root.classList.toggle('mt-collapsed', collapsed);
                if (!toggle) return;
                toggle.setAttribute('aria-expanded', collapsed ? 'false' : 'true');
                toggle.setAttribute('aria-label', collapsed ? 'Déplier le menu' : 'Replier le menu');
                toggle.title = collapsed ? 'Déplier le menu' : 'Replier le menu';
                var icon = toggle.querySelector('.ti');
                if (icon) {
                    icon.className = collapsed
                        ? 'ti ti-layout-sidebar-left-expand'
                        : 'ti ti-layout-sidebar-left-collapse';
                }
            }

            // État initial : celui appliqué dans le <head>, ou déduit de la classe présente
            setCollapsed(root.classList.contains('mt-collapsed'));

            // Bouton de repli : bascule et mémorise le choix
            if (toggle) {
                toggle.addEventListener('click', function () {
                    var collapsed = !root.classList.contains('mt-collapsed');
                    setCollapsed(collapsed);
                    try {
                        localStorage.setItem('mytrash.sidebar', collapsed ? 'collapsed' : 'expanded');
                    } catch (e) {
                        // Écriture refusée : le choix ne sera simplement pas mémorisé
                    }
                });
            }

            // Offcanvas mobile : fermeture au clic sur un lien (le clic extérieur est
            // déjà géré par le fond de l'offcanvas Bootstrap).
            var offcanvasEl = document.getElementById('mt-offcanvas');
            if (offcanvasEl) {
                offcanvasEl.querySelectorAll('a[href]').forEach(function (link) {
                    link.addEventListener('click', function () {
                        var instance = tabler.Offcanvas.getInstance(offcanvasEl);
                        if (instance) instance.hide();
                    });
                });
            }

            // Bouton « Actualiser » de la barre du haut : les pages qui gèrent un
            // rafraîchissement sans rechargement écoutent l'événement et annulent le
            // rechargement par défaut (preventDefault).
            var refreshBtn = document.getElementById('mt-refresh');
            if (refreshBtn) {
                refreshBtn.addEventListener('click', function () {
                    var event = new CustomEvent('mytrash:refresh', { cancelable: true });
                    var handled = !document.dispatchEvent(event);
                    if (!handled) {
                        window.location.reload();
                    }
                });
            }

            // Cloche : un seul appel non bloquant, partagé avec le dashboard via api.js
            if (document.getElementById('notif-badge') && typeof fetchAdminStats === 'function') {
                fetchAdminStats().catch(function () {
                    // Erreur déjà signalée par apiFetch (toast) : rien à faire ici.
                });
            }
        });
    </script>
    @yield('scripts')
</body>
</html>
