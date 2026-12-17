@extends("layouts.admin")

@section("title", "Tableau de bord")
@section("header", "Tableau de bord")

@section("content")

    <div class="row row-deck row-cards">
        <!-- Carte Ménages -->
        <div class="col-12 col-sm-6 col-lg-3">
            <div class="card">
                <div class="card-body">
                    <div class="d-flex align-items-center">
                        <div class="subheader">Ménages</div>
                    </div>
                    <div class="h1 mb-3" id="stat-households">
                        <div class="skeleton-loading" style="height: 40px; width: 80px;"></div>
                    </div>
                    <div class="d-flex mb-2">
                        <div>
                            <span class="text-green d-inline-flex align-items-center lh-1">
                                <svg xmlns="http://www.w3.org/2000/svg" class="icon icon-sm" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round">
                                    <path stroke="none" d="M0 0h24v24H0z" fill="none"/>
                                    <path d="M3 12l4 -4a3 5 0 0 1 3 0l4 4" />
                                    <path d="M21 12l-4 -4a3 5 0 0 0 -3 0l-4 4" />
                                    <path d="M3 21l18 0" />
                                </svg>
                            </span>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- Carte Éboueurs -->
        <div class="col-12 col-sm-6 col-lg-3">
            <div class="card">
                <div class="card-body">
                    <div class="d-flex align-items-center">
                        <div class="subheader">Éboueurs</div>
                    </div>
                    <div class="h1 mb-3" id="stat-collectors">
                        <div class="skeleton-loading" style="height: 40px; width: 80px;"></div>
                    </div>
                    <div class="d-flex mb-2">
                        <div>
                            <span class="text-blue d-inline-flex align-items-center lh-1">
                                <svg xmlns="http://www.w3.org/2000/svg" class="icon icon-sm" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round">
                                    <path stroke="none" d="M0 0h24v24H0z" fill="none"/>
                                    <path d="M8 7a4 4 0 1 0 8 0a4 4 0 0 0 -8 0" />
                                    <path d="M6 21v-2a4 4 0 0 1 4 -4h4a4 4 0 0 1 4 4v2" />
                                </svg>
                            </span>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- Carte Signalements en attente -->
        <div class="col-12 col-sm-6 col-lg-3">
            <div class="card">
                <div class="card-body">
                    <div class="d-flex align-items-center">
                        <div class="subheader">Signalements en attente</div>
                    </div>
                    <div class="h1 mb-3" id="stat-pending">
                        <div class="skeleton-loading" style="height: 40px; width: 80px;"></div>
                    </div>
                    <div class="d-flex mb-2">
                        <div>
                            <span class="text-yellow d-inline-flex align-items-center lh-1">
                                <svg xmlns="http://www.w3.org/2000/svg" class="icon icon-sm" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round">
                                    <path stroke="none" d="M0 0h24v24H0z" fill="none"/>
                                    <path d="M12 12m-9 0a9 9 0 1 0 18 0a9 9 0 1 0 -18 0" />
                                    <path d="M12 10m-3 0a3 3 0 1 0 6 0a3 3 0 1 0 -6 0" />
                                    <path d="M6 12h12" />
                                </svg>
                            </span>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- Carte Ramassés aujourd'hui -->
        <div class="col-12 col-sm-6 col-lg-3">
            <div class="card">
                <div class="card-body">
                    <div class="d-flex align-items-center">
                        <div class="subheader">Ramassés aujourd'hui</div>
                    </div>
                    <div class="h1 mb-3" id="stat-collected-today">
                        <div class="skeleton-loading" style="height: 40px; width: 80px;"></div>
                    </div>
                    <div class="d-flex mb-2">
                        <div>
                            <span class="text-green d-inline-flex align-items-center lh-1">
                                <svg xmlns="http://www.w3.org/2000/svg" class="icon icon-sm" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round">
                                    <path stroke="none" d="M0 0h24v24H0z" fill="none"/>
                                    <path d="M5 12l5 5l10 -10" />
                                </svg>
                            </span>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <!-- Bouton Actualiser -->
    <div class="row mb-3">
        <div class="col-12">
            <button id="refresh-btn" class="btn btn-primary">
                <svg xmlns="http://www.w3.org/2000/svg" class="icon" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round">
                    <path stroke="none" d="M0 0h24v24H0z" fill="none"/>
                    <path d="M20 11a8.1 8.1 0 0 0 -15.5 -2m-.5 -4v4h4" />
                    <path d="M4 13a8.1 8.1 0 0 0 15.5 2m.5 4v-4h-4" />
                </svg>
                Actualiser
            </button>
        </div>
    </div>

    <!-- Tableau Par secteur (super_admin uniquement) -->
    <div class="row row-deck row-cards mb-3" id="by-sector-row" style="display: none;">
        <div class="col-12">
            <div class="card">
                <div class="card-header">
                    <h3 class="card-title">Par secteur</h3>
                </div>
                <div class="table-responsive">
                    <table class="table card-table table-vcenter text-nowrap datatable">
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

    <!-- Tableau des 5 derniers signalements -->
    <div class="row row-deck row-cards">
        <div class="col-12">
            <div class="card">
                <div class="card-header">
                    <h3 class="card-title">5 derniers signalements</h3>
                </div>
                <div class="table-responsive">
                    <table class="table card-table table-vcenter text-nowrap datatable">
                        <thead>
                            <tr>
                                <th>Ménage</th>
                                <th>Secteur</th>
                                <th>Date</th>
                                <th>Statut</th>
                            </tr>
                        </thead>
                        <tbody id="recent-reports-body">
                            <tr>
                                <td colspan="4" class="text-center">
                                    <div class="skeleton-loading" style="height: 40px; width: 100%;"></div>
                                </td>
                            </tr>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    </div>

    <style>
        .skeleton-loading {
            background: linear-gradient(90deg, #e0e0e0 25%, #f0f0f0 50%, #e0e0e0 75%);
            background-size: 200% 100%;
            animation: skeleton-loading 1.5s infinite;
            border-radius: 4px;
        }
        @keyframes skeleton-loading {
            0% { background-position: 200% 0; }
            100% { background-position: -200% 0; }
        }
    </style>

    <script>
        document.addEventListener('DOMContentLoaded', function() {
            loadDashboard();

            document.getElementById('refresh-btn').addEventListener('click', loadDashboard);
        });

        async function loadDashboard() {
            try {
                const response = await apiFetch('/api/admin/stats');
                if (!response) return;

                const data = response.data;

                // Affiche les statistiques générales (clés exactes de l'API : §docs/API.md)
                document.getElementById('stat-households').textContent = data.households;
                document.getElementById('stat-collectors').textContent = data.collectors;
                document.getElementById('stat-pending').textContent = data.pending_reports;
                document.getElementById('stat-collected-today').textContent = data.collected_today;

                // Affiche le tableau par secteur si l'utilisateur est super_admin
                if (data.by_sector && data.by_sector.length > 0) {
                    document.getElementById('by-sector-row').style.display = 'flex';
                    const tbody = document.getElementById('by-sector-body');
                    tbody.innerHTML = data.by_sector.map(sector => `
                        <tr>
                            <td>${sector.sector_name}</td>
                            <td>${sector.households}</td>
                            <td>${sector.collectors}</td>
                            <td>${sector.pending_reports}</td>
                            <td>${sector.collected_today}</td>
                        </tr>
                    `).join('');
                }

                // Charge les 5 derniers signalements
                loadRecentReports();
            } catch (error) {
                console.error('Error loading dashboard:', error);
            }
        }

        async function loadRecentReports() {
            try {
                const response = await apiFetch('/api/admin/reports?page=1');
                if (!response) return;

                const reports = response.data.slice(0, 5);
                const tbody = document.getElementById('recent-reports-body');

                if (reports.length === 0) {
                    tbody.innerHTML = '<tr><td colspan="4" class="text-center text-muted">Aucun signalement</td></tr>';
                    return;
                }

                tbody.innerHTML = reports.map(report => {
                    const statusBadge = getStatusBadge(report.status);
                    // Format admin : household = {id,name,email,phone}, sector à la racine,
                    // date = reported_at (cf. docs/API.md §9.8).
                    return `
                        <tr>
                            <td>${report.household?.name || '—'}</td>
                            <td>${report.sector?.name || '—'}</td>
                            <td>${formatDate(report.reported_at)}</td>
                            <td>${statusBadge}</td>
                        </tr>
                    `;
                }).join('');
            } catch (error) {
                console.error('Error loading recent reports:', error);
                document.getElementById('recent-reports-body').innerHTML = '<tr><td colspan="4" class="text-center text-danger">Erreur de chargement</td></tr>';
            }
        }

        function getStatusBadge(status) {
            const badges = {
                'pending': '<span class="badge bg-warning">En attente</span>',
                'collected': '<span class="badge bg-success">Ramassé</span>',
                'cancelled': '<span class="badge bg-secondary">Annulé</span>'
            };
            return badges[status] || `<span class="badge bg-secondary">${status}</span>`;
        }
    </script>
@endsection
