/**
 * Page « Carte » du panneau d'administration (/admin/map).
 *
 * Principes :
 * - La page Blade ne contient aucune logique métier : ce script appelle uniquement
 *   /api/admin/sectors et /api/admin/map via apiFetch (public/js/api.js, session Sanctum).
 * - Aucun polling : les seuls déclencheurs sont le chargement initial, le bouton
 *   « Actualiser » et le changement de secteur (super_admin).
 * - Toutes les données affichées (popups, options, compteurs) sont insérées avec
 *   textContent ou des attributs DOM ; jamais avec innerHTML.
 * - Ordre des coordonnées :
 *     * API /api/admin/map : latitude puis longitude -> L.latLng(latitude, longitude) ;
 *     * GeoJSON boundary : [longitude, latitude] -> L.geoJSON gère cet ordre seul.
 */

(function () {
    'use strict';

    /* ---------------------------------------------------------------------
     * Constantes (couleurs et styles regroupés en haut du fichier)
     * ------------------------------------------------------------------- */

    // Couleurs des marqueurs (L.circleMarker).
    // Le vert #22C55E est volontairement plus clair et plus vif que le vert de marque
    // MyTrash (#1B5E20, variable --mytrash-green) pour bien se distinguer du thème.
    const MARKER_COLORS = {
        red: '#DC2626',      // au moins un signalement en attente
        green: '#22C55E'     // aucun signalement en attente (ce n'est PAS « ramassé »)
    };

    // Styles des polygones de secteur (contour fin + remplissage léger)
    const POLYGON_STYLE = {
        color: '#1B5E20',
        weight: 2,
        opacity: 0.9,
        fillColor: '#1B5E20',
        fillOpacity: 0.08
    };

    // Style du secteur sélectionné : vert marqué, remplissage plus soutenu
    const POLYGON_STYLE_SELECTED = {
        color: '#15803D',
        weight: 3,
        opacity: 1,
        fillColor: '#22C55E',
        fillOpacity: 0.32
    };

    // Style des autres secteurs quand un secteur est sélectionné : discret
    const POLYGON_STYLE_DIM = {
        color: '#94A3B8',
        weight: 1,
        opacity: 0.6,
        fillColor: '#94A3B8',
        fillOpacity: 0.05
    };

    // Vue par défaut si aucun polygone n'est disponible (centre approximatif de Cotonou)
    const DEFAULT_CENTER = [6.37, 2.39];
    const DEFAULT_ZOOM = 13;

    // Fond de carte OpenStreetMap (attribution obligatoire et visible)
    const OSM_TILE_URL = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    const OSM_ATTRIBUTION = '&copy; <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noopener">OpenStreetMap</a> contributors';

    // Textes des états
    const STATUS_LOADING = 'Chargement de la carte…';
    const STATUS_EMPTY = 'Aucun ménage géolocalisé à afficher.';
    const STATUS_ERROR = 'Impossible de charger la carte. Réessayez avec le bouton « Actualiser ».';

    /* ---------------------------------------------------------------------
     * Point d'entrée : attend le DOM et les scripts du layout (Tabler, api.js),
     * car ce fichier est chargé depuis le contenu de la page, avant eux.
     * ------------------------------------------------------------------- */
    document.addEventListener('DOMContentLoaded', function () {
        initAdminMap();
    });

    /**
     * Initialise la carte et charge les données initiales.
     */
    async function initAdminMap() {
        // Conteneur racine : présent uniquement sur /admin/map
        const page = document.getElementById('map-page');
        if (!page) return;

        // Le rôle vient du serveur (attribut data-role rendu par Blade, comme users.blade.php)
        const isSuperAdmin = page.dataset.role === 'super_admin';

        // Références DOM
        const mapEl = document.getElementById('admin-map');
        const statusEl = document.getElementById('map-status');
        const countEl = document.getElementById('map-count');
        const refreshBtn = document.getElementById('map-refresh-btn');
        const refreshLabel = document.getElementById('map-refresh-label');
        const sectorSelect = document.getElementById('map-sector-select');

        // État local de la page
        const state = {
            sectors: [],            // liste complète des secteurs (toutes pages confondues)
            polygons: new Map(),    // id du secteur -> couche L.GeoJSON du polygone
            markers: [],            // marqueurs L.circleMarker actuellement affichés
            selectedSectorId: null, // null = « Tous les secteurs » (ou sector_admin)
            loading: false,         // évite les clics multiples pendant un chargement
            ready: false            // passe à true après le premier chargement réussi
        };

        // Carte Leaflet : pas d'icône image par défaut (on n'utilise que des circleMarker)
        const map = L.map(mapEl, {
            center: DEFAULT_CENTER,
            zoom: DEFAULT_ZOOM
        });

        // Fond OpenStreetMap + attribution « © OpenStreetMap contributors »
        L.tileLayer(OSM_TILE_URL, {
            maxZoom: 19,
            attribution: OSM_ATTRIBUTION
        }).addTo(map);

        // Deux groupes de couches : polygones (dessous) puis marqueurs (dessus)
        const polygonLayer = L.layerGroup().addTo(map);
        const markerLayer = L.layerGroup().addTo(map);

        // Poignée de lecture seule pour les tests automatisés (inspection de l'état Leaflet)
        window.MyTrashMap = {
            map: map,
            getSectors: function () { return state.sectors; },
            getPolygons: function () { return state.polygons; },
            getMarkers: function () { return state.markers; },
            getSelectedSectorId: function () { return state.selectedSectorId; },
            isReady: function () { return state.ready === true; }
        };

        /* -----------------------------------------------------------------
         * Événements
         * ----------------------------------------------------------------- */

        // Bouton Actualiser : relance secteurs + marqueurs, sans re-cadrer la carte
        refreshBtn.addEventListener('click', function () {
            if (state.loading) return;
            loadAll(false);
        });

        // Changement de secteur (super_admin uniquement : le sélecteur n'existe pas sinon)
        if (isSuperAdmin && sectorSelect) {
            sectorSelect.addEventListener('change', function () {
                if (state.loading) return;
                state.selectedSectorId = sectorSelect.value === '' ? null : Number(sectorSelect.value);
                applyPolygonStyles();
                fitToSelection();
                loadMarkersOnly();
            });
        }

        /* -----------------------------------------------------------------
         * Fonctions d'affichage des états
         * ----------------------------------------------------------------- */

        /**
         * Affiche un message d'état (texte échappé par textContent).
         * @param {string|null} text - Texte à afficher, ou null pour masquer
         * @param {string} variant - Classe d'alerte Tabler (info, secondary, danger)
         */
        function setStatus(text, variant) {
            if (!text) {
                statusEl.className = 'alert d-none mb-3';
                statusEl.textContent = '';
                return;
            }
            statusEl.className = 'alert alert-' + (variant || 'info') + ' mb-3';
            statusEl.textContent = text;
        }

        /**
         * Active ou désactive l'état de chargement (bouton + message).
         * @param {boolean} loading - true pendant un chargement
         */
        function setLoading(loading) {
            state.loading = loading;
            refreshBtn.disabled = loading;
            if (refreshLabel) {
                refreshLabel.textContent = loading ? 'Chargement…' : 'Actualiser';
            }
            // Petite icône d'attente sur le bouton
            refreshBtn.classList.toggle('is-loading', loading);
            if (loading) {
                setStatus(STATUS_LOADING, 'info');
            }
        }

        /**
         * Met à jour le compteur « N ménages affichés ».
         * @param {number} count - Nombre de marqueurs affichés
         */
        function updateCounter(count) {
            const n = Number(count) || 0;
            const plural = n > 1 ? 's' : '';
            countEl.textContent = n + ' ménage' + plural + ' affiché' + plural;
        }

        /* -----------------------------------------------------------------
         * Appels API
         * ----------------------------------------------------------------- */

        /**
         * Charge TOUTES les pages de GET /api/admin/sectors (15 par page).
         * Boucle jusqu'à meta.last_page pour ne perdre aucun secteur.
         * @returns {Promise<Array>} Liste complète des secteurs
         * @throws {Error} si une page échoue ou si la réponse est invalide
         */
        async function fetchAllSectors() {
            const all = [];
            let page = 1;
            let lastPage = 1;

            do {
                const response = await apiFetch('/api/admin/sectors?page=' + page);
                if (!response || !Array.isArray(response.data)) {
                    throw new Error('Réponse invalide pour les secteurs (page ' + page + ')');
                }
                response.data.forEach(function (sector) {
                    all.push(sector);
                });
                lastPage = response.meta && Number(response.meta.last_page) > 0
                    ? Number(response.meta.last_page)
                    : 1;
                page += 1;
            } while (page <= lastPage);

            return all;
        }

        /**
         * Charge les marqueurs de GET /api/admin/map (éventuellement filtrés).
         * Le paramètre sector_id n'est envoyé que pour le super_admin.
         * @param {number|null} sectorId - Secteur sélectionné, ou null pour tous
         * @returns {Promise<Array>} Liste des marqueurs
         * @throws {Error} si la requête échoue ou si la réponse est invalide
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

        /* -----------------------------------------------------------------
         * Rendu : sélecteur, polygones, marqueurs, popups
         * ----------------------------------------------------------------- */

        /**
         * Reconstruit les options du sélecteur de secteur (super_admin uniquement).
         * Les secteurs sans boundary restent sélectionnables.
         */
        function renderSectorSelect() {
            if (!isSuperAdmin || !sectorSelect) return;

            // Vide le sélecteur puis remet l'option « Tous les secteurs »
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

            // Conserve le secteur sélectionné s'il existe encore
            sectorSelect.value = state.selectedSectorId === null ? '' : String(state.selectedSectorId);
        }

        /**
         * Dessine les polygones des secteurs qui ont un boundary non null.
         * L.geoJSON attend des coordonnées [longitude, latitude] et les convertit.
         */
        function drawPolygons() {
            polygonLayer.clearLayers();
            state.polygons.clear();

            state.sectors.forEach(function (sector) {
                if (!sector.boundary) return; // secteur sans boundary : aucun polygone

                try {
                    const layer = L.geoJSON(sector.boundary, {
                        style: function () { return Object.assign({}, POLYGON_STYLE); }
                    });
                    layer.addTo(polygonLayer);
                    state.polygons.set(sector.id, layer);
                } catch (error) {
                    // Boundary invalide : on n'affiche pas de polygone, sans bloquer la carte
                    console.error('Boundary invalide pour le secteur ' + sector.id + ' :', error);
                }
            });
        }

        /**
         * Applique le style des polygones selon le secteur sélectionné :
         * - « Tous » : style normal pour tous ;
         * - secteur choisi : vert marqué pour lui, style discret pour les autres.
         */
        function applyPolygonStyles() {
            const selected = state.selectedSectorId;
            state.polygons.forEach(function (layer, id) {
                let style;
                if (selected === null) {
                    style = POLYGON_STYLE;
                } else if (id === selected) {
                    style = POLYGON_STYLE_SELECTED;
                } else {
                    style = POLYGON_STYLE_DIM;
                }
                layer.setStyle(style);
            });
        }

        /**
         * Cadre la carte sur le secteur sélectionné (ou sur tous les polygones).
         * Sans boundary, la vue ne bouge pas.
         */
        function fitToSelection() {
            if (state.selectedSectorId !== null) {
                const layer = state.polygons.get(state.selectedSectorId);
                if (layer) {
                    map.fitBounds(layer.getBounds(), { padding: [20, 20] });
                }
                return;
            }

            // « Tous » (ou sector_admin) : cadrage sur l'ensemble des polygones
            const bounds = L.latLngBounds([]);
            state.polygons.forEach(function (layer) {
                bounds.extend(layer.getBounds());
            });
            if (bounds.isValid()) {
                map.fitBounds(bounds, { padding: [20, 20] });
            }
        }

        /**
         * Construit le contenu DOM de la popup d'un ménage.
         * Toutes les valeurs passent par textContent (aucune injection HTML possible).
         * @param {object} marker - Élément de GET /api/admin/map
         * @returns {HTMLElement} Contenu de la popup
         */
        function buildPopupContent(marker) {
            const wrapper = document.createElement('div');
            wrapper.className = 'household-popup';

            // Nom du ménage
            const nameEl = document.createElement('strong');
            nameEl.className = 'household-popup-name';
            nameEl.textContent = marker.name === null || marker.name === undefined ? '—' : String(marker.name);
            wrapper.appendChild(nameEl);

            // Nom du secteur
            const sectorEl = document.createElement('div');
            sectorEl.className = 'household-popup-sector';
            sectorEl.textContent = marker.sector && marker.sector.name ? String(marker.sector.name) : 'Secteur inconnu';
            wrapper.appendChild(sectorEl);

            // Statut : rouge = signalement en attente ; vert = aucun signalement en attente
            const statusLine = document.createElement('div');
            statusLine.className = 'household-popup-status';
            const pending = marker.has_pending_report === true || marker.color === 'red';
            statusLine.textContent = pending ? 'Signalement en attente' : 'Aucun signalement en attente';
            wrapper.appendChild(statusLine);

            return wrapper;
        }

        /**
         * Remplace les marqueurs affichés par la liste fournie.
         * @param {Array} markers - Éléments de GET /api/admin/map
         */
        function drawMarkers(markers) {
            markerLayer.clearLayers();
            state.markers = [];

            markers.forEach(function (item) {
                // L'API fournit latitude et longitude séparément : ordre (lat, lng) pour L.latLng
                const lat = Number(item.latitude);
                const lng = Number(item.longitude);
                if (!Number.isFinite(lat) || !Number.isFinite(lng)) return;

                const colorKey = item.color === 'red' ? 'red' : 'green';
                const marker = L.circleMarker(L.latLng(lat, lng), {
                    radius: 8,
                    color: '#FFFFFF',            // contour blanc pour détacher le point du fond
                    weight: 2,
                    opacity: 1,
                    fillColor: MARKER_COLORS[colorKey],
                    fillOpacity: 1
                });
                marker.bindPopup(buildPopupContent(item));
                marker.addTo(markerLayer);
                state.markers.push(marker);
            });
        }

        /* -----------------------------------------------------------------
         * Chargements
         * ----------------------------------------------------------------- */

        /**
         * Recharge uniquement les marqueurs (changement de secteur).
         */
        async function loadMarkersOnly() {
            setLoading(true);
            try {
                const markers = await fetchMarkers(state.selectedSectorId);
                drawMarkers(markers);
                updateCounter(markers.length);
                if (markers.length === 0) {
                    setStatus(STATUS_EMPTY, 'secondary');
                } else {
                    setStatus(null);
                }
            } catch (error) {
                console.error('Erreur de chargement des marqueurs :', error);
                drawMarkers([]);
                updateCounter(0);
                setStatus(STATUS_ERROR, 'danger');
            } finally {
                setLoading(false);
            }
        }

        /**
         * Charge (ou recharge) secteurs + marqueurs.
         * @param {boolean} initial - true au premier chargement : cadre la carte.
         *                            false (bouton Actualiser) : conserve la vue courante.
         */
        async function loadAll(initial) {
            setLoading(true);
            try {
                // 1. Tous les secteurs (boucle sur meta.last_page)
                const sectors = await fetchAllSectors();
                state.sectors = sectors;

                // Si le secteur sélectionné a disparu, revenir à « Tous »
                if (state.selectedSectorId !== null
                    && !sectors.some(function (s) { return s.id === state.selectedSectorId; })) {
                    state.selectedSectorId = null;
                }

                // 2. Sélecteur, polygones et styles
                renderSectorSelect();
                drawPolygons();
                applyPolygonStyles();
                if (initial) {
                    fitToSelection();
                }

                // 3. Marqueurs du périmètre courant
                const markers = await fetchMarkers(state.selectedSectorId);
                drawMarkers(markers);
                updateCounter(markers.length);

                if (markers.length === 0) {
                    setStatus(STATUS_EMPTY, 'secondary');
                } else {
                    setStatus(null);
                }
                state.ready = true;
            } catch (error) {
                console.error('Erreur de chargement de la carte :', error);
                drawMarkers([]);
                updateCounter(0);
                setStatus(STATUS_ERROR, 'danger');
            } finally {
                setLoading(false);
            }
        }

        // Premier chargement
        await loadAll(true);
    }
})();
