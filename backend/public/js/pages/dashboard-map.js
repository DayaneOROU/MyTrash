/**
 * Mini-carte du tableau de bord (public/js/pages/dashboard-map.js).
 *
 * Même rendu que la page Carte (module public/js/mt-map.js) en version compacte :
 * masque hors périmètre, polygones des secteurs et marqueurs des ménages.
 *   - super_admin : tous les secteurs (aucun trou supplémentaire) ;
 *   - sector_admin : GET /api/admin/sectors ne renvoie que son secteur, qui devient
 *     donc le seul trou du masque.
 *
 * Rafraîchissement : événement « mytrash:refresh » émis par le bouton Actualiser
 * de la barre du haut (aucun rechargement de page, aucun polling).
 */

(function () {
    'use strict';

    document.addEventListener('DOMContentLoaded', function () {
        initDashboardMap();
    });

    /**
     * Crée la mini-carte et branche son rafraîchissement.
     */
    function initDashboardMap() {
        const container = document.getElementById('dashboard-map');
        if (!container) return;

        const statusEl = document.getElementById('dashboard-map-status');
        const mapEl = container;

        // Version compacte : marqueurs plus petits, molette inactive pour ne pas
        // bloquer le défilement de la page pendant la lecture du tableau de bord.
        const view = MtMap.create(mapEl, {
            interactive: true,
            scrollWheelZoom: false,
            zoomControl: false,
            compact: true,
            // Marge de déplacement plus serrée sur la mini-carte (15 %)
            boundPad: 0.15,
            padding: [12, 12]
        });

        let loading = false;

        /**
         * Met à jour le message d'état affiché sous la carte.
         * @param {string|null} text - null masque l'indicateur
         */
        function setStatus(text) {
            if (!statusEl) return;

            if (!text) {
                statusEl.classList.add('d-none');
                statusEl.textContent = '';
                return;
            }

            statusEl.classList.remove('d-none');
            statusEl.textContent = text;
        }

        /**
         * Charge TOUTES les pages de GET /api/admin/sectors (périmètre du rôle).
         * @returns {Promise<Array>}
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
         * Charge les ménages géolocalisés du périmètre.
         * @returns {Promise<Array>}
         */
        async function fetchMarkers() {
            const response = await apiFetch('/api/admin/map');
            if (!response || !Array.isArray(response.data)) {
                throw new Error('Réponse invalide pour la carte');
            }

            return response.data;
        }

        /**
         * Charge (ou recharge) secteurs et marqueurs.
         * @param {boolean} fit - true pour recadrer la vue
         */
        async function load(fit) {
            if (loading) return;
            loading = true;
            setStatus('Chargement de la carte…');

            try {
                const sectors = await fetchAllSectors();
                view.setSectors(sectors, { focusId: null, fit: fit });

                const markers = await fetchMarkers();
                view.setMarkers(markers);

                if (markers.length === 0) {
                    setStatus('Aucun ménage géolocalisé.');
                } else {
                    setStatus(null);
                }

                // La carte vient d'être rendue dans un panneau : on force le recalcul
                view.invalidate();
            } catch (error) {
                console.error('Mini-carte : chargement impossible', error);
                setStatus('Carte indisponible.');
            } finally {
                loading = false;
            }
        }

        // Rafraîchissement demandé par la barre du haut (bouton « Actualiser »)
        document.addEventListener('mytrash:refresh', function () {
            load(false);
        });

        // Poignée de lecture seule pour les vérifications manuelles en console
        window.MyTrashDashboardMap = view;

        load(true);
    }
})();
