@extends("layouts.admin")

@section("title", "Tableau de bord")

@section("content")

    {{-- Message d'erreur global si une requête échoue --}}
    <div id="dashboard-error" class="alert alert-danger d-none" role="alert">
        Impossible de charger les données du tableau de bord. Réessayez avec le bouton « Actualiser ».
    </div>

    {{-- Bouton Actualiser (pas de polling) --}}
    <div class="d-flex justify-content-end mb-3">
        <button id="refresh-btn" class="btn btn-primary">
            <svg xmlns="http://www.w3.org/2000/svg" class="icon me-1" width="18" height="18" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                <path d="M20 11a8.1 8.1 0 0 0 -15.5 -2m-.5 -4v4h4" />
                <path d="M4 13a8.1 8.1 0 0 0 15.5 2m.5 4v-4h-4" />
            </svg>
            Actualiser
        </button>
    </div>

    {{-- 4 cartes de statistiques alimentées par GET /api/admin/stats --}}
    <div class="row row-deck row-cards">
        {{-- Carte Ménages --}}
        <div class="col-12 col-sm-6 col-lg-3">
            <div class="card stat-card">
                <div class="card-body d-flex align-items-start justify-content-between">
                    <div>
                        <div class="stat-label">Ménages</div>
                        <div class="stat-value" id="stat-households">
                            <div class="skeleton-loading" style="height: 32px; width: 70px;"></div>
                        </div>
                    </div>
                    <span class="stat-icon is-green" aria-hidden="true">
                        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                            <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                            <path d="M5 12l-2 0l9 -9l9 9l-2 0" />
                            <path d="M5 12v7a2 2 0 0 0 2 2h10a2 2 0 0 0 2 -2v-7" />
                            <path d="M9 21v-6a2 2 0 0 1 2 -2h2a2 2 0 0 1 2 2v6" />
                        </svg>
                    </span>
                </div>
            </div>
        </div>

        {{-- Carte Éboueurs --}}
        <div class="col-12 col-sm-6 col-lg-3">
            <div class="card stat-card">
                <div class="card-body d-flex align-items-start justify-content-between">
                    <div>
                        <div class="stat-label">Éboueurs</div>
                        <div class="stat-value" id="stat-collectors">
                            <div class="skeleton-loading" style="height: 32px; width: 70px;"></div>
                        </div>
                    </div>
                    <span class="stat-icon is-blue" aria-hidden="true">
                        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                            <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                            <path d="M9 7m-4 0a4 4 0 1 0 8 0a4 4 0 1 0 -8 0" />
                            <path d="M3 21v-2a4 4 0 0 1 4 -4h4a4 4 0 0 1 4 4v2" />
                            <path d="M16 3.13a4 4 0 0 1 0 7.75" />
                            <path d="M21 21v-2a4 4 0 0 0 -3 -3.85" />
                        </svg>
                    </span>
                </div>
            </div>
        </div>

        {{-- Carte Signalements en attente (source du badge de la cloche) --}}
        <div class="col-12 col-sm-6 col-lg-3">
            <div class="card stat-card">
                <div class="card-body d-flex align-items-start justify-content-between">
                    <div>
                        <div class="stat-label">Signalements en attente</div>
                        <div class="stat-value" id="stat-pending">
                            <div class="skeleton-loading" style="height: 32px; width: 70px;"></div>
                        </div>
                    </div>
                    <span class="stat-icon is-orange" aria-hidden="true">
                        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                            <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                            <path d="M10 5a2 2 0 1 1 4 0a7 7 0 0 1 4 6v3a4 4 0 0 0 2 3h-16a4 4 0 0 0 2 -3v-3a7 7 0 0 1 4 -6" />
                            <path d="M9 17v1a3 3 0 0 0 6 0v-1" />
                        </svg>
                    </span>
                </div>
            </div>
        </div>

        {{-- Carte Ramassés aujourd'hui --}}
        <div class="col-12 col-sm-6 col-lg-3">
            <div class="card stat-card">
                <div class="card-body d-flex align-items-start justify-content-between">
                    <div>
                        <div class="stat-label">Ramassés aujourd'hui</div>
                        <div class="stat-value" id="stat-collected-today">
                            <div class="skeleton-loading" style="height: 32px; width: 70px;"></div>
                        </div>
                    </div>
                    <span class="stat-icon is-green" aria-hidden="true">
                        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                            <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                            <path d="M5 12l5 5l10 -10" />
                        </svg>
                    </span>
                </div>
            </div>
        </div>
    </div>

    {{--
        Bloc « Signalements des 7 derniers jours » volontairement absent :
        docs/API.md ne décrit aucun endpoint de série par jour (GET /api/admin/stats
        ne renvoie que des totaux). Voir le rapport pour l'ajout d'API nécessaire.
    --}}

    {{-- Emplacement de la carte du secteur (Leaflet viendra en phase D) --}}
    <div class="row row-cards mt-1 mb-3">
        <div class="col-12">
            <div class="card">
                <div class="card-header">
                    <h3 class="card-title">Carte du secteur</h3>
                    <div class="card-actions">
                        <a href="{{ route('admin.map') }}" class="link-primary">Agrandir</a>
                    </div>
                </div>
                <div class="card-body map-placeholder">
                    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                        <path stroke="none" d="M0 0h24v24H0z" fill="none" />
                        <path d="M3 7l6 -3l6 3l6 -3v13l-6 3l-6 -3l-6 3v-13" />
                        <path d="M9 4v13" />
                        <path d="M15 7v13" />
                    </svg>
                    <div class="fw-semibold text-dark">Bientôt disponible</div>
                    <p class="text-muted mb-0">La carte interactive des ménages sera ajoutée dans une phase ultérieure.</p>
                </div>
            </div>
        </div>
    </div>

    {{-- Tableau des derniers signalements (5 premiers de GET /api/admin/reports) --}}
    <div class="row row-deck row-cards mb-3">
        <div class="col-12">
            <div class="card">
                <div class="card-header">
                    <h3 class="card-title">Derniers signalements</h3>
                </div>
                <div class="table-responsive">
                    <table class="table card-table table-vcenter text-nowrap">
                        <thead>
                            <tr>
                                <th>Ménage</th>
                                <th>Secteur</th>
                                <th>Date</th>
                                <th>Statut</th>
                                {{-- L'API admin/reports fournit bien « collector » (objet ou null) --}}
                                <th>Éboueur</th>
                            </tr>
                        </thead>
                        <tbody id="recent-reports-body">
                            <tr>
                                <td colspan="5" class="text-center">
                                    <div class="skeleton-loading" style="height: 40px; width: 100%;"></div>
                                </td>
                            </tr>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    </div>

    {{-- Tableau Par secteur (super_admin uniquement : présent seulement si by_sector existe) --}}
    <div class="row row-deck row-cards mb-3" id="by-sector-row" style="display: none;">
        <div class="col-12">
            <div class="card">
                <div class="card-header">
                    <h3 class="card-title">Par secteur</h3>
                </div>
                <div class="table-responsive">
                    <table class="table card-table table-vcenter text-nowrap">
                        <thead>
                            <tr>
                                <th>Secteur</th>
                                <th>Ménages</th>
                                <th>Éboueurs</th>
                                <th>En attente</th>
                                <th>Ramassés aujourd'hui</th>
                            </tr>
                        </thead>
                        <tbody id="by-sector-body">
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    </div>

    <script>
        // Correspondance entre les statuts exacts de l'API et les badges affichés
        // (pending = orange, collected = vert, cancelled = gris).
        var REPORT_STATUS_META = {
            pending: { label: 'En attente', className: 'badge-pending' },
            collected: { label: 'Ramassé', className: 'badge-collected' },
            cancelled: { label: 'Annulé', className: 'badge-cancelled' }
        };

        document.addEventListener('DOMContentLoaded', function () {
            // Chargement initial : réutilise la promesse partagée avec la cloche (un seul appel).
            loadDashboard(false);

            // Le bouton force un nouvel appel de /api/admin/stats puis rafraîchit tout.
            document.getElementById('refresh-btn').addEventListener('click', function () {
                loadDashboard(true);
            });
        });

        /**
         * Remplace le contenu d'une carte statistique par une valeur texte.
         * textContent est utilisé : aucune donnée n'est injectée en HTML brut.
         */
        function setStatValue(elementId, value) {
            var el = document.getElementById(elementId);
            // Une valeur absente ou non numérique est affichée par un tiret.
            el.textContent = (value === null || value === undefined) ? '—' : String(value);
        }

        /**
         * Affiche ou masque l'alerte d'erreur globale du tableau de bord.
         */
        function toggleDashboardError(show) {
            var box = document.getElementById('dashboard-error');
            box.classList.toggle('d-none', !show);
        }

        /**
         * Charge les statistiques puis les derniers signalements.
         * @param {boolean} force - true pour ignorer le cache de promesse (bouton Actualiser).
         */
        async function loadDashboard(force) {
            toggleDashboardError(false);
            try {
                // fetchAdminStats met aussi à jour le badge de la cloche (logique dans api.js).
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

                // Tableau par secteur : uniquement présent pour le super_admin
                renderBySector(Array.isArray(data.by_sector) ? data.by_sector : []);

                // Puis les derniers signalements
                await loadRecentReports();
            } catch (error) {
                console.error('Erreur de chargement du tableau de bord :', error);
                toggleDashboardError(true);
                // Remplace les squelettes restants par un tiret pour ne pas laisser tourner l'animation.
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
            var meta = REPORT_STATUS_META[status] || { label: status || '—', className: 'badge-cancelled' };
            var badge = document.createElement('span');
            badge.className = 'badge-status ' + meta.className;
            badge.textContent = meta.label;
            td.appendChild(badge);
            return td;
        }

        /**
         * Affiche le tableau « Par secteur » (super_admin). Masqué si absent.
         */
        function renderBySector(sectors) {
            var row = document.getElementById('by-sector-row');
            var tbody = document.getElementById('by-sector-body');
            tbody.textContent = '';

            if (!sectors.length) {
                row.style.display = 'none';
                return;
            }

            sectors.forEach(function (sector) {
                var tr = document.createElement('tr');
                tr.appendChild(createTextCell(sector.sector_name));
                tr.appendChild(createTextCell(sector.households, 'text-end'));
                tr.appendChild(createTextCell(sector.collectors, 'text-end'));
                tr.appendChild(createTextCell(sector.pending_reports, 'text-end'));
                tr.appendChild(createTextCell(sector.collected_today, 'text-end'));
                tbody.appendChild(tr);
            });
            row.style.display = 'flex';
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
                    emptyCell.className = 'text-center text-muted';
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
                    tr.appendChild(createTextCell(report.collector ? report.collector.name : 'Non assigné'));
                    tbody.appendChild(tr);
                });
            } catch (error) {
                console.error('Erreur de chargement des signalements :', error);
                tbody.textContent = '';
                var errorRow = document.createElement('tr');
                var errorCell = document.createElement('td');
                errorCell.colSpan = 5;
                errorCell.className = 'text-center text-danger';
                errorCell.textContent = 'Erreur de chargement';
                errorRow.appendChild(errorCell);
                tbody.appendChild(errorRow);
            }
        }
    </script>
@endsection
