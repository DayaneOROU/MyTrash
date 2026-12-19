/**
 * Page « Carte » (/admin/map) — consommateur du module public/js/mt-map.js.
 *
 * Ce fichier ne contient plus de logique Leaflet : il pilote l'instance créée par
 * MtMap.create() (masque hors périmètre, polygones, marqueurs, cadrage) et gère
 * les commandes flottantes ainsi que les états de chargement / d'erreur.
 *
 * Données : GET /api/admin/sectors (périmètre du rôle) et GET /api/admin/map
 * (ménages, filtrés par sector_id pour le super_admin). Aucun polling : seuls le
 * chargement initial, le bouton « Actualiser » et le changement de secteur.
 */

(function () {
    'use strict';

    // Textes des états affichés sur la carte
    const STATUS_LOADING = 'Chargement de la carte…';
    const STATUS_EMPTY = 'Aucun ménage géolocalisé à afficher.';

    document.addEventListener('DOMContentLoaded', function () {
        initMapPage();
    });

    /**
     * Initialise la carte plein cadre et les commandes flottantes.
     */
    function initMapPage() {
        const page = document.getElementById('map-page');
        if (!page) return;

        const isSuperAdmin = page.dataset.role === 'super_admin';

        // Références DOM
        const mapEl = document.getElementById('admin-map');
        const statusEl = document.getElementById('map-status');
        const errorEl = document.getElementById('map-error');
        const retryBtn = document.getElementById('map-retry');
        const countEl = document.getElementById('map-count');
        const refreshBtn = document.getElementById('map-refresh-btn');
        const refreshLabel = document.getElementById('map-refresh-label');
        const sectorSelect = document.getElementById('map-sector-select');
        const topControls = document.getElementById('map-top-controls');
        const bottomControls = document.getElementById('map-legend');
        const zoomHint = document.getElementById('map-zoom-hint');

        // État local
        const state = {
            sectors: [],
            selectedSectorId: null,
            loading: false,
            ready: false
        };

        // Instance de carte (module partagé avec la mini-carte du tableau de bord)
        const view = MtMap.create(mapEl, {
            interactive: true,
            compact: false,
            // Marge de déplacement de la carte plein cadre (35 % de chaque côté)
            boundPad: 0.35,
            // Le module prévient ici quand le mode points/pins change (mention de légende)
            onModeChange: function (mode) {
                if (zoomHint) {
                    zoomHint.classList.toggle('d-none', mode !== 'points');
                }
            }
        });

        /* ---------------------------------------------------------------------
         * Les commandes flottantes ne doivent jamais déplacer ni zoomer la carte
         * ------------------------------------------------------------------ */
        [topControls, bottomControls, errorEl].forEach(function (element) {
            if (!element) return;
            L.DomEvent.disableClickPropagation(element);
            L.DomEvent.disableScrollPropagation(element);
        });

        /* ---------------------------------------------------------------------
         * États : chargement discret, erreur avec « Réessayer »
         * ------------------------------------------------------------------ */

        /**
         * Affiche (ou masque) l'indicateur de chargement.
         * @param {boolean} loading
         */
        function setLoading(loading) {
            state.loading = loading;

            if (statusEl) {
                statusEl.classList.toggle('d-none', !loading);
                statusEl.textContent = loading ? STATUS_LOADING : '';
            }

            if (refreshBtn) {
                refreshBtn.disabled = loading;
            }
            if (refreshLabel) {
                refreshLabel.textContent = loading ? 'Chargement…' : 'Actualiser';
            }
        }

        /**
         * Affiche ou masque le bloc d'erreur (le message est fixe, sans données).
         * @param {boolean} visible
         */
        function setError(visible) {
            if (errorEl) {
                errorEl.classList.toggle('d-none', !visible);
            }
        }

        /**
         * Met à jour le compteur de ménages affichés.
         * @param {number} count
         */
        function updateCount(count) {
            if (!countEl) return;
            const n = Number(count) || 0;
            const plural = n > 1 ? 's' : '';
            countEl.textContent = n + ' ménage' + plural + ' affiché' + plural;
        }

        /* ---------------------------------------------------------------------
         * Appels API
         * ------------------------------------------------------------------ */

        /**
         * Charge TOUTES les pages de GET /api/admin/sectors (15 par page).
         * @returns {Promise<Array>} liste complète des secteurs du périmètre
         */
        async function fetchAllSectors() {
            const all = [];
            let pageNumber = 1;
            let lastPage = 1;

            do {
                const response = await apiFetch('/api/admin/sectors?page=' + pageNumber);
                if (!response || !Array.isArray(response.data)) {
                    throw new Error('Réponse invalide pour les secteurs (page ' + pageNumber + ')');
                }

                response.data.forEach(function (sector) {
                    all.push(sector);
                });

                lastPage = response.meta && Number(response.meta.last_page) > 0
                    ? Number(response.meta.last_page)
                    : 1;
                pageNumber += 1;
            } while (pageNumber <= lastPage);

            return all;
        }

        /**
         * Charge les ménages de GET /api/admin/map.
         * Le paramètre sector_id n'est envoyé que pour le super_admin ; l'API borne
         * de toute façon un sector_admin à son secteur.
         * @param {number|null} sectorId
         * @returns {Promise<Array>}
         */
        async function fetchMarkers(sectorId) {
            let url = '/api/admin/map';
            if (isSuperAdmin && sectorId !== null && sectorId !== undefined) {
                url += '?sector_id=' + encodeURIComponent(String(sectorId));
            }

            const response = await apiFetch(url);
            if (!response || !Array.isArray(response.data)) {
                throw new Error('Réponse invalide pour la carte');
            }

            return response.data;
        }

        /* ---------------------------------------------------------------------
         * Sélecteur de secteur (super_admin uniquement)
         * ------------------------------------------------------------------ */

        /**
         * Reconstruit les options du sélecteur : « Tous les secteurs » + un par secteur.
         */
        function renderSectorSelect() {
            if (!isSuperAdmin || !sectorSelect) return;

            sectorSelect.textContent = '';

            const allOption = document.createElement('option');
            allOption.value = '';
            allOption.textContent = 'Tous les secteurs';
            sectorSelect.appendChild(allOption);

            state.sectors.forEach(function (sector) {
                const option = document.createElement('option');
                option.value = String(sector.id);
                option.textContent = sector.name;
                sectorSelect.appendChild(option);
            });

            sectorSelect.value = state.selectedSectorId === null ? '' : String(state.selectedSectorId);
        }

        /* ---------------------------------------------------------------------
         * Interactions
         * ------------------------------------------------------------------ */

        if (refreshBtn) {
            refreshBtn.addEventListener('click', function () {
                if (state.loading) return;
                // Rechargement sans recadrage : la vue courante de l'utilisateur est conservée
                loadAll(false);
            });
        }

        if (retryBtn) {
            retryBtn.addEventListener('click', function () {
                if (state.loading) return;
                loadAll(!state.ready);
            });
        }

        if (isSuperAdmin && sectorSelect) {
            sectorSelect.addEventListener('change', function () {
                if (state.loading) return;
                state.selectedSectorId = sectorSelect.value === '' ? null : Number(sectorSelect.value);
                // Retrace le masque et recadre sur la nouvelle sélection
                view.focus(state.selectedSectorId);
                loadMarkersOnly();
            });
        }

        /* ---------------------------------------------------------------------
         * Chargements
         * ------------------------------------------------------------------ */

        /**
         * Recharge uniquement les marqueurs (changement de secteur).
         */
        async function loadMarkersOnly() {
            setLoading(true);
            try {
                const markers = await fetchMarkers(state.selectedSectorId);
                view.setMarkers(markers);
                updateCount(markers.length);
                setError(false);
                showEmptyState(markers.length === 0);
            } catch (error) {
                console.error('Erreur de chargement des ménages :', error);
                view.setMarkers([]);
                updateCount(0);
                setError(true);
            } finally {
                setLoading(false);
            }
        }

        /**
         * Affiche un message discret quand le périmètre ne contient aucun ménage.
         * @param {boolean} visible
         */
        function showEmptyState(visible) {
            if (!statusEl) return;
            if (visible) {
                statusEl.classList.remove('d-none');
                statusEl.textContent = STATUS_EMPTY;
            } else if (!state.loading) {
                statusEl.classList.add('d-none');
                statusEl.textContent = '';
            }
        }

        /**
         * Charge secteurs + ménages.
         * @param {boolean} fit - true pour recadrer la vue après le tracé
         */
        async function loadAll(fit) {
            setLoading(true);
            setError(false);

            try {
                const sectors = await fetchAllSectors();
                state.sectors = sectors;

                // Un secteur sélectionné qui a disparu (supprimé, hors périmètre) -> « Tous »
                if (state.selectedSectorId !== null
                    && !sectors.some(function (sector) { return sector.id === state.selectedSectorId; })) {
                    state.selectedSectorId = null;
                }

                renderSectorSelect();

                // Masque, coutures et contour du secteur sélectionné
                view.setSectors(sectors, { focusId: state.selectedSectorId, fit: fit });

                const markers = await fetchMarkers(state.selectedSectorId);
                view.setMarkers(markers);
                updateCount(markers.length);
                showEmptyState(markers.length === 0);

                state.ready = true;
            } catch (error) {
                console.error('Erreur de chargement de la carte :', error);
                view.setMarkers([]);
                updateCount(0);
                setError(true);
            } finally {
                setLoading(false);
            }
        }

        // Poignée de lecture seule pour les vérifications manuelles en console
        window.MyTrashMap = view;

        // Premier chargement (avec recadrage)
        loadAll(true);
    }
})();
