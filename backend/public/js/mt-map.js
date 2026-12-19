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
        markerGreen: '#16A34A',
        markerRing: '#FFFFFF'
    };

    // Seuil de bascule des marqueurs : en dessous, un point ; à partir de ce zoom, un pin.
    // C'est le SEUL endroit où la valeur se change (exposée en MtMap.PIN_MIN_ZOOM).
    const PIN_MIN_ZOOM = 15;

    // Géométrie du pin dans son viewBox SVG : la POINTE est le point le plus bas (tipY).
    const PIN_VIEW = { w: 32, h: 42, tipY: 41 };

    // Tailles rendues : page Carte (normal) et mini-carte du tableau de bord (compact).
    const MARKER_SIZES = {
        normal: { dot: 8, pin: { w: 32, h: 42 } },
        compact: { dot: 6, pin: { w: 24, h: 32 } }
    };

    // Vue de repli si aucun secteur n'a de contour (centre approximatif de Cotonou)
    const DEFAULT_CENTER = [6.37, 2.39];
    const DEFAULT_ZOOM = 13;

    // Zoom maximal : limite des tuiles OpenStreetMap (évite les tuiles grises)
    const MAX_ZOOM = 19;

    // Repli utilisé quand le périmètre est vide : emprise approximative de Cotonou
    const FALLBACK_BOX = { south: 6.345, west: 2.365, north: 6.400, east: 2.450 };

    // Marge par défaut des bornes de déplacement (35 % de chaque côté)
    const DEFAULT_BOUND_PAD = 0.35;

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

    /**
     * Limites élargies d'un ensemble d'anneaux — fonction PURE (aucun accès au DOM
     * ni à Leaflet), donc testable en Node.
     *
     * La marge est proportionnelle : chaque côté est éloigné de `pad` fois la
     * largeur (respectivement la hauteur) du périmètre. Un périmètre vide renvoie
     * l'emprise de repli de Cotonou, élargie de la même façon.
     *
     * @param {Array<Array<Array<number>>>} rings - anneaux [lat, lng]
     * @param {number} [pad] - marge relative (défaut 0,35)
     * @returns {{south: number, west: number, north: number, east: number}}
     */
    function computeBounds(rings, pad) {
        const margin = typeof pad === 'number' && pad >= 0 ? pad : DEFAULT_BOUND_PAD;

        let south = Infinity;
        let west = Infinity;
        let north = -Infinity;
        let east = -Infinity;
        let points = 0;

        (Array.isArray(rings) ? rings : []).forEach(function (ring) {
            if (!Array.isArray(ring)) return;

            ring.forEach(function (point) {
                if (!Array.isArray(point) || point.length < 2) return;

                const lat = Number(point[0]);
                const lng = Number(point[1]);
                if (!Number.isFinite(lat) || !Number.isFinite(lng)) return;

                south = Math.min(south, lat);
                north = Math.max(north, lat);
                west = Math.min(west, lng);
                east = Math.max(east, lng);
                points += 1;
            });
        });

        // Périmètre vide (ou contours illisibles) : repli sur Cotonou, sans erreur
        if (points === 0) {
            south = FALLBACK_BOX.south;
            west = FALLBACK_BOX.west;
            north = FALLBACK_BOX.north;
            east = FALLBACK_BOX.east;
        }

        const padLat = (north - south) * margin;
        const padLng = (east - west) * margin;

        return {
            south: south - padLat,
            west: west - padLng,
            north: north + padLat,
            east: east + padLng
        };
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
     * Mode de rendu des marqueurs (points / pins)
     * ---------------------------------------------------------------------- */

    /**
     * Mode de rendu correspondant à un niveau de zoom.
     * @param {number} zoom - zoom Leaflet courant
     * @returns {string} 'pins' à partir de PIN_MIN_ZOOM, 'points' en dessous
     */
    function markerMode(zoom) {
        return Number(zoom) >= PIN_MIN_ZOOM ? 'pins' : 'points';
    }

    /**
     * Transition de mode : renvoie le nouveau mode, ou null si rien ne change.
     * C'est ce test qui évite de repositionner les icônes à chaque zoomend.
     * @param {string|null} currentMode - mode actuellement appliqué
     * @param {number} zoom - nouveau zoom
     * @returns {string|null} mode à appliquer, ou null
     */
    function modeTransition(currentMode, zoom) {
        const next = markerMode(zoom);
        return next === currentMode ? null : next;
    }

    /**
     * SVG statique du pin (goutte pointe en bas). Aucune donnée utilisateur n'y entre :
     * seules la couleur (constante du thème) et la taille sont paramétrées.
     * @param {string} color - couleur de remplissage du pin
     * @param {{w: number, h: number}} size - taille rendue
     * @returns {string} balise SVG
     */
    function buildPinSvg(color, size) {
        return '<svg xmlns="http://www.w3.org/2000/svg" width="' + size.w + '" height="' + size.h + '"'
            + ' viewBox="0 0 ' + PIN_VIEW.w + ' ' + PIN_VIEW.h + '" aria-hidden="true" focusable="false">'
            // Goutte : pointe en bas (16, 41), tête circulaire centrée sur (16, 16)
            + '<path d="M16 41 C12 33 2.5 27 2.5 16 A13.5 13.5 0 0 1 29.5 16 C29.5 27 20 33 16 41 Z"'
            + ' fill="' + color + '" stroke="#FFFFFF" stroke-width="2" stroke-linejoin="round"/>'
            // Pastille blanche au centre de la tête
            + '<circle cx="16" cy="16" r="8.5" fill="#FFFFFF"/>'
            // Poubelle dessinée au trait, dans la couleur du pin
            + '<g fill="none" stroke="' + color + '" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">'
            + '<path d="M11.4 13.2h9.2"/>'
            + '<path d="M13.8 13.2v-1.2a1 1 0 0 1 1-1h2.4a1 1 0 0 1 1 1v1.2"/>'
            + '<path d="M12.6 13.4l0.5 6.4a1.6 1.6 0 0 0 1.6 1.5h2.6a1.6 1.6 0 0 0 1.6-1.5l0.5-6.4"/>'
            + '<path d="M15 15.6v3.4"/>'
            + '<path d="M17 15.6v3.4"/>'
            + '</g></svg>';
    }

    /**
     * Ancrage du pin : la POINTE doit tomber sur la position du ménage.
     * La pointe est à tipY dans un viewBox de hauteur PIN_VIEW.h : on reporte ce
     * rapport sur la hauteur réellement rendue.
     * @param {number} width - largeur rendue
     * @param {number} height - hauteur rendue
     * @returns {Array<number>} [x, y] de l'ancre, en pixels depuis le coin haut-gauche
     */
    function pinAnchorFor(width, height) {
        return [width / 2, height * (PIN_VIEW.tipY / PIN_VIEW.h)];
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
     *   - compact : marqueurs réduits pour la mini-carte (défaut false)
     *   - onModeChange : callback appelé quand le mode points/pins change
     *   - boundPad : marge des bornes de déplacement (défaut 0,35 ; 0,15 en mini-carte)
     *   - padding : marge du fitBounds (défaut [24, 24])
     * @returns {object} instance de carte avec ses méthodes publiques
     */
    function create(container, options) {
        const config = Object.assign({
            interactive: true,
            scrollWheelZoom: null,
            zoomControl: true,
            compact: false,
            onModeChange: null,
            boundPad: DEFAULT_BOUND_PAD,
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
            // Bornes posées par recomputeBounds() après chargement des secteurs
            maxBoundsViscosity: 1.0,
            dragging: config.interactive,
            scrollWheelZoom: scrollWheelZoom,
            doubleClickZoom: config.interactive,
            boxZoom: config.interactive,
            keyboard: config.interactive,
            touchZoom: config.interactive,
            // Zoom maximal = limite des tuiles OpenStreetMap
            maxZoom: MAX_ZOOM
        });

        // Boutons de zoom : en haut à droite, au-dessus des panneaux (z-index Leaflet)
        if (config.zoomControl) {
            L.control.zoom({ position: 'topright' }).addTo(map);
        }

        // Fond OpenStreetMap (attribution obligatoire). maxNativeZoom = 19 : au-delà
        // (carte ou couche), Leaflet agrandit la tuile au lieu d'en demander une vide.
        L.tileLayer(OSM_TILE_URL, {
            maxZoom: MAX_ZOOM,
            maxNativeZoom: MAX_ZOOM,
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

        /* ---------------------------------------------------------------------
         * Icônes de marqueurs : créées UNE SEULE FOIS par carte (2 couleurs x 2 modes)
         * ------------------------------------------------------------------ */

        // Tailles retenues pour cette instance (compact = mini-carte du dashboard)
        const sizes = config.compact ? MARKER_SIZES.compact : MARKER_SIZES.normal;

        /**
         * Icône « point » : petit cercle plein avec liseré blanc (aucun fond Leaflet).
         * @param {string} color
         * @returns {object} L.DivIcon
         */
        function dotIcon(color) {
            const px = sizes.dot;

            return L.divIcon({
                className: 'mt-marker-icon',
                iconSize: [px, px],
                // Ancrage au centre du point
                iconAnchor: [px / 2, px / 2],
                popupAnchor: [0, -(px / 2) - 2],
                html: '<span class="mt-marker-dot" style="width:' + px + 'px;height:' + px
                    + 'px;background-color:' + color + '"></span>'
            });
        }

        /**
         * Icône « pin » : goutte SVG pointant vers le bas.
         * @param {string} color
         * @returns {object} L.DivIcon
         */
        function pinIcon(color) {
            const { w, h } = sizes.pin;

            return L.divIcon({
                className: 'mt-marker-icon',
                iconSize: [w, h],
                // Ancrage sur la POINTE du pin (bas, centre)
                iconAnchor: pinAnchorFor(w, h),
                popupAnchor: [0, -h + 6],
                html: buildPinSvg(color, sizes.pin)
            });
        }

        const icons = {
            points: { red: dotIcon(COLORS.markerRed), green: dotIcon(COLORS.markerGreen) },
            pins: { red: pinIcon(COLORS.markerRed), green: pinIcon(COLORS.markerGreen) }
        };

        // État courant
        const state = {
            sectors: [],
            ringsById: {},       // id secteur -> anneau [lat, lng]
            selectedId: null,    // null = tous les secteurs du périmètre
            markers: [],         // marqueurs L.marker actuellement affichés
            mode: null           // 'points' | 'pins' (mémoire du mode courant)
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

            // Ordre imposé : bornes calculées APRÈS le chargement des secteurs et
            // AVANT le premier fitBounds (sinon le cadrage peut sortir du périmètre).
            recomputeBounds();

            if (settings.fit !== false) {
                fitView(false);
            }
        }

        /**
         * Recalcule maxBounds et minZoom à partir de TOUS les secteurs chargés
         * (indépendamment du secteur sélectionné dans le sélecteur).
         *
         * minZoom = zoom auquel le périmètre élargi tient entièrement dans le
         * conteneur (map.getBoundsZoom), donc : au dézoom maximal on voit tout le
         * périmètre avec sa marge, jamais de bande grise. Il est plafonné à
         * PIN_MIN_ZOOM - 1 pour qu'il reste toujours possible de voir les points.
         */
        function recomputeBounds() {
            // Conteneur non mesuré (carte cachée ou pas encore dans le flux) :
            // getBoundsZoom renverrait une valeur fausse.
            if (!container.clientWidth || !container.clientHeight) return;

            const rings = Object.keys(state.ringsById).map(function (id) {
                return state.ringsById[id];
            });

            const box = computeBounds(rings, config.boundPad);
            const bounds = L.latLngBounds([box.south, box.west], [box.north, box.east]);

            // Déplacement rigide : impossible de sortir des bornes (viscosité 1.0)
            map.setMaxBounds(bounds);

            // Zoom minimal : le périmètre élargi doit tenir dans le conteneur
            const fitZoom = map.getBoundsZoom(bounds, false);
            const minZoom = Math.min(fitZoom, PIN_MIN_ZOOM - 1);

            map.setMinZoom(minZoom);

            // Si le zoom courant est devenu inférieur au minimum, on le remonte
            if (map.getZoom() < minZoom) {
                map.setZoom(minZoom);
            }
        }

        /**
         * Remplace les marqueurs affichés.
         * @param {Array} items - éléments de GET /api/admin/map
         */
        function setMarkers(items) {
            markerLayer.clearLayers();
            state.markers = [];

            // Applique d'emblée le mode correspondant au zoom courant : après un
            // chargement ou un rafraîchissement, aucune bascule n'est nécessaire.
            state.mode = markerMode(map.getZoom());

            const list = Array.isArray(items) ? items : [];

            list.forEach(function (item) {
                const lat = Number(item.latitude);
                const lng = Number(item.longitude);
                if (!Number.isFinite(lat) || !Number.isFinite(lng)) return;

                const colorKey = item.color === 'red' ? 'red' : 'green';

                // L.marker + divIcon dans les DEUX modes : setIcon() suffit pour
                // basculer d'un point à un pin sans recréer les marqueurs.
                const marker = L.marker(L.latLng(lat, lng), {
                    icon: icons[state.mode][colorKey],
                    // Les points/pins rouges (signalement en attente) passent au-dessus
                    zIndexOffset: colorKey === 'red' ? 1000 : 0,
                    riseOnHover: true,
                    keyboard: false
                });

                // Couleur mémorisée sur le marqueur pour les changements de mode
                marker._mtColor = colorKey;

                // Même popup qu'avant : contenu construit en DOM (textContent)
                marker.bindPopup(buildPopupContent(item));
                marker.addTo(markerLayer);
                state.markers.push(marker);
            });

            // Prévient le consommateur (légende de la page Carte)
            if (typeof config.onModeChange === 'function') {
                config.onModeChange(state.mode);
            }
        }

        /**
         * Bascule les marqueurs existants si le mode a changé (points <-> pins).
         * Ne fait rien pendant un simple zoom dans le même mode.
         * @returns {boolean} true si les icônes ont été remplacées
         */
        function applyMarkerMode() {
            const next = modeTransition(state.mode, map.getZoom());

            // Mode inchangé : aucun travail, aucun setIcon
            if (next === null) return false;

            state.mode = next;
            state.markers.forEach(function (marker) {
                marker.setIcon(icons[next][marker._mtColor]);
            });

            if (typeof config.onModeChange === 'function') {
                config.onModeChange(next);
            }

            return true;
        }

        /**
         * Sélectionne un secteur (ou tous) : retrace le masque et recadre la vue.
         * @param {number|null} sectorId
         * @param {boolean} [fit] - recadrer après sélection (défaut true)
         */
        function focus(sectorId, fit) {
            state.selectedId = sectorId === null || sectorId === undefined ? null : Number(sectorId);
            renderMask();

            // Le périmètre ne change pas, mais le fitBounds doit rester dans les bornes
            recomputeBounds();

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
                // La taille a changé : minZoom doit être recalculé APRÈS invalidateSize
                recomputeBounds();
            });
        });
        observer.observe(container);

        // Filet de sécurité si ResizeObserver n'est pas disponible (navigateurs anciens)
        window.addEventListener('resize', invalidate);

        // Bascule points <-> pins : applyMarkerMode() ne fait rien si le mode n'a pas changé
        map.on('zoomend', applyMarkerMode);

        return {
            map: map,
            setSectors: setSectors,
            setMarkers: setMarkers,
            focus: focus,
            fitView: fitView,
            invalidate: invalidate,
            applyMarkerMode: applyMarkerMode,
            getSelectedSectorId: function () { return state.selectedId; },
            getMarkerMode: function () { return state.mode; },
            getMinZoom: function () { return map.getMinZoom(); },
            getMaxBounds: function () { return map.getMaxBounds(); },
            recomputeBounds: recomputeBounds,
            getMarkerCount: function () { return state.markers.length; },
            getSectorRingCount: function () { return Object.keys(state.ringsById).length; },
            destroy: function () {
                observer.disconnect();
                window.removeEventListener('resize', invalidate);
                map.remove();
            }
        };
    }

    // API exposée : conversion, masque, modes de marqueurs et fabrique de carte
    // (les fonctions pures servent aussi aux tests unitaires Node).
    return {
        create: create,
        ringsFromSector: ringsFromSector,
        ringCenter: ringCenter,
        buildMaskRings: buildMaskRings,
        computeBounds: computeBounds,
        markerMode: markerMode,
        modeTransition: modeTransition,
        buildPinSvg: buildPinSvg,
        pinAnchorFor: pinAnchorFor,
        WORLD_RING: WORLD_RING,
        PIN_MIN_ZOOM: PIN_MIN_ZOOM,
        PIN_VIEW: PIN_VIEW,
        MARKER_SIZES: MARKER_SIZES,
        MAX_ZOOM: MAX_ZOOM,
        DEFAULT_BOUND_PAD: DEFAULT_BOUND_PAD,
        COLORS: COLORS
    };
})();
