/**
 * Page Demandes de secteur (/admin/sector-change-requests — super_admin).
 *
 * Endpoints : GET /api/admin/sector-change-requests?status&page,
 *             PATCH /api/admin/sector-change-requests/{id}/approve,
 *             PATCH /api/admin/sector-change-requests/{id}/reject ({decision_note}).
 * L'approbation déplace réellement le compte vers le secteur demandé.
 */

document.addEventListener('DOMContentLoaded', function () {
    const root = document.getElementById('requests-page');
    if (!root) return;

    const totalLabel = document.getElementById('requests-total');

    // Libellés et couleurs des statuts de demande
    const STATUS_META = {
        pending: { label: 'En attente', className: 'is-pending' },
        approved: { label: 'Approuvée', className: 'is-collected' },
        rejected: { label: 'Refusée', className: 'is-cancelled' }
    };

    function statusMeta(status) {
        return STATUS_META[status] || { label: status || '—', className: 'is-cancelled' };
    }

    /* ---------------------------------------------------------------------
     * Ligne du tableau
     * ------------------------------------------------------------------ */
    function buildRow(request) {
        const tr = document.createElement('tr');

        const requester = document.createElement('td');
        requester.textContent = request.user ? request.user.name : '—';
        if (request.user && request.user.email) {
            const email = document.createElement('div');
            email.className = 'mt-hint';
            email.textContent = request.user.email;
            requester.appendChild(email);
        }
        tr.appendChild(requester);

        const from = document.createElement('td');
        from.textContent = request.from_sector ? request.from_sector.name : '—';
        tr.appendChild(from);

        const to = document.createElement('td');
        to.textContent = request.to_sector ? request.to_sector.name : '—';
        tr.appendChild(to);

        const date = document.createElement('td');
        date.className = 'is-muted';
        date.textContent = formatDate(request.created_at);
        tr.appendChild(date);

        const status = document.createElement('td');
        const meta = statusMeta(request.status);
        status.appendChild(createBadge(meta.label, meta.className));
        tr.appendChild(status);

        const reason = document.createElement('td');
        reason.textContent = request.reason || '—';
        if (!request.reason) reason.className = 'is-muted';
        tr.appendChild(reason);

        // Actions : seulement pour une demande encore en attente
        const actions = document.createElement('td');
        actions.className = 'text-end';
        const group = document.createElement('div');
        group.className = 'mt-actions justify-content-end';

        const detailBtn = document.createElement('button');
        detailBtn.type = 'button';
        detailBtn.className = 'mt-btn is-small';
        detailBtn.textContent = 'Détail';
        detailBtn.addEventListener('click', () => showDetail(request));
        group.appendChild(detailBtn);

        if (request.status === 'pending') {
            const approveBtn = document.createElement('button');
            approveBtn.type = 'button';
            approveBtn.className = 'mt-btn is-small is-primary';
            approveBtn.textContent = 'Approuver';
            approveBtn.addEventListener('click', () => approve(request));
            group.appendChild(approveBtn);

            const rejectBtn = document.createElement('button');
            rejectBtn.type = 'button';
            rejectBtn.className = 'mt-btn is-small is-danger';
            rejectBtn.textContent = 'Refuser';
            rejectBtn.addEventListener('click', () => openReject(request));
            group.appendChild(rejectBtn);
        }

        actions.appendChild(group);
        tr.appendChild(actions);

        return tr;
    }

    /* ---------------------------------------------------------------------
     * Détail (lecture seule)
     * ------------------------------------------------------------------ */
    function showDetail(request) {
        const body = document.createElement('div');
        const meta = statusMeta(request.status);

        renderDetailList(body, [
            ['Demande', '#' + request.id],
            ['Statut', createBadge(meta.label, meta.className)],
            ['Demandeur', request.user ? request.user.name : null],
            ['E-mail', request.user ? request.user.email : null],
            ['Secteur actuel', request.from_sector ? request.from_sector.name + ' (' + request.from_sector.code + ')' : null],
            ['Secteur demandé', request.to_sector ? request.to_sector.name + ' (' + request.to_sector.code + ')' : null],
            ['Motif', request.reason],
            ['Décidée par', request.decided_by ? request.decided_by.name : null],
            ['Décidée le', request.decided_at ? formatDate(request.decided_at) : null],
            ['Note de décision', request.decision_note],
            ['Créée le', formatDate(request.created_at)]
        ]);

        openModal({
            title: 'Demande #' + request.id,
            body: body,
            footer: [{ label: 'Fermer', variant: 'secondary', onClick: handle => handle.close() }]
        });
    }

    /* ---------------------------------------------------------------------
     * Approbation avec confirmation
     * ------------------------------------------------------------------ */
    async function approve(request) {
        const confirmed = await confirmDialog({
            title: 'Approuver cette demande ?',
            message: (request.user ? request.user.name : 'Ce compte')
                + ' sera rattaché au secteur ' + (request.to_sector ? request.to_sector.name : 'demandé') + '.',
            confirmLabel: 'Approuver',
            variant: 'primary'
        });

        if (!confirmed) return;

        try {
            const response = await apiFetch(
                '/api/admin/sector-change-requests/' + request.id + '/approve',
                { method: 'PATCH' }
            );

            if (response && response.data) {
                toast('Demande approuvée.', 'success');
                table.reload();
            }
        } catch (error) {
            console.error('Approbation impossible :', error);
        }
    }

    /* ---------------------------------------------------------------------
     * Refus : motif facultatif (l'API l'accepte en option, 500 caractères max)
     * ------------------------------------------------------------------ */
    function openReject(request) {
        const form = document.createElement('form');
        form.noValidate = true;

        const wrapper = document.createElement('div');
        wrapper.className = 'mb-2';

        const label = document.createElement('label');
        label.className = 'form-label';
        label.setAttribute('for', 'reject-note');
        label.textContent = 'Motif du refus (facultatif)';

        const textarea = document.createElement('textarea');
        textarea.className = 'form-control';
        textarea.id = 'reject-note';
        textarea.name = 'decision_note';
        textarea.rows = 3;
        textarea.maxLength = 500;
        textarea.placeholder = 'Secteur déjà couvert, effectif insuffisant…';

        const error = document.createElement('div');
        error.className = 'invalid-feedback d-none';
        error.dataset.errorFor = 'decision_note';

        wrapper.appendChild(label);
        wrapper.appendChild(textarea);
        wrapper.appendChild(error);
        form.appendChild(wrapper);

        openModal({
            title: 'Refuser la demande #' + request.id,
            body: form,
            footer: [
                { label: 'Annuler', variant: 'secondary', onClick: handle => handle.close() },
                {
                    label: 'Refuser la demande',
                    variant: 'danger',
                    onClick: async (modalHandle, button) => {
                        clearFormErrors(form);
                        setButtonBusy(button, true);

                        const note = textarea.value.trim();

                        try {
                            const response = await apiFetch(
                                '/api/admin/sector-change-requests/' + request.id + '/reject',
                                {
                                    method: 'PATCH',
                                    headers: { 'Content-Type': 'application/json' },
                                    body: JSON.stringify({ decision_note: note === '' ? null : note })
                                }
                            );

                            if (response && response.errors) {
                                renderFormErrors(form, response.errors);
                                return;
                            }

                            if (response && response.data) {
                                toast('Demande refusée.', 'success');
                                modalHandle.close();
                                table.reload();
                            }
                        } catch (error) {
                            console.error('Refus impossible :', error);
                        } finally {
                            setButtonBusy(button, false);
                        }
                    }
                }
            ]
        });
    }

    /* ---------------------------------------------------------------------
     * Tableau paginé
     * ------------------------------------------------------------------ */
    const table = createDataTable({
        tbody: '#requests-body',
        pagination: '#requests-pagination',
        filterForm: '#requests-filters',
        states: { empty: '#requests-empty', error: '#requests-error' },
        columns: 7,
        filters: readUrlFilters(['status']),
        load: ({ page, filters }) => {
            const params = new URLSearchParams();
            params.set('page', page);
            if (filters.status) {
                params.set('status', filters.status);
            }
            return apiFetch('/api/admin/sector-change-requests?' + params.toString());
        },
        row: buildRow,
        onLoaded: response => {
            const total = response.meta ? response.meta.total : response.data.length;
            totalLabel.textContent = total + (total > 1 ? ' demandes' : ' demande');
        }
    });

    window.sectorRequestsTable = table;
});
