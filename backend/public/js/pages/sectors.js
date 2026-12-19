/**
 * Page Secteurs (/admin/sectors — super_admin).
 *
 * Endpoints : GET /api/admin/sectors (?page), GET /api/admin/sectors/{id},
 *             POST /api/admin/sectors, PUT /api/admin/sectors/{id},
 *             DELETE /api/admin/sectors/{id} (refusé si des comptes actifs
 *             sont rattachés : message 422 renvoyé par l'API).
 *
 * Géométrie : `boundary` est un Polygon GeoJSON ([longitude, latitude]) éditable
 * via un champ JSON, puisque l'API l'accepte en écriture. L'aperçu est affiché
 * avec Leaflet (déjà versionné pour la page Carte), en convertissant en
 * [latitude, longitude].
 */

document.addEventListener('DOMContentLoaded', function () {
    const root = document.getElementById('sectors-page');
    if (!root) return;

    const totalLabel = document.getElementById('sectors-total');

    // Fond de carte identique à la page Carte (attribution obligatoire)
    const OSM_TILE_URL = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    const OSM_ATTRIBUTION = '&copy; <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noopener">OpenStreetMap</a> contributors';

    /* ---------------------------------------------------------------------
     * Utilitaires géométrie
     * ------------------------------------------------------------------ */

    /** Anneau extérieur d'un Polygon GeoJSON, ou null. */
    function outerRing(boundary) {
        if (!boundary || boundary.type !== 'Polygon' || !Array.isArray(boundary.coordinates)) {
            return null;
        }
        const ring = boundary.coordinates[0];
        return Array.isArray(ring) ? ring : null;
    }

    /** Convertit un anneau [lng, lat] en tableau de points Leaflet [lat, lng]. */
    function toLeafletLatLngs(ring) {
        return ring.map(position => [Number(position[1]), Number(position[0])]);
    }

    /* ---------------------------------------------------------------------
     * Ligne du tableau
     * ------------------------------------------------------------------ */
    function buildRow(sector) {
        const tr = document.createElement('tr');

        const name = document.createElement('td');
        name.textContent = sector.name;
        tr.appendChild(name);

        const code = document.createElement('td');
        code.textContent = sector.code;
        tr.appendChild(code);

        const description = document.createElement('td');
        description.textContent = sector.description || '—';
        if (!sector.description) description.className = 'is-muted';
        tr.appendChild(description);

        const users = document.createElement('td');
        users.className = 'is-num';
        users.textContent = String(sector.users_count || 0);
        tr.appendChild(users);

        const reports = document.createElement('td');
        reports.className = 'is-num';
        reports.textContent = String(sector.reports_count || 0);
        tr.appendChild(reports);

        const ring = outerRing(sector.boundary);
        const vertices = document.createElement('td');
        vertices.className = 'is-num';
        vertices.textContent = ring ? String(ring.length) : '—';
        tr.appendChild(vertices);

        const actions = document.createElement('td');
        actions.className = 'text-end';
        const group = document.createElement('div');
        group.className = 'mt-actions justify-content-end';

        const detailBtn = document.createElement('button');
        detailBtn.type = 'button';
        detailBtn.className = 'mt-btn is-small';
        detailBtn.textContent = 'Détail';
        detailBtn.addEventListener('click', () => showDetail(sector));
        group.appendChild(detailBtn);

        const editBtn = document.createElement('button');
        editBtn.type = 'button';
        editBtn.className = 'mt-btn is-small';
        editBtn.textContent = 'Modifier';
        editBtn.addEventListener('click', () => openForm(sector));
        group.appendChild(editBtn);

        const deleteBtn = document.createElement('button');
        deleteBtn.type = 'button';
        deleteBtn.className = 'mt-btn is-small is-danger';
        deleteBtn.textContent = 'Supprimer';
        deleteBtn.addEventListener('click', () => remove(sector));
        group.appendChild(deleteBtn);

        actions.appendChild(group);
        tr.appendChild(actions);

        return tr;
    }

    /* ---------------------------------------------------------------------
     * Détail + mini-carte Leaflet
     * ------------------------------------------------------------------ */
    // Instance Leaflet de la modale de détail (détruite à la fermeture)
    let modalMap = null;

    function showDetail(sector) {
        const body = document.createElement('div');
        const ring = outerRing(sector.boundary);

        renderDetailList(body, [
            ['Identifiant', '#' + sector.id],
            ['Nom', sector.name],
            ['Code', sector.code],
            ['Description', sector.description],
            ['Comptes rattachés', sector.users_count],
            ['Signalements', sector.reports_count],
            ['Points du contour', ring ? ring.length : null],
            ['Créé le', formatDate(sector.created_at)]
        ]);

        // Mini-carte : uniquement si un contour existe
        if (ring && ring.length >= 4) {
            const mapWrapper = document.createElement('div');
            mapWrapper.className = 'mt-3';
            const mapEl = document.createElement('div');
            mapEl.className = 'mt-mini-map';
            mapWrapper.appendChild(mapEl);
            body.appendChild(mapWrapper);

            const handle = openModal({
                title: 'Secteur — ' + sector.name,
                size: 'lg',
                body: body,
                footer: [{ label: 'Fermer', variant: 'secondary', onClick: h => h.close() }],
                onClose: () => {
                    if (modalMap) {
                        modalMap.remove();
                        modalMap = null;
                    }
                }
            });

            // La carte ne peut être dimensionnée qu'une fois la modale visible
            setTimeout(() => {
                modalMap = L.map(mapEl, { zoomControl: true, scrollWheelZoom: false });
                L.tileLayer(OSM_TILE_URL, { maxZoom: 19, attribution: OSM_ATTRIBUTION }).addTo(modalMap);

                const polygon = L.polygon(toLeafletLatLngs(ring), {
                    color: '#14532D',
                    weight: 2,
                    fillColor: '#16A34A',
                    fillOpacity: 0.05
                }).addTo(modalMap);

                modalMap.fitBounds(polygon.getBounds(), { padding: [12, 12] });
                modalMap.invalidateSize();
            }, 220);

            return handle;
        }

        return openModal({
            title: 'Secteur — ' + sector.name,
            body: body,
            footer: [{ label: 'Fermer', variant: 'secondary', onClick: h => h.close() }]
        });
    }

    /* ---------------------------------------------------------------------
     * Création / modification (erreurs 422 par champ via renderFormErrors)
     * ------------------------------------------------------------------ */
    function openForm(sector) {
        const isEdit = Boolean(sector);
        const form = document.createElement('form');
        form.noValidate = true;

        form.appendChild(createField('Nom', 'name', sector ? sector.name : '', true, 'text'));
        form.appendChild(createField('Code', 'code', sector ? sector.code : '', true, 'text'));
        form.appendChild(createField('Description', 'description', sector ? sector.description || '' : '', false, 'text'));

        // Périmètre GeoJSON : éditable car l'API l'accepte en écriture
        const boundaryWrapper = document.createElement('div');
        boundaryWrapper.className = 'mb-2';
        const boundaryLabel = document.createElement('label');
        boundaryLabel.className = 'form-label';
        boundaryLabel.setAttribute('for', 'sector-boundary');
        boundaryLabel.textContent = 'Périmètre GeoJSON (Polygon, [longitude, latitude])';
        const boundaryInput = document.createElement('textarea');
        boundaryInput.className = 'form-control';
        boundaryInput.id = 'sector-boundary';
        boundaryInput.name = 'boundary';
        boundaryInput.rows = 6;
        boundaryInput.placeholder = '{"type":"Polygon","coordinates":[[[2.36,6.35],[2.37,6.35],[2.37,6.36],[2.36,6.35]]]}';
        boundaryInput.value = sector && sector.boundary ? JSON.stringify(sector.boundary) : '';
        const boundaryError = document.createElement('div');
        boundaryError.className = 'invalid-feedback d-none';
        boundaryError.dataset.errorFor = 'boundary';
        const boundaryHint = document.createElement('p');
        boundaryHint.className = 'mt-hint mt-1 mb-0';
        boundaryHint.textContent = 'Laisser vide pour créer un secteur sans contour.';
        boundaryWrapper.appendChild(boundaryLabel);
        boundaryWrapper.appendChild(boundaryInput);
        boundaryWrapper.appendChild(boundaryError);
        boundaryWrapper.appendChild(boundaryHint);
        form.appendChild(boundaryWrapper);

        openModal({
            title: isEdit ? 'Modifier — ' + sector.name : 'Nouveau secteur',
            size: 'lg',
            body: form,
            footer: [
                { label: 'Annuler', variant: 'secondary', onClick: handle => handle.close() },
                {
                    label: isEdit ? 'Enregistrer' : 'Créer le secteur',
                    variant: 'primary',
                    onClick: async (modalHandle, button) => {
                        clearFormErrors(form);
                        setButtonBusy(button, true);

                        const payload = {
                            name: form.querySelector('[name="name"]').value.trim(),
                            code: form.querySelector('[name="code"]').value.trim().toUpperCase(),
                            description: form.querySelector('[name="description"]').value.trim() || null
                        };

                        // Le périmètre n'est envoyé que s'il est renseigné
                        const rawBoundary = boundaryInput.value.trim();
                        if (rawBoundary !== '') {
                            try {
                                payload.boundary = JSON.parse(rawBoundary);
                            } catch (error) {
                                boundaryError.textContent = 'JSON invalide : attendu un objet GeoJSON Polygon.';
                                boundaryError.classList.remove('d-none');
                                setButtonBusy(button, false);
                                return;
                            }
                        } else if (isEdit) {
                            payload.boundary = null;
                        }

                        try {
                            const response = await apiFetch(
                                isEdit ? '/api/admin/sectors/' + sector.id : '/api/admin/sectors',
                                {
                                    method: isEdit ? 'PUT' : 'POST',
                                    headers: { 'Content-Type': 'application/json' },
                                    body: JSON.stringify(payload)
                                }
                            );

                            if (response && response.errors) {
                                renderFormErrors(form, response.errors);
                                return;
                            }

                            if (response && response.data) {
                                toast(isEdit ? 'Secteur mis à jour.' : 'Secteur créé.', 'success');
                                modalHandle.close();
                                table.reload();
                            }
                        } catch (error) {
                            console.error('Enregistrement impossible :', error);
                        } finally {
                            setButtonBusy(button, false);
                        }
                    }
                }
            ]
        });
    }

    /* ---------------------------------------------------------------------
     * Suppression logique (confirmation + message 422 de l'API si refus)
     * ------------------------------------------------------------------ */
    async function remove(sector) {
        const confirmed = await confirmDialog({
            title: 'Supprimer ce secteur ?',
            message: 'Le secteur ' + sector.name + ' sera archivé. La suppression est refusée '
                + 'si des comptes actifs y sont rattachés.',
            confirmLabel: 'Supprimer',
            variant: 'danger'
        });

        if (!confirmed) return;

        try {
            const response = await apiFetch('/api/admin/sectors/' + sector.id, { method: 'DELETE' });

            // apiFetch renvoie { errors, message } pour un 422 : on affiche le message
            if (response && response.errors) {
                toast(response.message || 'Suppression impossible.', 'warning');
                return;
            }

            if (response && response.message) {
                toast('Secteur supprimé.', 'success');
                table.reload();
            }
        } catch (error) {
            console.error('Suppression impossible :', error);
        }
    }

    /* ---------------------------------------------------------------------
     * Champ de formulaire simple avec bloc d'erreur
     * ------------------------------------------------------------------ */
    function createField(label, name, value, required, type) {
        const wrapper = document.createElement('div');
        wrapper.className = 'mb-3';

        const id = 'sector-field-' + name;
        const labelEl = document.createElement('label');
        labelEl.className = 'form-label';
        labelEl.setAttribute('for', id);
        labelEl.textContent = label;

        const input = document.createElement('input');
        input.type = type || 'text';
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
     * Tableau (pas de filtre : l'API n'en expose aucun sur les secteurs)
     * ------------------------------------------------------------------ */
    const table = createDataTable({
        tbody: '#sectors-body',
        pagination: '#sectors-pagination',
        states: { empty: '#sectors-empty', error: '#sectors-error' },
        columns: 7,
        load: ({ page }) => apiFetch('/api/admin/sectors?page=' + page),
        row: buildRow,
        onLoaded: response => {
            const total = response.meta ? response.meta.total : response.data.length;
            totalLabel.textContent = total + (total > 1 ? ' secteurs' : ' secteur');
        }
    });

    // Bouton de création dans l'en-tête
    const createBtn = document.getElementById('sectors-create');
    if (createBtn) {
        createBtn.addEventListener('click', () => openForm(null));
    }

    window.sectorsTable = table;
});
