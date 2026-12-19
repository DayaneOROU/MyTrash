/**
 * Page Signalements (/admin/reports).
 *
 * Lecture seule : l'API n'expose que GET /api/admin/reports (pas de détail,
 * pas de modification, pas d'assignation). Les filtres visibles sont
 * exactement ceux acceptés par l'API : status, sector_id, from, to, page.
 */

document.addEventListener('DOMContentLoaded', function () {
    const root = document.getElementById('reports-page');
    if (!root) return;

    const isSuperAdmin = root.dataset.role === 'super_admin';
    const totalLabel = document.getElementById('reports-total');

    /* ---------------------------------------------------------------------
     * Filtre « secteur » : options chargées depuis l'API (super_admin seulement)
     * ------------------------------------------------------------------ */
    if (isSuperAdmin) {
        const sectorSelect = document.getElementById('reports-sector');

        apiFetch('/api/admin/sectors')
            .then(response => {
                if (!response || !Array.isArray(response.data)) return;

                fillSelect(
                    sectorSelect,
                    response.data.map(sector => ({
                        value: sector.id,
                        label: sector.name + ' (' + sector.code + ')'
                    })),
                    'Tous les secteurs'
                );

                // Une valeur venue de l'URL doit rester sélectionnée après remplissage
                const fromUrl = new URLSearchParams(window.location.search).get('sector_id');
                if (fromUrl) {
                    sectorSelect.value = fromUrl;
                }
            })
            .catch(() => {
                // Le filtre reste inutilisable mais la page continue de fonctionner
                console.error('Chargement des secteurs impossible');
            });
    }

    /* ---------------------------------------------------------------------
     * Construction d'une ligne du tableau
     * ------------------------------------------------------------------ */
    function buildRow(report) {
        const tr = document.createElement('tr');

        // Ménage
        const household = document.createElement('td');
        household.textContent = report.household ? report.household.name : '—';
        tr.appendChild(household);

        // Secteur
        const sector = document.createElement('td');
        sector.textContent = report.sector ? report.sector.name : '—';
        tr.appendChild(sector);

        // Date du signalement
        const date = document.createElement('td');
        date.textContent = formatDate(report.reported_at);
        date.className = 'is-muted';
        tr.appendChild(date);

        // Statut (badge plein)
        const statusMeta = reportStatusMeta(report.status);
        const status = document.createElement('td');
        status.appendChild(createBadge(statusMeta.label, statusMeta.className));
        tr.appendChild(status);

        // Éboueur
        const collector = document.createElement('td');
        if (report.collector) {
            collector.textContent = report.collector.name;
        } else {
            collector.textContent = 'Non assigné';
            collector.className = 'is-muted';
        }
        tr.appendChild(collector);

        // Action : détail
        const actions = document.createElement('td');
        actions.className = 'text-end';
        const detailBtn = document.createElement('button');
        detailBtn.type = 'button';
        detailBtn.className = 'mt-btn is-small';
        detailBtn.textContent = 'Détail';
        detailBtn.setAttribute('aria-label', 'Voir le détail du signalement');
        detailBtn.addEventListener('click', () => showDetail(report));
        actions.appendChild(detailBtn);
        tr.appendChild(actions);

        return tr;
    }

    /* ---------------------------------------------------------------------
     * Modale de détail : toutes les informations fournies par l'API
     * ------------------------------------------------------------------ */
    function showDetail(report) {
        const body = document.createElement('div');
        const statusMeta = reportStatusMeta(report.status);

        renderDetailList(body, [
            ['Identifiant', '#' + report.id],
            ['Statut', createBadge(statusMeta.label, statusMeta.className)],
            ['Ménage', report.household ? report.household.name : null],
            ['Secteur', report.sector ? report.sector.name + ' (' + report.sector.code + ')' : null],
            ['Signalé le', formatDate(report.reported_at)],
            ['Ramassé le', report.collected_at ? formatDate(report.collected_at) : null],
            ['Éboueur', report.collector ? report.collector.name : 'Non assigné'],
            ['Latitude', report.latitude],
            ['Longitude', report.longitude]
        ]);

        openModal({
            title: 'Signalement #' + report.id,
            body: body,
            footer: [{ label: 'Fermer', variant: 'secondary', onClick: handle => handle.close() }]
        });
    }

    /* ---------------------------------------------------------------------
     * Tableau paginé (helpers de public/js/api.js)
     * ------------------------------------------------------------------ */
    const table = createDataTable({
        tbody: '#reports-body',
        pagination: '#reports-pagination',
        filterForm: '#reports-filters',
        states: { empty: '#reports-empty', error: '#reports-error' },
        columns: 6,
        // Filtres initiaux : ceux de l'URL (liens partageables)
        filters: readUrlFilters(['status', 'sector_id', 'from', 'to']),
        load: ({ page, filters }) => {
            const params = new URLSearchParams();
            params.set('page', page);
            Object.keys(filters).forEach(key => {
                if (filters[key] !== '' && filters[key] !== null) {
                    params.set(key, filters[key]);
                }
            });
            return apiFetch('/api/admin/reports?' + params.toString());
        },
        row: buildRow,
        onLoaded: response => {
            const total = response.meta ? response.meta.total : response.data.length;
            totalLabel.textContent = total + (total > 1 ? ' signalements' : ' signalement');
        }
    });

    // Le formulaire de filtres est géré par createDataTable (submit + change).
    // `table` est exposé pour les tests manuels en console.
    window.reportsTable = table;
});
