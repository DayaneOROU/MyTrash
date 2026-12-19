/**
 * Graphique « Signalements par jour » du tableau de bord (sans bibliothèque).
 *
 * Source : GET /api/admin/reports/series?days=7|30 (série continue, un point par jour).
 * Le SVG est construit à la taille réelle du conteneur (1 unité = 1 px) pour que les
 * textes restent à 13 px : pas de viewBox mise à l'échelle qui rétrécirait les libellés.
 *
 * Aplats opaques uniquement : barres #14532D, jour courant #16A34A, grille #E3E8E3.
 * Toutes les valeurs écrites à l'écran passent par textContent.
 */

(function () {
    'use strict';

    // Hauteur fixe du graphique (px) et marges internes réservées aux libellés
    const CHART_HEIGHT = 180;
    const PADDING = { top: 14, right: 8, bottom: 26, left: 8 };

    // Couleurs (aplats opaques)
    const COLOR_BAR = '#14532D';
    const COLOR_BAR_TODAY = '#16A34A';
    const COLOR_GRID = '#E3E8E3';
    const COLOR_LABEL = '#6B7280';

    /**
     * Géométrie des barres — fonction PURE (aucun accès au DOM), donc testable en Node.
     * Le maximum vaut au moins 1 : une série entièrement nulle ne provoque aucune
     * division par zéro (toutes les hauteurs valent alors 0).
     *
     * @param {Array<{total: number}>} series - points de la série
     * @param {number} plotHeight - hauteur utile du tracé en px
     * @returns {{maxTotal: number, sum: number, bars: Array<{total: number, height: number}>}}
     */
    function computeBars(series, plotHeight) {
        const totals = (Array.isArray(series) ? series : []).map(function (point) {
            return Number(point.total) || 0;
        });

        const sum = totals.reduce(function (acc, value) { return acc + value; }, 0);
        const maxTotal = Math.max.apply(null, totals.concat([1]));

        return {
            maxTotal: maxTotal,
            sum: sum,
            bars: totals.map(function (total) {
                return { total: total, height: (total / maxTotal) * plotHeight };
            })
        };
    }

    // API exposée pour les tests unitaires (géométrie pure)
    window.MtChart = {
        computeBars: computeBars,
        COLOR_BAR: COLOR_BAR,
        COLOR_BAR_TODAY: COLOR_BAR_TODAY,
        CHART_HEIGHT: CHART_HEIGHT
    };

    document.addEventListener('DOMContentLoaded', function () {
        initDashboardChart();
    });

    /**
     * Branche le graphique : chargement initial, bascule 7/30 jours, rafraîchissement.
     */
    function initDashboardChart() {
        const container = document.getElementById('dashboard-chart');
        if (!container) return;

        const statusEl = document.getElementById('dashboard-chart-status');
        const errorEl = document.getElementById('dashboard-chart-error');
        const retryBtn = document.getElementById('dashboard-chart-retry');
        const toggleButtons = Array.prototype.slice.call(
            document.querySelectorAll('.mt-chart-toggle-btn')
        );

        const state = {
            days: 7,
            series: [],
            loading: false
        };

        /**
         * Affiche un message d'état sous le graphique (texte échappé).
         * @param {string|null} text
         */
        function setStatus(text) {
            if (!statusEl) return;
            statusEl.textContent = text || '';
            statusEl.classList.toggle('d-none', !text);
        }

        /**
         * Affiche ou masque le bloc d'erreur.
         * @param {boolean} visible
         */
        function setError(visible) {
            if (errorEl) errorEl.classList.toggle('d-none', !visible);
        }

        /**
         * Met à jour les boutons « 7 jours » / « 30 jours ».
         */
        function syncToggle() {
            toggleButtons.forEach(function (button) {
                const active = Number(button.dataset.days) === state.days;
                button.classList.toggle('is-active', active);
                button.setAttribute('aria-pressed', active ? 'true' : 'false');
            });
        }

        /**
         * Charge la série pour la période courante.
         */
        async function load() {
            if (state.loading) return;
            state.loading = true;
            setError(false);
            setStatus('Chargement…');

            try {
                const response = await apiFetch('/api/admin/reports/series?days=' + state.days);

                if (!response || !Array.isArray(response.data)) {
                    throw new Error('Réponse invalide pour la série');
                }

                state.series = response.data;
                render(state.series);
            } catch (error) {
                console.error('Graphique : chargement impossible', error);
                container.replaceChildren();
                setStatus(null);
                setError(true);
            } finally {
                state.loading = false;
            }
        }

        /* ---------------------------------------------------------------------
         * Rendu du SVG
         * ------------------------------------------------------------------ */

        /**
         * Formate une date ISO (YYYY-MM-DD) en jj/mm.
         * @param {string} isoDate
         * @returns {string}
         */
        function formatDayLabel(isoDate) {
            const parts = String(isoDate).split('-');
            return parts.length === 3 ? parts[2] + '/' + parts[1] : String(isoDate);
        }

        /**
         * Crée un élément SVG avec ses attributs.
         * @param {string} name
         * @param {object} attributes
         * @returns {SVGElement}
         */
        function svgEl(name, attributes) {
            const element = document.createElementNS('http://www.w3.org/2000/svg', name);
            Object.keys(attributes || {}).forEach(function (key) {
                element.setAttribute(key, String(attributes[key]));
            });
            return element;
        }

        /**
         * Construit le graphique complet pour la série fournie.
         * @param {Array<{date: string, pending: number, collected: number, cancelled: number, total: number}>} series
         */
        function render(series) {
            container.replaceChildren();

            const width = Math.max(container.clientWidth, 240);
            const height = CHART_HEIGHT;
            const plotWidth = width - PADDING.left - PADDING.right;
            const plotHeight = height - PADDING.top - PADDING.bottom;

            // Géométrie des barres (fonction pure testée séparément)
            const geometry = computeBars(series, plotHeight);
            const sum = geometry.sum;
            const maxTotal = geometry.maxTotal;

            // Série entièrement nulle : message, pas de graphique vide
            if (sum === 0) {
                const empty = document.createElement('p');
                empty.className = 'mt-chart-empty mb-0';
                empty.textContent = 'Aucun signalement sur la période.';
                container.appendChild(empty);
                setStatus(null);
                return;
            }

            const svg = svgEl('svg', {
                width: width,
                height: height,
                viewBox: '0 0 ' + width + ' ' + height,
                role: 'img',
                'aria-label': 'Signalements par jour du ' + series[0].date + ' au '
                    + series[series.length - 1].date + ' : ' + sum + ' au total.',
                focusable: 'false'
            });

            // 1. Grille horizontale (4 niveaux) + valeur maximale en libellé
            [0, 0.25, 0.5, 0.75, 1].forEach(function (ratio) {
                const y = PADDING.top + plotHeight - plotHeight * ratio;
                svg.appendChild(svgEl('line', {
                    x1: PADDING.left,
                    x2: PADDING.left + plotWidth,
                    y1: y,
                    y2: y,
                    stroke: COLOR_GRID,
                    'stroke-width': 1
                }));
            });

            const maxLabel = svgEl('text', {
                x: PADDING.left,
                y: PADDING.top - 3,
                fill: COLOR_LABEL,
                'font-size': 13,
                'font-family': 'inherit'
            });
            maxLabel.textContent = 'max ' + maxTotal;
            svg.appendChild(maxLabel);

            // 2. Barres
            const slot = plotWidth / series.length;
            const barWidth = Math.max(3, Math.min(slot * 0.68, 34));
            const todayKey = series[series.length - 1].date;

            series.forEach(function (point, index) {
                const total = geometry.bars[index].total;
                const barHeight = geometry.bars[index].height;
                const x = PADDING.left + slot * index + (slot - barWidth) / 2;
                const y = PADDING.top + plotHeight - barHeight;

                // Un jour sans signalement n'a pas de barre visible : on garde un
                // rectangle de 0 hauteur mais focusable pour l'infobulle.
                const bar = svgEl('rect', {
                    x: x,
                    y: y,
                    width: barWidth,
                    height: Math.max(barHeight, 0),
                    fill: point.date === todayKey ? COLOR_BAR_TODAY : COLOR_BAR,
                    tabindex: 0,
                    'aria-label': formatDayLabel(point.date) + ' : ' + total + ' signalement'
                        + (total > 1 ? 's' : '')
                });

                bar.addEventListener('mouseenter', function () { showTooltip(point, x, y, barWidth); });
                bar.addEventListener('focus', function () { showTooltip(point, x, y, barWidth); });
                bar.addEventListener('mouseleave', hideTooltip);
                bar.addEventListener('blur', hideTooltip);

                svg.appendChild(bar);

                // 3. Libellé de l'axe des jours : tous les jours en 7 jours,
                //    un sur cinq (et le dernier) en 30 jours.
                const showLabel = series.length <= 7
                    || index === 0
                    || index === series.length - 1
                    || index % 5 === 0;

                if (showLabel) {
                    const label = svgEl('text', {
                        x: x + barWidth / 2,
                        y: height - 8,
                        fill: COLOR_LABEL,
                        'font-size': 13,
                        'text-anchor': 'middle',
                        'font-family': 'inherit'
                    });
                    label.textContent = formatDayLabel(point.date);
                    svg.appendChild(label);
                }
            });

            container.appendChild(svg);

            // Tableau équivalent pour les lecteurs d'écran (masqué visuellement)
            container.appendChild(buildDataTable(series));

            setStatus(null);
        }

        /**
         * Tableau des valeurs, masqué visuellement (classe Bootstrap).
         * @param {Array} series
         * @returns {HTMLTableElement}
         */
        function buildDataTable(series) {
            const table = document.createElement('table');
            table.className = 'visually-hidden';

            const head = document.createElement('thead');
            const headRow = document.createElement('tr');
            ['Date', 'En attente', 'Ramassés', 'Annulés', 'Total'].forEach(function (title) {
                const th = document.createElement('th');
                th.textContent = title;
                headRow.appendChild(th);
            });
            head.appendChild(headRow);
            table.appendChild(head);

            const body = document.createElement('tbody');
            series.forEach(function (point) {
                const row = document.createElement('tr');
                [point.date, point.pending, point.collected, point.cancelled, point.total]
                    .forEach(function (value) {
                        const cell = document.createElement('td');
                        cell.textContent = String(value);
                        row.appendChild(cell);
                    });
                body.appendChild(row);
            });
            table.appendChild(body);

            return table;
        }

        /* ---------------------------------------------------------------------
         * Infobulle (survol et focus clavier)
         * ------------------------------------------------------------------ */

        let tooltip = null;

        /**
         * Affiche l'infobulle au-dessus de la barre survolée.
         * @param {object} point - élément de la série
         * @param {number} x - position gauche de la barre (px)
         * @param {number} y - position haute de la barre (px)
         * @param {number} barWidth - largeur de la barre (px)
         */
        function showTooltip(point, x, y, barWidth) {
            hideTooltip();

            tooltip = document.createElement('div');
            tooltip.className = 'mt-chart-tooltip';

            [
                ['Jour', point.date],
                ['En attente', point.pending],
                ['Ramassés', point.collected],
                ['Annulés', point.cancelled],
                ['Total', point.total]
            ].forEach(function (pair) {
                const line = document.createElement('div');
                line.textContent = pair[0] + ' : ' + pair[1];
                tooltip.appendChild(line);
            });

            container.appendChild(tooltip);

            // Positionnement : centré au-dessus de la barre, recadré dans le cadre
            const tipWidth = tooltip.offsetWidth;
            const left = Math.min(
                Math.max(x + barWidth / 2 - tipWidth / 2, 0),
                container.clientWidth - tipWidth
            );

            tooltip.style.left = left + 'px';
            tooltip.style.top = Math.max(y - tooltip.offsetHeight - 8, 0) + 'px';
        }

        /** Retire l'infobulle courante. */
        function hideTooltip() {
            if (tooltip) {
                tooltip.remove();
                tooltip = null;
            }
        }

        /* ---------------------------------------------------------------------
         * Événements
         * ------------------------------------------------------------------ */

        // Bascule 7 / 30 jours
        toggleButtons.forEach(function (button) {
            button.addEventListener('click', function () {
                const days = Number(button.dataset.days);
                if (days === state.days || (days !== 7 && days !== 30)) return;
                state.days = days;
                syncToggle();
                load();
            });
        });

        if (retryBtn) {
            retryBtn.addEventListener('click', load);
        }

        // Rafraîchissement depuis la barre du haut (aucun rechargement de page)
        document.addEventListener('mytrash:refresh', load);

        // Le graphique est dessiné en pixels : on le redessine quand la largeur change
        let resizeFrame = null;
        if (typeof ResizeObserver === 'function') {
            const observer = new ResizeObserver(function () {
                if (resizeFrame !== null) cancelAnimationFrame(resizeFrame);
                resizeFrame = requestAnimationFrame(function () {
                    resizeFrame = null;
                    if (state.series.length > 0) {
                        render(state.series);
                    }
                });
            });
            observer.observe(container);
        }

        syncToggle();
        load();
    }
})();
