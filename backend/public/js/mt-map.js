/**
 * Module de carte MyTrash (public/js/mt-map.js) — sans framework.
 *
 * Réutilisé par la page « Carte » (public/js/admin-map.js) et par la mini-carte
 * du tableau de bord (public/js/pages/dashboard-map.js).
 *
 * Responsabilités :
 *  - création de la carte Leaflet (fond OpenStreetMap, panes dédiés) ;
 *  - tracé des secteurs et du masque sombre hors périmètre (polygone à trous) ;
 *  - marqueurs des ménages (rouge = signalement en attente, vert sinon) ;
 *  - ajustement de la vue (fitBounds) et redimensionnement (ResizeObserver).
 *
 * Ordre des coordonnées :
 *  - `boundary` de l'API est du GeoJSON : [longitude, latitude] ;
 *  - Leaflet attend [latitude, longitude] : la conversion est faite ici, une seule fois
 *    (fonction ringsFromSector), et nulle part ailleurs.
 *
 * Dépendances : Leaflet (public/vendor/leaflet/leaflet.js) et, pour les infobulles,
 * uniquement des API DOM (textContent) : aucune donnée n'est injectée en HTML.
 */

window.MtMap = (function () {
    'use strict';

    /* -------------------------------------------------------------------------
     * Constantes partagées
     * ---------------------------------------------------------------------- */

    // Fond de carte OpenStreetMap (attribution obligatoire et visible)
    const OSM_TILE_URL = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    const OSM_ATTRIBUTION = '&copy; <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noopener">OpenStreetMap</a> contributors';

    // Couleurs : identiques au reste du thème pour les marqueurs.
    // Le masque est la SEULE exception à la règle « aucune transparence » du thème :
    // il doit rester semi-transparent pour laisser lire le fond de carte.
    const COLORS = {
        mask: '#0B1F14',
        maskOpacity: 0.55,
        selectedStroke: '#14532D',
        markerRed: '#DC2626',
        markerGreen: '#22C55E',
        markerRing: '#FFFFFF'
    };

    // Vue de repli si aucun secteur n'a de contour (centre approximatif de Cotonou)
    const DEFAULT_CENTER = [6.37, 2.39];
    const DEFAULT_ZOOM = 13;

    // Anneau « monde » : couvre largement la zone visible, même très dézoomé.
    // Latitude bornée à ±85 pour rester dans les limites utiles de la projection Web Mercator.
    const WORLD_RING = [
        [-85, -180],
        [-85, 180],
        [85, 180],
        [85, -180]
    ];

    /* -------------------------------------------------------------------------
     * Conversions et géométrie
     * ---------------------------------------------------------------------- */

    /**
     * Anneau extérieur d'un secteur, converti en [latitude, longitude] pour Leaflet.
     * @param {object} sector - Élément de GET /api/admin/sectors
     * @returns {Array<Array<number>>|null} anneau fermé, ou null si le contour est absent/invalide
     */
    function ringsFromSector(sector) {
        if (!sector || !sector.boundary) return null;

        const boundary = sector.boundary;
        if (boundary.type !== 'Polygon' || !Array.isArray(boundary.coordinates)) return null;

        const ring = boundary.coordinates[0];
        if (!Array.isArray(ring) || ring.length < 4) return null;

        const latLngs = [];
        for (let i = 0; i < ring.length; i++) {
            const position = ring[i];
            if (!Array.isArray(position) || position.length < 2) return null;

            const lng = Number(position[0]);
            const lat = Number(position[1]);
            if (!Number.isFinite(lat) || !Number.isFinite(lng)) return null;

            // GeoJSON = [lng, lat] -> Leaflet = [lat, lng]
            latLngs.push([lat, lng]);
        }

        return latLngs;
    }

    /**
     * Centre approximatif d'un anneau (moyenne des sommets), utilisé pour les tests
     * et pour centrer une vue quand un contour est dégénéré.
     * @param {Array<Array<number>>} ring - anneau [lat, lng]
     * @returns {Array<number>} [lat, lng]
     */
    function ringCenter(ring) {
        let latSum = 0;
        let lngSum = 0;
        let count = 0;

        ring.forEach(function (point) {
            latSum += point[0];
            lngSum += point[1];
            count += 1;
        });

        return count === 0 ? DEFAULT_CENTER : [latSum / count, lngSum / count];
    }

    /**
     * Construit les anneaux du masque : un grand anneau « monde » puis un trou par
     * secteur. Leaflet rend ce polygone à plusieurs anneaux avec `fill-rule: evenodd`,
     * donc chaque anneau intérieur devient un trou.
     *
     * @param {Array<Array<Array<number>>>} sectorRings - anneaux [lat, lng] à percer
     * @returns {Array<Array<Array<number>>>} anneaux du polygone de masque
     */
    function buildMaskRings(sectorRings) {
        const rings = [WORLD_RING.slice()];
        sectorRings.forEach(function (ring) {
            rings.push(ring);
        });
        return rings;
    }

    /* -------------------------------------------------------------------------
     * Infobulle d'un ménage (construction DOM, aucune injection HTML)
     * ---------------------------------------------------------------------- */

    /**
     * Contenu de la popup : nom, secteur et état du signalement.
     * @param {object} item - Élément de GET /api/admin/map
     * @returns {HTMLElement}
     */
    function buildPopupContent(item) {
        const wrapper = document.createElement('div');
        wrapper.className = 'household-popup';

        const name = document.createElement('strong');
        name.className = 'household-popup-name';
        name.textContent = item.name === null || item.name === undefined ? '—' : String(item.name);
        wrapper.appendChild(name);

        const sector = document.createElement('div');
        sector.className = 'household-popup-sector';
        sector.textContent = item.sector && item.sector.name ? String(item.sector.name) : 'Secteur inconnu';
        wrapper.appendChild(sector);

        const pending = item.has_pending_report === true || item.color === 'red';
        const status = document.createElement('div');
        status.className = 'household-popup-status';
        status.textContent = pending ? 'Signalement en attente' : 'Aucun signalement en attente';
        wrapper.appendChild(status);

        return wrapper;
    }

    /* -------------------------------------------------------------------------
     * Création d'une carte
     * ---------------------------------------------------------------------- */

    /**
     * Crée une carte Leaflet complète (fond, panes, masque, contours, marqueurs).
     *
     * @param {HTMLElement} container - conteneur DOM de la carte
     * @param {object} [options]
     *   - interactive : booléen, active le déplacement/zoom (défaut true)
     *   - scrollWheelZoom : zoom à la molette (défaut = interactive)
     *   - zoomControl : affiche les boutons de zoom (défaut true)
     *   - markerRadius : rayon des marqueurs (défaut 8 ; 6 en version compacte)
     *   - padding : marge du fitBounds (défaut [24, 24])
     * @returns {object} instance de carte avec ses méthodes publiques
     */
    function create(container, options) {
        const config = Object.assign({
            interactive: true,
            scrollWheelZoom: null,
            zoomControl: true,
            markerRadius: 8,
            padding: [24, 24]
        }, options || {});

        const scrollWheelZoom = config.scrollWheelZoom === null ? config.interactive : config.scrollWheelZoom;

        // Carte : centre de repli, zoom de repli, comportements selon la configuration.
        // zoomControl est désactivé ici : le contrôle est ajouté ensuite en haut à
        // droite, pour ne pas se superposer au bloc de commandes flottantes (haut gauche).
        const map = L.map(container, {
            center: DEFAULT_CENTER,
            zoom: DEFAULT_ZOOM,
            zoomControl: false,
            dragging: config.interactive,
            scrollWheelZoom: scrollWheelZoom,
            doubleClickZoom: config.interactive,
            boxZoom: config.interactive,
            keyboard: config.interactive,
            touchZoom: config.interactive
        });

        // Boutons de zoom : en haut à droite, au-dessus des panneaux (z-index Leaflet)
        if (config.zoomControl) {
            L.control.zoom({ position: 'topright' }).addTo(map);
        }

        // Fond OpenStreetMap (attribution obligatoire)
        L.tileLayer(OSM_TILE_URL, {
            maxZoom: 19,
            attribution: OSM_ATTRIBUTION
        }).addTo(map);

        // Panes dédiés : garantit l'ordre masque < coutures < contour < marqueurs
        const maskPane = map.createPane('mtMaskPane');
        maskPane.style.zIndex = '350';
        const seamPane = map.createPane('mtSeamPane');
        seamPane.style.zIndex = '360';
        const outlinePane = map.createPane('mtOutlinePane');
        outlinePane.style.zIndex = '370';

        // Groupes de couches (vidés à chaque redessin)
        const maskLayer = L.layerGroup().addTo(map);
        const seamLayer = L.layerGroup().addTo(map);
        const outlineLayer = L.layerGroup().addTo(map);
        const markerLayer = L.layerGroup().addTo(map);

        // État courant
        const state = {
            sectors: [],
            ringsById: {},       // id secteur -> anneau [lat, lng]
            selectedId: null,    // null = tous les secteurs du périmètre
            markers: []
        };

        /* ---------------------------------------------------------------------
         * Rendu du masque et des contours
         * ------------------------------------------------------------------ */

        /**
         * (Re)dessine le masque et, s'il y a un secteur sélectionné, son contour.
         * Les trous du masque sont les secteurs du périmètre courant.
         */
        function renderMask() {
            maskLayer.clearLayers();
            seamLayer.clearLayers();
            outlineLayer.clearLayers();

            const visibleRings = state.sectors
                .map(function (sector) { return state.ringsById[sector.id]; })
                .filter(function (ring) { return Array.isArray(ring); });

            if (visibleRings.length === 0) return;

            // 1. Masque : anneau monde + un trou par secteur visible
            const mask = L.polygon(buildMaskRings(visibleRings), {
                stroke: false,
                fill: true,
                fillColor: COLORS.mask,
                fillOpacity: COLORS.maskOpacity,
                interactive: false,          // les clics traversent le masque
                pane: 'mtMaskPane'
            });
            mask.addTo(maskLayer);

            // 2. Coutures : chaque limite de secteur est redessinée à l'identique dans
            //    la couleur du masque. Deux secteurs contigus partagent leurs sommets,
            //    mais une couture d'un pixel peut apparaître à l'anticrénelage ; ce
            //    trait garantit l'absence de filet clair entre deux zones claires.
            visibleRings.forEach(function (ring) {
                L.polyline(ring, {
                    color: COLORS.mask,
                    weight: 1,
                    opacity: 1,
                    interactive: false,
                    pane: 'mtSeamPane'
                }).addTo(seamLayer);
            });

            // 3. Secteur sélectionné : contour vert plein de 3 px, par-dessus le masque
            if (state.selectedId !== null && state.ringsById[state.selectedId]) {
                L.polyline(state.ringsById[state.selectedId], {
                    color: COLORS.selectedStroke,
                    weight: 3,
                    opacity: 1,
                    interactive: false,
                    pane: 'mtOutlinePane'
                }).addTo(outlineLayer);
            }
        }

        /* ---------------------------------------------------------------------
         * Vue
         * ------------------------------------------------------------------ */

        /**
         * Cadre la carte sur le secteur sélectionné, ou sur l'ensemble des secteurs.
         * @param {boolean} [animate] - animation du déplacement
         */
        function fitView(animate) {
            let bounds = null;

            if (state.selectedId !== null && state.ringsById[state.selectedId]) {
                bounds = L.latLngBounds(state.ringsById[state.selectedId]);
            } else {
                const all = L.latLngBounds([]);
                Object.keys(state.ringsById).forEach(function (id) {
                    all.extend(L.latLngBounds(state.ringsById[id]));
                });
                bounds = all.isValid() ? all : null;
            }

            if (bounds) {
                map.fitBounds(bounds, { padding: config.padding, animate: animate === true });
            }
        }

        /**
         * Force Leaflet à recalculer la taille du conteneur (sidebar repliée,
         * redimensionnement de la fenêtre, apparition d'une modale…).
         */
        function invalidate() {
            map.invalidateSize();
        }

        /* ---------------------------------------------------------------------
         * API publique de l'instance
         * ------------------------------------------------------------------ */

        /**
         * Définit les secteurs affichés (périmètre déjà borné par l'API).
         * @param {Array} sectors - éléments de GET /api/admin/sectors
         * @param {object} [opts] - { focusId: id à sélectionner ou null, fit: booléen }
         */
        function setSectors(sectors, opts) {
            const settings = opts || {};

            state.sectors = Array.isArray(sectors) ? sectors.slice() : [];
            state.ringsById = {};

            state.sectors.forEach(function (sector) {
                const ring = ringsFromSector(sector);
                if (ring) {
                    state.ringsById[sector.id] = ring;
                }
            });

            state.selectedId = settings.focusId === undefined ? null : settings.focusId;

            renderMask();

            if (settings.fit !== false) {
                fitView(false);
            }
        }

        /**
         * Remplace les marqueurs affichés.
         * @param {Array} items - éléments de GET /api/admin/map
         */
        function setMarkers(items) {
            markerLayer.clearLayers();
            state.markers = [];

            const list = Array.isArray(items) ? items : [];

            list.forEach(function (item) {
                const lat = Number(item.latitude);
                const lng = Number(item.longitude);
                if (!Number.isFinite(lat) || !Number.isFinite(lng)) return;

                const marker = L.circleMarker(L.latLng(lat, lng), {
                    radius: config.markerRadius,
                    color: COLORS.markerRing,
                    weight: 2,
                    opacity: 1,
                    fillColor: item.color === 'red' ? COLORS.markerRed : COLORS.markerGreen,
                    fillOpacity: 1
                });

                marker.bindPopup(buildPopupContent(item));
                marker.addTo(markerLayer);
                state.markers.push(marker);
            });
        }

        /**
         * Sélectionne un secteur (ou tous) : retrace le masque et recadre la vue.
         * @param {number|null} sectorId
         * @param {boolean} [fit] - recadrer après sélection (défaut true)
         */
        function focus(sectorId, fit) {
            state.selectedId = sectorId === null || sectorId === undefined ? null : Number(sectorId);
            renderMask();
            if (fit !== false) {
                fitView(false);
            }
        }

        // ResizeObserver : la carte suit la sidebar et la fenêtre sans bande grise.
        // Un requestAnimationFrame évite d'appeler invalidateSize à chaque pixel.
        let resizeFrame = null;
        const observer = new ResizeObserver(function () {
            if (resizeFrame !== null) {
                cancelAnimationFrame(resizeFrame);
            }
            resizeFrame = requestAnimationFrame(function () {
                resizeFrame = null;
                map.invalidateSize();
            });
        });
        observer.observe(container);

        // Filet de sécurité si ResizeObserver n'est pas disponible (navigateurs anciens)
        window.addEventListener('resize', invalidate);

        return {
            map: map,
            setSectors: setSectors,
            setMarkers: setMarkers,
            focus: focus,
            fitView: fitView,
            invalidate: invalidate,
            getSelectedSectorId: function () { return state.selectedId; },
            getMarkerCount: function () { return state.markers.length; },
            getSectorRingCount: function () { return Object.keys(state.ringsById).length; },
            destroy: function () {
                observer.disconnect();
                window.removeEventListener('resize', invalidate);
                map.remove();
            }
        };
    }

    // API exposée : conversion, masque et fabrique de carte (utile aux tests unitaires)
    return {
        create: create,
        ringsFromSector: ringsFromSector,
        ringCenter: ringCenter,
        buildMaskRings: buildMaskRings,
        WORLD_RING: WORLD_RING,
        COLORS: COLORS
    };
})();
