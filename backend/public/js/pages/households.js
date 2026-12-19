/**
 * Page Ménages (/admin/households).
 *
 * Lecture : GET /api/admin/households (search, sector_id, page) et
 *          GET /api/admin/households/{id} pour le détail.
 * Écriture : réservée au super_admin, via les endpoints de comptes
 *          (PUT /api/admin/users/{id}, PATCH .../activate, .../deactivate).
 *          Un sector_admin ne peut pas gérer un ménage : aucune action affichée.
 */

document.addEventListener('DOMContentLoaded', function () {
    const root = document.getElementById('households-page');
    if (!root) return;

    const isSuperAdmin = root.dataset.role === 'super_admin';
    const totalLabel = document.getElementById('households-total');

    /* ---------------------------------------------------------------------
     * Filtre « secteur » (super_admin) : options issues de l'API
     * ------------------------------------------------------------------ */
    if (isSuperAdmin) {
        const sectorSelect = document.getElementById('households-sector');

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

                const fromUrl = new URLSearchParams(window.location.search).get('sector_id');
                if (fromUrl) {
                    sectorSelect.value = fromUrl;
                }
            })
            .catch(() => console.error('Chargement des secteurs impossible'));
    }

    /* ---------------------------------------------------------------------
     * Cellules du tableau
     * ------------------------------------------------------------------ */
    function buildRow(household) {
        const tr = document.createElement('tr');

        const name = document.createElement('td');
        name.textContent = household.name;
        tr.appendChild(name);

        const phone = document.createElement('td');
        phone.textContent = household.phone || '—';
        if (!household.phone) phone.className = 'is-muted';
        tr.appendChild(phone);

        const address = document.createElement('td');
        address.textContent = household.address_note || '—';
        if (!household.address_note) address.className = 'is-muted';
        tr.appendChild(address);

        const sector = document.createElement('td');
        sector.textContent = household.sector ? household.sector.name : '—';
        tr.appendChild(sector);

        const status = document.createElement('td');
        status.appendChild(
            household.is_active
                ? createBadge('Actif', 'is-collected')
                : createBadge('Désactivé', 'is-cancelled')
        );
        tr.appendChild(status);

        // Actions : détail pour tous, gestion des comptes pour le super_admin
        const actions = document.createElement('td');
        actions.className = 'text-end';
        const group = document.createElement('div');
        group.className = 'mt-actions justify-content-end';

        const detailBtn = document.createElement('button');
        detailBtn.type = 'button';
        detailBtn.className = 'mt-btn is-small';
        detailBtn.textContent = 'Détail';
        detailBtn.addEventListener('click', () => showDetail(household));
        group.appendChild(detailBtn);

        if (isSuperAdmin) {
            const editBtn = document.createElement('button');
            editBtn.type = 'button';
            editBtn.className = 'mt-btn is-small';
            editBtn.textContent = 'Modifier';
            editBtn.addEventListener('click', () => openEdit(household));
            group.appendChild(editBtn);

            const toggleBtn = document.createElement('button');
            toggleBtn.type = 'button';
            toggleBtn.className = 'mt-btn is-small';
            toggleBtn.textContent = household.is_active ? 'Désactiver' : 'Réactiver';
            toggleBtn.addEventListener('click', () => toggleActive(household));
            group.appendChild(toggleBtn);
        }

        actions.appendChild(group);
        tr.appendChild(actions);

        return tr;
    }

    /* ---------------------------------------------------------------------
     * Détail : données détaillées de GET /api/admin/households/{id}
     * ------------------------------------------------------------------ */
    async function showDetail(household) {
        const body = document.createElement('div');
        body.appendChild(createText('Chargement du détail…', 'mt-hint'));

        const handle = openModal({ title: 'Ménage — ' + household.name, body: body });

        try {
            const response = await apiFetch('/api/admin/households/' + household.id);
            if (!response || !response.data) throw new Error('Réponse invalide');
            const item = response.data;

            renderDetailList(body, [
                ['Nom', item.name],
                ['E-mail', item.email],
                ['Téléphone', item.phone],
                ['Adresse', item.address_note],
                ['Secteur', item.sector ? item.sector.name + ' (' + item.sector.code + ')' : null],
                ['Statut', item.is_active ? 'Actif' : 'Désactivé'],
                // La carte utilise [latitude, longitude] ; l'API renvoie des doubles
                ['Position GPS', item.latitude === null ? null : item.latitude + ', ' + item.longitude],
                ['Signalements en attente', item.pending_reports_count],
                ['Signalements au total', item.reports_count],
                ['Dernière connexion', item.last_login_at ? formatDate(item.last_login_at) : null],
                ['Compte créé le', formatDate(item.created_at)]
            ]);
        } catch (error) {
            console.error('Détail du ménage indisponible :', error);
            renderDetailList(body, [['Détail', 'Impossible de charger ce ménage.']]);
        }

        return handle;
    }

    /* ---------------------------------------------------------------------
     * Modification (nom, téléphone) : PUT /api/admin/users/{id}
     * ------------------------------------------------------------------ */
    function openEdit(household) {
        const form = document.createElement('form');
        form.noValidate = true;

        form.appendChild(createField('Nom complet', 'name', household.name, true));
        form.appendChild(createField('Téléphone', 'phone', household.phone || '', false));

        const hint = createText(
            "Seuls le nom et le téléphone sont modifiables par l'API pour un ménage.",
            'mt-hint'
        );
        form.appendChild(hint);

        const handle = openModal({
            title: 'Modifier — ' + household.name,
            body: form,
            footer: [
                { label: 'Annuler', variant: 'secondary', onClick: h => h.close() },
                {
                    label: 'Enregistrer',
                    variant: 'primary',
                    onClick: async (modalHandle, button) => {
                        clearFormErrors(form);
                        setButtonBusy(button, true);

                        const payload = {
                            name: form.querySelector('[name="name"]').value.trim(),
                            phone: form.querySelector('[name="phone"]').value.trim() || null
                        };

                        try {
                            const response = await apiFetch('/api/admin/users/' + household.id, {
                                method: 'PUT',
                                headers: { 'Content-Type': 'application/json' },
                                body: JSON.stringify(payload)
                            });

                            if (response && response.errors) {
                                renderFormErrors(form, response.errors);
                                return;
                            }

                            if (response && response.data) {
                                toast('Ménage mis à jour.', 'success');
                                modalHandle.close();
                                table.reload();
                            }
                        } catch (error) {
                            console.error('Mise à jour impossible :', error);
                        } finally {
                            setButtonBusy(button, false);
                        }
                    }
                }
            ]
        });

        return handle;
    }

    /* ---------------------------------------------------------------------
     * Activation / désactivation avec confirmation Tabler
     * ------------------------------------------------------------------ */
    async function toggleActive(household) {
        const activate = !household.is_active;
        const confirmed = await confirmDialog({
            title: activate ? 'Réactiver ce compte ?' : 'Désactiver ce compte ?',
            message: (activate
                ? 'Le ménage pourra de nouveau se connecter.'
                : 'Le ménage ne pourra plus se connecter à l\'application.')
                + ' (' + household.name + ')',
            confirmLabel: activate ? 'Réactiver' : 'Désactiver',
            variant: activate ? 'primary' : 'danger'
        });

        if (!confirmed) return;

        try {
            const response = await apiFetch(
                '/api/admin/users/' + household.id + (activate ? '/activate' : '/deactivate'),
                { method: 'PATCH' }
            );

            if (response && response.data) {
                toast(activate ? 'Compte réactivé.' : 'Compte désactivé.', 'success');
                table.reload();
            }
        } catch (error) {
            console.error('Changement de statut impossible :', error);
        }
    }

    /* ---------------------------------------------------------------------
     * Petits constructeurs de formulaire
     * ------------------------------------------------------------------ */
    function createText(text, className) {
        const el = document.createElement('p');
        el.className = className || 'mb-0';
        el.textContent = text;
        return el;
    }

    function createField(label, name, value, required) {
        const wrapper = document.createElement('div');
        wrapper.className = 'mb-3';

        const id = 'household-field-' + name;
        const labelEl = document.createElement('label');
        labelEl.className = 'form-label';
        labelEl.setAttribute('for', id);
        labelEl.textContent = label;

        const input = document.createElement('input');
        input.type = 'text';
        input.className = 'form-control';
        input.id = id;
        input.name = name;
        input.value = value || '';
        if (required) input.required = true;

        const error = document.createElement('div');
        error.className = 'invalid-feedback d-none';
        error.dataset.errorFor = name;

        wrapper.appendChild(labelEl);
        wrapper.appendChild(input);
        wrapper.appendChild(error);
        return wrapper;
    }

    /* ---------------------------------------------------------------------
     * Tableau paginé
     * ------------------------------------------------------------------ */
    const table = createDataTable({
        tbody: '#households-body',
        pagination: '#households-pagination',
        filterForm: '#households-filters',
        states: { empty: '#households-empty', error: '#households-error' },
        columns: 6,
        filters: readUrlFilters(['search', 'sector_id']),
        load: ({ page, filters }) => {
            const params = new URLSearchParams();
            params.set('page', page);
            Object.keys(filters).forEach(key => {
                if (filters[key] !== '' && filters[key] !== null) {
                    params.set(key, filters[key]);
                }
            });
            return apiFetch('/api/admin/households?' + params.toString());
        },
        row: buildRow,
        onLoaded: response => {
            const total = response.meta ? response.meta.total : response.data.length;
            totalLabel.textContent = total + (total > 1 ? ' ménages' : ' ménage');
        }
    });

    window.householdsTable = table;
});
