@extends("layouts.admin")

@section("title", "Tableau de bord")

@php
    // Prénom seul pour la salutation de la bannière (aucune donnée métier calculée ici)
    $firstName = explode(' ', trim((string) auth()->user()->name))[0] ?: 'à vous';
    // Libellé de secteur affiché dans la pastille de la bannière
    $bannerSector = auth()->user()->sector?->name ?? 'Tous les secteurs';
@endphp

@section("content")

    {{-- Feuille de style Leaflet (mini-carte du panneau « Carte du secteur ») --}}
    <link rel="stylesheet" href="{{ asset('vendor/leaflet/leaflet.css') }}">

    {{-- Message d'erreur global si une requête échoue --}}
    <div id="dashboard-error" class="mt-alert d-none mb-4" role="alert">
        <i class="ti ti-alert-triangle" aria-hidden="true"></i>
        <span>Impossible de charger les données du tableau de bord. Réessayez avec le bouton « Actualiser ».</span>
    </div>

    {{-- Bannière d'accueil : aplat vert profond, texte blanc --}}
    <section class="mt-banner mb-4">
        <div>
            <span class="mt-banner-pill">
                <i class="ti ti-map-pin" aria-hidden="true"></i>
                Secteur : {{ $bannerSector }}
            </span>
            <h2 class="mt-banner-title">Bonjour {{ $firstName }}</h2>
            <p class="mt-banner-text" id="banner-pending">Chargement des signalements en attente…</p>
        </div>
        <span class="mt-banner-icon" aria-hidden="true">
            <img src="{{ asset('images/logo_nom_white.png') }}" alt="" width="50">
        </span>
    </section>

    {{-- 4 cartes de statistiques alimentées par GET /api/admin/stats --}}
    <section class="mt-stats mb-4">
        {{-- Ménages --}}
        <article class="mt-stat">
            <div class="mt-stat-top">
                <div class="mt-stat-label">Ménages</div>
                <span class="mt-stat-icon" aria-hidden="true"><i class="ti ti-home-2"></i></span>
            </div>
            <div class="mt-stat-value" id="stat-households">
                <span class="skeleton-loading" style="display:block;height:30px;width:64px;"></span>
            </div>
        </article>

        {{-- Éboueurs --}}
        <article class="mt-stat">
            <div class="mt-stat-top">
                <div class="mt-stat-label">Éboueurs</div>
                <span class="mt-stat-icon" aria-hidden="true"><i class="ti ti-users"></i></span>
            </div>
            <div class="mt-stat-value" id="stat-collectors">
                <span class="skeleton-loading" style="display:block;height:30px;width:64px;"></span>
            </div>
        </article>

        {{-- Signalements en attente : filet et chiffre orange (source du badge de la cloche) --}}
        <article class="mt-stat is-pending">
            <div class="mt-stat-top">
                <div class="mt-stat-label">En attente</div>
                <span class="mt-stat-icon" aria-hidden="true"><i class="ti ti-clock"></i></span>
            </div>
            <div class="mt-stat-value" id="stat-pending">
                <span class="skeleton-loading" style="display:block;height:30px;width:64px;"></span>
            </div>
        </article>

        {{-- Ramassés aujourd'hui : chiffre vert --}}
        <article class="mt-stat is-collected">
            <div class="mt-stat-top">
                <div class="mt-stat-label">Ramassés aujourd'hui</div>
                <span class="mt-stat-icon" aria-hidden="true"><i class="ti ti-check"></i></span>
            </div>
            <div class="mt-stat-value" id="stat-collected-today">
                <span class="skeleton-loading" style="display:block;height:30px;width:64px;"></span>
            </div>
        </article>
    </section>

    <div class="row g-4 mb-4">
        {{-- Derniers signalements (5 premiers de GET /api/admin/reports) --}}
        <div class="col-12 col-xl-8">
            <section class="mt-panel">
                <div class="mt-panel-head">
                    <h3 class="mt-panel-title">Derniers signalements</h3>
                    <a href="{{ route('admin.reports') }}" class="mt-panel-link">Tout voir</a>
                </div>
                <div class="mt-panel-body is-flush">
                    <div class="mt-table-wrap">
                        <table class="mt-table">
                            <thead>
                                <tr>
                                    <th>Ménage</th>
                                    <th>Secteur</th>
                                    <th>Date</th>
                                    <th>Statut</th>
                                    <th>Éboueur</th>
                                </tr>
                            </thead>
                            <tbody id="recent-reports-body">
                                <tr>
                                    <td colspan="5">
                                        <span class="skeleton-loading" style="display:block;height:18px;width:100%;"></span>
                                    </td>
                                </tr>
                            </tbody>
                        </table>
                    </div>
                </div>
            </section>
        </div>

        {{-- Colonne latérale : carte du secteur et série des 7 jours --}}
        <div class="col-12 col-xl-4 d-flex flex-column gap-4">
            {{-- Mini-carte : mêmes polygones, masque et marqueurs que la page Carte,
                 via le module partagé public/js/mt-map.js --}}
            <section class="mt-panel">
                <div class="mt-panel-head">
                    <h3 class="mt-panel-title">Carte du secteur</h3>
                    <a href="{{ route('admin.map.page') }}" class="mt-panel-link">Agrandir</a>
                </div>
                <div class="mt-panel-body is-flush">
                    <div class="mt-mini-map-wrap">
                        <div id="dashboard-map"
                             class="mt-mini-map-canvas"
                             aria-label="Carte des ménages géolocalisés"></div>
                        <div id="dashboard-map-status" class="mt-mini-map-status">Chargement de la carte…</div>
                    </div>
                </div>
            </section>

            {{-- Graphique : série quotidienne de GET /api/admin/reports/series (7 ou 30 jours) --}}
            <section class="mt-panel">
                <div class="mt-panel-head">
                    <h3 class="mt-panel-title">Signalements par jour</h3>
                    <div class="mt-chart-toggle" role="group" aria-label="Période du graphique">
                        <button type="button" class="mt-chart-toggle-btn is-active"
                                data-days="7" aria-pressed="true">7 jours</button>
                        <button type="button" class="mt-chart-toggle-btn"
                                data-days="30" aria-pressed="false">30 jours</button>
                    </div>
                </div>
                <div class="mt-panel-body">
                    <div id="dashboard-chart" class="mt-chart">
                        {{-- Squelette de chargement, remplacé par le SVG --}}
                        <div class="skeleton-loading" style="height:150px;width:100%;"></div>
                    </div>
                    <p id="dashboard-chart-status" class="mt-chart-status mb-0 mt-2">Chargement…</p>
                    <div id="dashboard-chart-error" class="mt-chart-error d-none mt-2">
                        <span>Impossible de charger la série.</span>
                        <button type="button" class="mt-btn is-small" id="dashboard-chart-retry">Réessayer</button>
                    </div>
                </div>
            </section>
        </div>
    </div>

    {{-- Tableau « Par secteur » : super_admin uniquement (présent seulement si by_sector existe) --}}
    <section class="mt-panel d-none" id="by-sector-panel">
        <div class="mt-panel-head">
            <h3 class="mt-panel-title">Par secteur</h3>
            <span class="mt-bar-value">Part des signalements en attente</span>
        </div>
        <div class="mt-panel-body is-flush">
            <div class="mt-table-wrap">
                <table class="mt-table">
                    <thead>
                        <tr>
                            <th>Secteur</th>
                            <th class="is-num">Ménages</th>
                            <th class="is-num">Éboueurs</th>
                            <th class="is-num">En attente</th>
                            <th class="is-num">Ramassés aujourd'hui</th>
                            <th>Répartition</th>
                        </tr>
                    </thead>
                    <tbody id="by-sector-body"></tbody>
                </table>
            </div>
        </div>
    </section>

    <script>
        // Correspondance entre les statuts exacts de l'API et les badges affichés
        // (pending = orange, collected = vert, cancelled = gris).
        var REPORT_STATUS_META = {
            pending: { label: 'En attente', className: 'is-pending' },
            collected: { label: 'Ramassé', className: 'is-collected' },
            cancelled: { label: 'Annulé', className: 'is-cancelled' }
        };

        document.addEventListener('DOMContentLoaded', function () {
            // Chargement initial : réutilise la promesse partagée avec la cloche (un seul appel)
            loadDashboard(false);

            // Bouton « Actualiser » de la barre du haut : rafraîchit sans recharger la page
            document.addEventListener('mytrash:refresh', function (event) {
                event.preventDefault();
                loadDashboard(true);
            });
        });

        /**
         * Remplace le contenu d'une carte statistique par une valeur texte.
         * textContent est utilisé : aucune donnée n'est injectée en HTML brut.
         */
        function setStatValue(elementId, value) {
            var el = document.getElementById(elementId);
            if (!el) return;
            el.textContent = (value === null || value === undefined) ? '—' : String(value);
        }

        /**
         * Écrit dans la bannière la phrase construite à partir de pending_reports.
         */
        function renderBannerPending(count) {
            var el = document.getElementById('banner-pending');
            if (!el) return;

            var n = Number(count);
            if (isNaN(n)) {
                el.textContent = 'Signalements en attente indisponibles.';
                return;
            }

            el.textContent = '';
            if (n === 0) {
                el.textContent = 'Aucun signalement en attente de ramassage.';
                return;
            }

            // Nombre en gras puis texte accordé au singulier ou au pluriel
            var strong = document.createElement('strong');
            strong.textContent = String(n);
            el.appendChild(strong);
            el.appendChild(document.createTextNode(
                n === 1 ? ' signalement en attente de ramassage.' : ' signalements en attente de ramassage.'
            ));
        }

        /**
         * Affiche ou masque l'alerte d'erreur globale du tableau de bord.
         */
        function toggleDashboardError(show) {
            var box = document.getElementById('dashboard-error');
            if (box) box.classList.toggle('d-none', !show);
        }

        /**
         * Charge les statistiques puis les derniers signalements.
         * @param {boolean} force - true pour ignorer le cache de promesse (bouton Actualiser)
         */
        async function loadDashboard(force) {
            toggleDashboardError(false);
            try {
                // fetchAdminStats met aussi à jour le badge de la cloche (logique dans api.js)
                var response = await fetchAdminStats(force);
                if (!response || !response.data) {
                    throw new Error('Réponse vide');
                }
                var data = response.data;

                // Clés exactes de GET /api/admin/stats (docs/API.md §6.1)
                setStatValue('stat-households', data.households);
                setStatValue('stat-collectors', data.collectors);
                setStatValue('stat-pending', data.pending_reports);
                setStatValue('stat-collected-today', data.collected_today);
                renderBannerPending(data.pending_reports);

                // Tableau par secteur : uniquement présent pour le super_admin
                renderBySector(Array.isArray(data.by_sector) ? data.by_sector : []);

                // Puis les derniers signalements
                await loadRecentReports();
            } catch (error) {
                console.error('Erreur de chargement du tableau de bord :', error);
                toggleDashboardError(true);
                // Remplace les squelettes restants par un tiret pour arrêter l'animation
                ['stat-households', 'stat-collectors', 'stat-pending', 'stat-collected-today'].forEach(function (id) {
                    var el = document.getElementById(id);
                    if (el && el.querySelector('.skeleton-loading')) {
                        el.textContent = '—';
                    }
                });
            }
        }

        /**
         * Crée une cellule <td> dont le texte est échappé (textContent).
         */
        function createTextCell(text, className) {
            var td = document.createElement('td');
            if (className) {
                td.className = className;
            }
            td.textContent = (text === null || text === undefined || text === '') ? '—' : String(text);
            return td;
        }

        /**
         * Construit le badge de statut à partir du statut exact renvoyé par l'API.
         */
        function createStatusCell(status) {
            var td = document.createElement('td');
            var meta = REPORT_STATUS_META[status] || { label: status || '—', className: 'is-cancelled' };
            var badge = document.createElement('span');
            badge.className = 'mt-badge ' + meta.className;
            badge.textContent = meta.label;
            td.appendChild(badge);
            return td;
        }

        /**
         * Affiche le tableau « Par secteur » (super_admin). Masqué si absent.
         * La barre représente la part du secteur dans les signalements en attente
         * du périmètre (la somme des barres vaut 100 %).
         */
        function renderBySector(sectors) {
            var panel = document.getElementById('by-sector-panel');
            var tbody = document.getElementById('by-sector-body');
            if (!panel || !tbody) return;
            tbody.textContent = '';

            if (!sectors.length) {
                panel.classList.add('d-none');
                return;
            }

            // Total des signalements en attente du périmètre (base des pourcentages)
            var totalPending = sectors.reduce(function (sum, sector) {
                return sum + (Number(sector.pending_reports) || 0);
            }, 0);

            sectors.forEach(function (sector) {
                var tr = document.createElement('tr');
                tr.appendChild(createTextCell(sector.sector_name));

                var households = createTextCell(sector.households, 'is-num');
                var collectors = createTextCell(sector.collectors, 'is-num');
                var pending = createTextCell(sector.pending_reports, 'is-num');
                var collected = createTextCell(sector.collected_today, 'is-num');
                tr.appendChild(households);
                tr.appendChild(collectors);
                tr.appendChild(pending);
                tr.appendChild(collected);

                // Cellule de répartition : piste + aplat vert + pourcentage
                var pendingCount = Number(sector.pending_reports) || 0;
                var share = totalPending > 0 ? Math.round((pendingCount / totalPending) * 100) : 0;

                var cell = document.createElement('td');
                var wrapper = document.createElement('div');
                wrapper.className = 'mt-bar-cell';

                var bar = document.createElement('div');
                bar.className = 'mt-bar';
                var fill = document.createElement('span');
                fill.className = 'mt-bar-fill';
                fill.style.width = share + '%';
                bar.appendChild(fill);

                var value = document.createElement('span');
                value.className = 'mt-bar-value';
                value.textContent = share + ' %';

                wrapper.appendChild(bar);
                wrapper.appendChild(value);
                cell.appendChild(wrapper);
                tr.appendChild(cell);

                tbody.appendChild(tr);
            });

            panel.classList.remove('d-none');
        }

        /**
         * Charge les 5 derniers signalements via GET /api/admin/reports?page=1.
         * Toutes les valeurs sont insérées avec textContent (échappement automatique).
         */
        async function loadRecentReports() {
            var tbody = document.getElementById('recent-reports-body');
            try {
                var response = await apiFetch('/api/admin/reports?page=1');
                if (!response || !Array.isArray(response.data)) {
                    throw new Error('Réponse invalide');
                }

                var reports = response.data.slice(0, 5);
                tbody.textContent = '';

                if (reports.length === 0) {
                    var emptyRow = document.createElement('tr');
                    var emptyCell = document.createElement('td');
                    emptyCell.colSpan = 5;
                    emptyCell.className = 'mt-empty';
                    emptyCell.textContent = 'Aucun signalement';
                    emptyRow.appendChild(emptyCell);
                    tbody.appendChild(emptyRow);
                    return;
                }

                reports.forEach(function (report) {
                    var tr = document.createElement('tr');
                    // Format admin : household = {id, name, ...}, sector et collector à la racine (docs/API.md §6.2)
                    tr.appendChild(createTextCell(report.household ? report.household.name : null));
                    tr.appendChild(createTextCell(report.sector ? report.sector.name : null));
                    tr.appendChild(createTextCell(formatDate(report.reported_at)));
                    tr.appendChild(createStatusCell(report.status));
                    tr.appendChild(createTextCell(
                        report.collector ? report.collector.name : 'Non assigné',
                        report.collector ? '' : 'is-muted'
                    ));
                    tbody.appendChild(tr);
                });
            } catch (error) {
                console.error('Erreur de chargement des signalements :', error);
                tbody.textContent = '';
                var errorRow = document.createElement('tr');
                var errorCell = document.createElement('td');
                errorCell.colSpan = 5;
                errorCell.className = 'mt-empty';
                errorCell.textContent = 'Erreur de chargement des signalements';
                errorRow.appendChild(errorCell);
                tbody.appendChild(errorRow);
            }
        }
    </script>

    {{-- Leaflet puis le module de carte partagé : la mini-carte utilise exactement
         le même rendu (masque, trous, marqueurs) que la page Carte. --}}
    <script src="{{ asset('vendor/leaflet/leaflet.js') }}"></script>
    <script src="{{ asset('js/mt-map.js') }}"></script>
    <script src="{{ asset('js/pages/dashboard-map.js') }}"></script>
    <script src="{{ asset('js/pages/dashboard-chart.js') }}"></script>
@endsection
