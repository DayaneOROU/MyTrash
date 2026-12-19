/**
 * Page Journal d'audit (/admin/audit-logs — super_admin, lecture seule).
 *
 * Endpoints : GET /api/admin/audit-logs?action&user_id&from&to&page.
 * Les valeurs old_values / new_values sont affichées dans un <pre> alimenté par
 * textContent : jamais de HTML injecté.
 */

document.addEventListener('DOMContentLoaded', function () {
    const root = document.getElementById('audit-page');
    if (!root) return;

    const totalLabel = document.getElementById('audit-total');
    const userFilterInput = document.getElementById('audit-user-filter');
    const userChip = document.getElementById('audit-user-chip');
    const userLabel = document.getElementById('audit-user-label');

    /* ---------------------------------------------------------------------
     * Libellés lisibles des événements réellement émis par l'application
     * ------------------------------------------------------------------ */
    const EVENT_LABELS = {
        'report.created': 'Signalement créé',
        'report.collected': 'Signalement ramassé',
        'report.cancelled': 'Signalement annulé',
        'household.location.updated': 'Position du ménage mise à jour',
        'sector_change_request.created': 'Demande de secteur envoyée',
        'sector_change_request.approved': 'Demande de secteur approuvée',
        'sector_change_request.rejected': 'Demande de secteur refusée',
        'user.created': 'Compte créé',
        'user.updated': 'Compte modifié',
        'user.activated': 'Compte réactivé',
        'user.deactivated': 'Compte désactivé',
        'user.deleted': 'Compte supprimé',
        'user.password.reset': 'Mot de passe réinitialisé',
        'sector.created': 'Secteur créé',
        'sector.updated': 'Secteur modifié',
        'sector.deleted': 'Secteur supprimé',
        'auth.login': 'Connexion',
        'auth.login.success': 'Connexion réussie',
        'auth.login.failed': 'Échec de connexion',
        'auth.logout': 'Déconnexion (application)',
        'auth.web.logout': 'Déconnexion (web)',
        'auth.password.changed': 'Mot de passe changé'
    };

    /** Libellé d'une action, avec repli sur la valeur brute. */
    function eventLabel(event) {
        return EVENT_LABELS[event] || event;
    }

    /** Nom court d'une classe de modèle : App\Models\Report -> Report. */
    function shortType(type) {
        if (!type) return null;
        const parts = String(type).split('\\');
        return parts[parts.length - 1];
    }

    /* ---------------------------------------------------------------------
     * Ligne du tableau
     * ------------------------------------------------------------------ */
    function buildRow(log) {
        const tr = document.createElement('tr');

        const date = document.createElement('td');
        date.className = 'is-muted';
        date.textContent = formatDate(log.created_at);
        tr.appendChild(date);

        // Auteur (cliquable : filtre le journal sur cet utilisateur)
        const actor = document.createElement('td');
        if (log.actor) {
            const button = document.createElement('button');
            button.type = 'button';
            button.className = 'mt-btn is-small';
            button.textContent = log.actor.name;
            button.title = 'Filtrer sur cet utilisateur';
            button.addEventListener('click', () => filterByUser(log.actor));
            actor.appendChild(button);

            if (log.actor_role) {
                const role = document.createElement('div');
                role.className = 'mt-hint';
                role.textContent = log.actor_role;
                actor.appendChild(role);
            }
        } else {
            actor.textContent = '—';
            actor.className = 'is-muted';
        }
        tr.appendChild(actor);

        // Action : libellé lisible, avec la valeur technique en dessous
        const action = document.createElement('td');
        action.textContent = eventLabel(log.event);
        const raw = document.createElement('div');
        raw.className = 'mt-hint';
        raw.textContent = log.event;
        action.appendChild(raw);
        tr.appendChild(action);

        // Cible
        const target = document.createElement('td');
        target.textContent = log.auditable_type
            ? shortType(log.auditable_type) + ' #' + log.auditable_id
            : '—';
        if (!log.auditable_type) target.className = 'is-muted';
        tr.appendChild(target);

        const ip = document.createElement('td');
        ip.className = 'is-muted';
        ip.textContent = log.ip_address || '—';
        tr.appendChild(ip);

        const actions = document.createElement('td');
        actions.className = 'text-end';
        const detailBtn = document.createElement('button');
        detailBtn.type = 'button';
        detailBtn.className = 'mt-btn is-small';
        detailBtn.textContent = 'Détail';
        detailBtn.addEventListener('click', () => showDetail(log));
        actions.appendChild(detailBtn);
        tr.appendChild(actions);

        return tr;
    }

    /* ---------------------------------------------------------------------
     * Détail : valeurs avant / après en JSON, jamais en HTML brut
     * ------------------------------------------------------------------ */
    function showDetail(log) {
        const body = document.createElement('div');

        renderDetailList(body, [
            ['Identifiant', '#' + log.id],
            ['Date', formatDate(log.created_at)],
            ['Action', eventLabel(log.event) + ' (' + log.event + ')'],
            ['Utilisateur', log.actor ? log.actor.name : null],
            ['E-mail', log.actor ? log.actor.email : null],
            ['Rôle', log.actor_role],
            ['Cible', log.auditable_type ? shortType(log.auditable_type) + ' #' + log.auditable_id : null],
            ['IP', log.ip_address],
            ['Agent (user-agent)', log.user_agent]
        ]);

        // Valeurs avant / après
        const valuesWrapper = document.createElement('div');
        valuesWrapper.className = 'mt-3';

        const beforeTitle = document.createElement('h4');
        beforeTitle.className = 'mt-field-label mb-1';
        beforeTitle.textContent = 'Valeurs avant';

        const before = document.createElement('pre');
        before.className = 'mt-pre';
        before.textContent = log.old_values === null || log.old_values === undefined
            ? '—'
            : JSON.stringify(log.old_values, null, 2);

        const afterTitle = document.createElement('h4');
        afterTitle.className = 'mt-field-label mt-3 mb-1';
        afterTitle.textContent = 'Valeurs après';

        const after = document.createElement('pre');
        after.className = 'mt-pre';
        after.textContent = log.new_values === null || log.new_values === undefined
            ? '—'
            : JSON.stringify(log.new_values, null, 2);

        valuesWrapper.appendChild(beforeTitle);
        valuesWrapper.appendChild(before);
        valuesWrapper.appendChild(afterTitle);
        valuesWrapper.appendChild(after);
        body.appendChild(valuesWrapper);

        openModal({
            title: 'Entrée #' + log.id,
            size: 'lg',
            body: body,
            footer: [{ label: 'Fermer', variant: 'secondary', onClick: handle => handle.close() }]
        });
    }

    /* ---------------------------------------------------------------------
     * Filtre par auteur (user_id accepté par l'API)
     * ------------------------------------------------------------------ */
    function filterByUser(actor) {
        userFilterInput.value = String(actor.id);
        userLabel.textContent = actor.name + ' ✕';
        userChip.classList.remove('d-none');
        userLabel.title = 'Cliquer pour retirer ce filtre';
        userLabel.onclick = () => clearUserFilter();
        table.setFilters(collectCurrentFilters());
    }

    function clearUserFilter() {
        userFilterInput.value = '';
        userLabel.textContent = '';
        userChip.classList.add('d-none');
    }

    /** Filtres courants (le user_id est porté par un champ caché). */
    function collectCurrentFilters() {
        const filters = {};
        document.querySelectorAll('#audit-filters [data-filter]').forEach(field => {
            const value = (field.value || '').trim();
            if (value !== '') {
                filters[field.dataset.filter] = value;
            }
        });
        return filters;
    }

    /* ---------------------------------------------------------------------
     * Tableau paginé
     * ------------------------------------------------------------------ */
    const table = createDataTable({
        tbody: '#audit-body',
        pagination: '#audit-pagination',
        filterForm: '#audit-filters',
        states: { empty: '#audit-empty', error: '#audit-error' },
        columns: 6,
        filters: readUrlFilters(['action', 'user_id', 'from', 'to']),
        load: ({ page, filters }) => {
            const params = new URLSearchParams();
            params.set('page', page);
            Object.keys(filters).forEach(key => {
                if (filters[key] !== '' && filters[key] !== null) {
                    params.set(key, filters[key]);
                }
            });
            return apiFetch('/api/admin/audit-logs?' + params.toString());
        },
        row: buildRow,
        onLoaded: response => {
            const total = response.meta ? response.meta.total : response.data.length;
            totalLabel.textContent = total + (total > 1 ? ' entrées' : ' entrée');

            // Réaffiche le filtre auteur s'il vient de l'URL
            const userId = table.getState().filters.user_id;
            if (userId) {
                const first = response.data.find(item => item.actor && String(item.actor.id) === String(userId));
                userFilterInput.value = userId;
                userLabel.textContent = (first ? first.actor.name : 'Utilisateur #' + userId) + ' ✕';
                userLabel.title = 'Cliquer pour retirer ce filtre';
                userLabel.onclick = () => clearUserFilter();
                userChip.classList.remove('d-none');
            } else {
                clearUserFilter();
            }
        }
    });

    window.auditTable = table;
});
