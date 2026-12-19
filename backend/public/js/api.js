/**
 * Client JavaScript partagé pour les appels API MyTrash
 * Utilise l'authentification par session Sanctum (cookies)
 */

// Indicateur pour savoir si le cookie CSRF a déjà été récupéré
let csrfTokenFetched = false;

/**
 * Récupère le cookie XSRF-TOKEN et le décode (Base64 URL-safe)
 * @returns {string|null} Le token décodé ou null si absent
 */
function getXsrfToken() {
    const name = 'XSRF-TOKEN=';
    const cookies = document.cookie.split(';');
    for (let cookie of cookies) {
        cookie = cookie.trim();
        if (cookie.startsWith(name)) {
            // Laravel URL-encode la valeur du cookie (%2B pour '+', etc.) :
            // on la décode d'abord pour retrouver la charge utile telle que
            // le serveur l'attend dans l'en-tête X-XSRF-TOKEN.
            return decodeURIComponent(cookie.substring(name.length));
        }
    }
    return null;
}

/**
 * Fonction principale pour les appels API
 * @param {string} url - L'URL de l'API (ex: '/api/admin/stats')
 * @param {object} options - Options fetch (method, body, etc.)
 * @returns {Promise} La promesse de la réponse
 */
async function apiFetch(url, options = {}) {
    // Avant le premier appel d'écriture, récupère le cookie CSRF
    if (!csrfTokenFetched && ['POST', 'PUT', 'PATCH', 'DELETE'].includes(options.method)) {
        await fetch('/sanctum/csrf-cookie', {
            credentials: 'same-origin'
        });
        csrfTokenFetched = true;
    }

    // Configuration par défaut
    const defaultOptions = {
        credentials: 'same-origin',
        headers: {
            'Accept': 'application/json',
            'X-Requested-With': 'XMLHttpRequest',
            ...options.headers
        }
    };

    // Ajoute le header X-XSRF-TOKEN si disponible
    const xsrfToken = getXsrfToken();
    if (xsrfToken) {
        defaultOptions.headers['X-XSRF-TOKEN'] = xsrfToken;
    }

    // Fusionne les options sans écraser les en-têtes par défaut (Accept, CSRF...)
    const finalOptions = { ...defaultOptions, ...options, headers: defaultOptions.headers };

    try {
        const response = await fetch(url, finalOptions);
        const data = await response.json();

        // Gestion centralisée des codes d'erreur
        if (response.status === 401) {
            // Non authentifié : redirection vers login
            window.location.href = '/login';
            return;
        }

        if (response.status === 403) {
            if (data.code === 'password_change_required') {
                // Mot de passe provisoire : redirection vers profile avec message
                window.location.href = '/profile?status=password_change_required';
                return;
            }
            // Autre 403 : toast d'accès refusé
            toast('Accès refusé', 'danger');
            return;
        }

        if (response.status === 422) {
            // Erreur de validation : retourne les erreurs champ par champ
            return { errors: data.errors, message: data.message };
        }

        if (response.status === 429) {
            // Trop de requêtes : toast avec Retry-After
            const retryAfter = response.headers.get('Retry-After');
            const message = retryAfter
                ? `Trop de requêtes. Réessayez dans ${retryAfter} secondes.`
                : 'Trop de requêtes. Réessayez plus tard.';
            toast(message, 'warning');
            return;
        }

        if (!response.ok) {
            // Autre erreur : toast générique
            toast(data.message || 'Une erreur est survenue', 'danger');
            return;
        }

        return data;
    } catch (error) {
        // Erreur réseau
        toast('Erreur de connexion au serveur', 'danger');
        console.error('API Error:', error);
        throw error;
    }
}

/**
 * Affiche un toast Tabler
 * @param {string} message - Le message à afficher
 * @param {string} type - Le type (success, danger, warning, info)
 */
function toast(message, type = 'info') {
    // Crée un élément toast dynamiquement
    const toastEl = document.createElement('div');
    toastEl.className = `toast toast-${type}`;
    toastEl.setAttribute('role', 'alert');
    toastEl.setAttribute('aria-live', 'assertive');
    toastEl.setAttribute('aria-atomic', 'true');

    toastEl.innerHTML = `
        <div class="toast-header">
            <strong class="me-auto">MyTrash</strong>
            <button type="button" class="btn-close" data-bs-dismiss="toast" aria-label="Close"></button>
        </div>
        <div class="toast-body">
            ${message}
        </div>
    `;

    // Ajoute au conteneur de toasts (crée-le si nécessaire)
    let container = document.querySelector('.toast-container');
    if (!container) {
        container = document.createElement('div');
        container.className = 'toast-container position-fixed bottom-0 end-0 p-3';
        document.body.appendChild(container);
    }
    container.appendChild(toastEl);

    // Initialise et affiche le toast avec l'API Bootstrap de Tabler
    const bsToast = new tabler.Toast(toastEl, { delay: 5000 });
    bsToast.show();

    // Supprime l'élément après masquage
    toastEl.addEventListener('hidden.bs.toast', () => {
        toastEl.remove();
    });
}

/**
 * Formate une date ISO en français (fuseau Africa/Porto-Novo)
 * @param {string} isoDate - La date au format ISO
 * @returns {string} La date formatée en français
 */
function formatDate(isoDate) {
    if (!isoDate) return '—';
    const date = new Date(isoDate);
    const options = {
        year: 'numeric',
        month: 'long',
        day: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
        timeZone: 'Africa/Porto-Novo'
    };
    return date.toLocaleDateString('fr-FR', options);
}

/**
 * Rend un bloc de pagination à partir des métadonnées
 * @param {object} meta - Objet meta {current_page, per_page, last_page, total}
 * @param {HTMLElement} container - L'élément conteneur pour la pagination
 * @param {function} onPage - Callback appelé avec le numéro de page
 */
function renderPagination(meta, container, onPage) {
    if (!meta || meta.last_page <= 1) {
        container.innerHTML = '';
        return;
    }

    let html = '<ul class="pagination">';
    const { current_page, last_page } = meta;

    // Bouton précédent
    html += `<li class="page-item ${current_page === 1 ? 'disabled' : ''}">
        <a class="page-link" href="#" data-page="${current_page - 1}" tabindex="-1">Précédent</a>
    </li>`;

    // Pages autour de la page courante
    const startPage = Math.max(1, current_page - 2);
    const endPage = Math.min(last_page, current_page + 2);

    if (startPage > 1) {
        html += `<li class="page-item"><a class="page-link" href="#" data-page="1">1</a></li>`;
        if (startPage > 2) {
            html += `<li class="page-item disabled"><span class="page-link">...</span></li>`;
        }
    }

    for (let i = startPage; i <= endPage; i++) {
        html += `<li class="page-item ${i === current_page ? 'active' : ''}">
            <a class="page-link" href="#" data-page="${i}">${i}</a>
        </li>`;
    }

    if (endPage < last_page) {
        if (endPage < last_page - 1) {
            html += `<li class="page-item disabled"><span class="page-link">...</span></li>`;
        }
        html += `<li class="page-item"><a class="page-link" href="#" data-page="${last_page}">${last_page}</a></li>`;
    }

    // Bouton suivant
    html += `<li class="page-item ${current_page === last_page ? 'disabled' : ''}">
        <a class="page-link" href="#" data-page="${current_page + 1}">Suivant</a>
    </li>`;

    html += '</ul>';
    html += `<div class="text-muted small mt-2">Affichage ${meta.per_page * (meta.current_page - 1) + 1}-${Math.min(meta.per_page * meta.current_page, meta.total)} sur ${meta.total}</div>`;

    container.innerHTML = html;

    // Attache les événements de clic
    container.querySelectorAll('a[data-page]').forEach(link => {
        link.addEventListener('click', (e) => {
            e.preventDefault();
            const page = parseInt(e.target.dataset.page);
            if (page >= 1 && page <= last_page && page !== current_page) {
                onPage(page);
            }
        });
    });
}

/**
 * Échappe une chaîne pour une insertion sûre dans du HTML.
 * @param {*} value - Valeur à échapper
 * @returns {string} Texte échappé (&, <, >, ", ')
 */
function escapeHtml(value) {
    return String(value ?? '')
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

/**
 * Met à jour le badge numérique de la cloche de notifications.
 * Le badge affiche pending_reports et reste masqué (classe d-none) quand il vaut 0.
 * @param {number} count - Nombre de signalements en attente
 */
function updateNotifBadge(count) {
    const badge = document.getElementById('notif-badge');
    if (!badge) return;
    const n = Number(count) || 0;
    badge.textContent = String(n);
    badge.classList.toggle('d-none', n <= 0);
}

// Promesse partagée pour GET /api/admin/stats : garantit UN SEUL appel par page
let adminStatsPromise = null;

/**
 * Récupère les statistiques admin via la promesse partagée et met à jour la cloche.
 * Le dashboard et le layout appellent la même fonction : une seule requête HTTP part.
 * @param {boolean} force - true pour relancer l'appel (bouton Actualiser)
 * @returns {Promise<object|undefined>} Réponse de l'API
 */
function fetchAdminStats(force = false) {
    // Le bouton Actualiser annule la promesse en cache pour forcer un nouvel appel
    if (force) {
        adminStatsPromise = null;
    }

    if (!adminStatsPromise) {
        adminStatsPromise = apiFetch('/api/admin/stats')
            .then((response) => {
                if (response && response.data) {
                    // Met à jour le badge de la cloche à chaque succès
                    updateNotifBadge(response.data.pending_reports);
                } else {
                    // Réponse vide (erreur déjà gérée par apiFetch) : ne pas garder en cache
                    adminStatsPromise = null;
                }
                return response;
            })
            .catch((error) => {
                // En cas d'erreur réseau, permettre une nouvelle tentative
                adminStatsPromise = null;
                throw error;
            });
    }

    return adminStatsPromise;
}

/**
 * Efface les erreurs de validation affichées dans un formulaire.
 * @param {HTMLFormElement} form - Le formulaire concerné
 */
function clearFormErrors(form) {
    if (!form) return;
    // Retire le style rouge des champs invalides
    form.querySelectorAll('.is-invalid').forEach(el => el.classList.remove('is-invalid'));
    // Vide et masque chaque bloc d'erreur [data-error-for]
    form.querySelectorAll('[data-error-for]').forEach(el => {
        el.textContent = '';
        el.classList.add('d-none');
    });
}

/**
 * Affiche les erreurs 422 de l'API sous chaque champ du formulaire.
 * Les messages sont insérés via textContent (jamais en HTML brut).
 * @param {HTMLFormElement} form - Le formulaire concerné
 * @param {object} errors - Objet {champ: [messages]} renvoyé par l'API
 * @returns {boolean} true si au moins une erreur a été affichée
 */
function renderFormErrors(form, errors) {
    if (!form) return false;
    clearFormErrors(form);
    if (!errors || typeof errors !== 'object') return false;

    let displayed = false;
    let firstInput = null;

    Object.keys(errors).forEach(field => {
        // Message(s) du champ, joints par un espace
        const raw = errors[field];
        const text = Array.isArray(raw) ? raw.join(' ') : String(raw ?? '');
        if (!text) return;

        // Bloc d'erreur associé au champ (comparaison sans sélecteur dynamique)
        const boxes = form.querySelectorAll('[data-error-for]');
        boxes.forEach(box => {
            if (box.dataset.errorFor !== field) return;
            box.textContent = text;
            box.classList.remove('d-none');
            displayed = true;
        });

        // Champ de formulaire associé (name=champ)
        Array.from(form.elements).forEach(el => {
            if (el.name !== field) return;
            el.classList.add('is-invalid');
            if (!firstInput) firstInput = el;
        });
    });

    if (firstInput && typeof firstInput.focus === 'function') {
        firstInput.focus();
    }
    return displayed;
}

/**
 * Affiche une modale de confirmation Tabler et renvoie une promesse booléenne.
 * Aucune confirmation native (window.confirm) n'est utilisée.
 * @param {object} options - {title, message, confirmLabel, cancelLabel, variant}
 * @returns {Promise<boolean>} true si l'utilisateur confirme, false sinon
 */
function confirmDialog(options = {}) {
    const title = options.title || 'Confirmation';
    const message = options.message || 'Confirmer cette action ?';
    const confirmLabel = options.confirmLabel || 'Confirmer';
    const cancelLabel = options.cancelLabel || 'Annuler';
    // Variantes Bootstrap : danger, warning, primary, success...
    const variant = options.variant || 'danger';

    return new Promise(resolve => {
        // Construction de la modale avec le DOM (texte échappé par textContent)
        const modalEl = document.createElement('div');
        modalEl.className = 'modal fade';
        modalEl.tabIndex = -1;
        modalEl.setAttribute('aria-hidden', 'true');

        const dialog = document.createElement('div');
        dialog.className = 'modal-dialog modal-dialog-centered';
        const content = document.createElement('div');
        content.className = 'modal-content';

        const header = document.createElement('div');
        header.className = 'modal-header';
        const titleEl = document.createElement('h5');
        titleEl.className = 'modal-title';
        titleEl.textContent = title;
        const closeBtn = document.createElement('button');
        closeBtn.type = 'button';
        closeBtn.className = 'btn-close';
        closeBtn.setAttribute('data-bs-dismiss', 'modal');
        closeBtn.setAttribute('aria-label', 'Fermer');
        header.appendChild(titleEl);
        header.appendChild(closeBtn);

        const body = document.createElement('div');
        body.className = 'modal-body';
        const p = document.createElement('p');
        p.className = 'mb-0';
        p.textContent = message;
        body.appendChild(p);

        const footer = document.createElement('div');
        footer.className = 'modal-footer';
        const cancelBtn = document.createElement('button');
        cancelBtn.type = 'button';
        cancelBtn.className = 'btn btn-outline-secondary';
        cancelBtn.setAttribute('data-bs-dismiss', 'modal');
        cancelBtn.textContent = cancelLabel;
        const confirmBtn = document.createElement('button');
        confirmBtn.type = 'button';
        confirmBtn.className = 'btn btn-' + variant;
        confirmBtn.textContent = confirmLabel;
        footer.appendChild(cancelBtn);
        footer.appendChild(confirmBtn);

        content.appendChild(header);
        content.appendChild(body);
        content.appendChild(footer);
        dialog.appendChild(content);
        modalEl.appendChild(dialog);
        document.body.appendChild(modalEl);

        const modal = new tabler.Modal(modalEl);
        let confirmed = false;

        // Le bouton confirmer marque le choix puis ferme la modale
        confirmBtn.addEventListener('click', () => {
            confirmed = true;
            modal.hide();
        });

        // À la fermeture (bouton, croix, Échap, clic extérieur) : résout et nettoie
        modalEl.addEventListener('hidden.bs.modal', () => {
            modal.dispose();
            modalEl.remove();
            resolve(confirmed);
        });

        modal.show();
    });
}

/* --------------------------------------------------------------------------
 * Helpers partagés par les pages du panneau : filtres dans l'URL, tableaux
 * paginés (squelette / vide / erreur), modale de détail, listes de champs.
 * ----------------------------------------------------------------------- */

/**
 * Lit les filtres non vides présents dans l'URL.
 * @param {string[]} keys - Noms de paramètres attendus
 * @returns {object} Filtres trouvés
 */
function readUrlFilters(keys) {
    const params = new URLSearchParams(window.location.search);
    const filters = {};
    keys.forEach(key => {
        const value = params.get(key);
        if (value !== null && value !== '') {
            filters[key] = value;
        }
    });
    return filters;
}

/**
 * Écrit les filtres dans l'URL sans recharger la page (liens partageables).
 * @param {object} filters
 */
function writeUrlFilters(filters) {
    const params = new URLSearchParams();
    Object.keys(filters).forEach(key => {
        const value = filters[key];
        if (value !== null && value !== undefined && value !== '') {
            params.set(key, String(value));
        }
    });
    const query = params.toString();
    const url = window.location.pathname + (query ? '?' + query : '');
    window.history.replaceState({}, '', url);
}

/**
 * Met un bouton en attente : désactivé, libellé d'origine conservé.
 * @param {HTMLButtonElement} button
 * @param {boolean} busy
 */
function setButtonBusy(button, busy) {
    if (!button) return;
    if (busy) {
        if (!button.dataset.idleLabel) {
            button.dataset.idleLabel = button.innerHTML;
        }
        button.disabled = true;
    } else {
        button.disabled = false;
        if (button.dataset.idleLabel) {
            button.innerHTML = button.dataset.idleLabel;
            delete button.dataset.idleLabel;
        }
    }
}

/**
 * Correspondance statut de signalement -> libellé et classe de badge pleine.
 * @param {string} status - pending | collected | cancelled
 * @returns {{label: string, className: string}}
 */
function reportStatusMeta(status) {
    const known = {
        pending: { label: 'En attente', className: 'is-pending' },
        collected: { label: 'Ramassé', className: 'is-collected' },
        cancelled: { label: 'Annulé', className: 'is-cancelled' }
    };
    return known[status] || { label: status || '—', className: 'is-cancelled' };
}

/**
 * Construit un badge plein (texte échappé).
 * @param {string} label
 * @param {string} className - Classe de couleur (is-pending, is-collected, ...)
 * @returns {HTMLSpanElement}
 */
function createBadge(label, className) {
    const badge = document.createElement('span');
    badge.className = 'mt-badge ' + (className || '');
    badge.textContent = label;
    return badge;
}

/**
 * Ouvre une modale Tabler et renvoie un handle de fermeture.
 * @param {object} options - {title, size, body (Node), footer (Array<{label, variant, onClick}>), onClose}
 * @returns {{close: Function, element: HTMLElement}}
 */
function openModal(options = {}) {
    const modalEl = document.createElement('div');
    modalEl.className = 'modal fade';
    modalEl.tabIndex = -1;
    modalEl.setAttribute('aria-hidden', 'true');

    const dialog = document.createElement('div');
    dialog.className = 'modal-dialog modal-dialog-centered' + (options.size ? ' modal-' + options.size : '');

    const content = document.createElement('div');
    content.className = 'modal-content';

    const header = document.createElement('div');
    header.className = 'modal-header';
    const titleEl = document.createElement('h5');
    titleEl.className = 'modal-title';
    titleEl.textContent = options.title || 'Détail';
    const closeBtn = document.createElement('button');
    closeBtn.type = 'button';
    closeBtn.className = 'btn-close';
    closeBtn.setAttribute('data-bs-dismiss', 'modal');
    closeBtn.setAttribute('aria-label', 'Fermer');
    header.appendChild(titleEl);
    header.appendChild(closeBtn);

    const body = document.createElement('div');
    body.className = 'modal-body';
    if (options.body) {
        body.appendChild(options.body);
    }

    content.appendChild(header);
    content.appendChild(body);

    // Boutons de pied de page facultatifs (ex. actions d'administration)
    const buttons = Array.isArray(options.footer) ? options.footer : [];
    if (buttons.length > 0) {
        const footer = document.createElement('div');
        footer.className = 'modal-footer';
        buttons.forEach(descriptor => {
            const button = document.createElement('button');
            button.type = 'button';
            button.className = 'btn btn-' + (descriptor.variant || 'secondary');
            button.textContent = descriptor.label;
            if (typeof descriptor.onClick === 'function') {
                button.addEventListener('click', () => descriptor.onClick(handle, button));
            }
            footer.appendChild(button);
        });
        content.appendChild(footer);
    }

    dialog.appendChild(content);
    modalEl.appendChild(dialog);
    document.body.appendChild(modalEl);

    const modal = new tabler.Modal(modalEl);
    const handle = {
        element: modalEl,
        close: () => modal.hide()
    };

    modalEl.addEventListener('hidden.bs.modal', () => {
        modal.dispose();
        modalEl.remove();
        if (typeof options.onClose === 'function') {
            options.onClose();
        }
    });

    modal.show();
    return handle;
}

/**
 * Remplit un conteneur avec une liste libellé / valeur (texte échappé).
 * @param {HTMLElement} container
 * @param {Array<[string, *]>} pairs
 * @returns {HTMLElement} le conteneur
 */
function renderDetailList(container, pairs) {
    container.replaceChildren();

    pairs.forEach(([label, value]) => {
        const row = document.createElement('div');
        row.className = 'mt-detail-row';

        const labelEl = document.createElement('div');
        labelEl.className = 'mt-detail-label';
        labelEl.textContent = label;

        const valueEl = document.createElement('div');
        valueEl.className = 'mt-detail-value';

        if (value instanceof Node) {
            valueEl.appendChild(value);
        } else if (value === null || value === undefined || value === '') {
            valueEl.textContent = '—';
            valueEl.classList.add('is-muted');
        } else {
            valueEl.textContent = String(value);
        }

        row.appendChild(labelEl);
        row.appendChild(valueEl);
        container.appendChild(row);
    });

    return container;
}

/**
 * Tableau paginé générique : squelette, état vide, erreur, filtres et pagination.
 *
 * @param {object} config
 *   - tbody / pagination / states {loading, empty, error} : sélecteurs CSS
 *   - filterForm : sélecteur du formulaire de filtres (champs marqués data-filter)
 *   - columns : nombre de colonnes (colspan de l'état vide)
 *   - filters : filtres initiaux (par défaut ceux de l'URL)
 *   - load : async ({page, filters}) => {data, meta}
 *   - row : (item) => HTMLTableRowElement
 *   - onLoaded : (réponse) => void
 * @returns {{reload: Function, setFilters: Function, reset: Function, getState: Function}}
 */
function createDataTable(config) {
    const tbody = document.querySelector(config.tbody);
    const paginationBox = config.pagination ? document.querySelector(config.pagination) : null;
    const filterForm = config.filterForm ? document.querySelector(config.filterForm) : null;

    const blocks = {
        loading: config.states?.loading ? document.querySelector(config.states.loading) : null,
        empty: config.states?.empty ? document.querySelector(config.states.empty) : null,
        error: config.states?.error ? document.querySelector(config.states.error) : null
    };

    const columns = config.columns || 1;
    const state = { page: 1, filters: { ...(config.filters || {}) } };

    /** Affiche un seul bloc d'état (ou aucun si name vaut null). */
    function showBlock(name) {
        Object.keys(blocks).forEach(key => {
            if (blocks[key]) {
                blocks[key].classList.toggle('d-none', key !== name);
            }
        });
    }

    /** Lit les champs data-filter du formulaire et met à jour l'état. */
    function collectFilters() {
        const filters = {};
        if (!filterForm) return filters;

        filterForm.querySelectorAll('[data-filter]').forEach(field => {
            const value = (field.value || '').trim();
            if (value !== '') {
                filters[field.dataset.filter] = value;
            }
        });
        return filters;
    }

    /** Aligne les champs du formulaire sur l'état courant. */
    function syncInputs() {
        if (!filterForm) return;
        filterForm.querySelectorAll('[data-filter]').forEach(field => {
            field.value = state.filters[field.dataset.filter] || '';
        });
    }

    function renderPaginationBar(meta) {
        if (!paginationBox) return;

        renderPagination(meta, paginationBox, page => {
            state.page = page;
            load();
        });

        // La pagination Tabler n'est pas stylée pour le thème : on utilise nos classes
        paginationBox.querySelectorAll('a[data-page]').forEach(link => {
            link.classList.add('mt-page-link');
        });
    }

    async function load() {
        showBlock('loading');
        if (paginationBox) paginationBox.replaceChildren();

        try {
            const response = await config.load({ page: state.page, filters: { ...state.filters } });

            if (!response || !Array.isArray(response.data)) {
                throw new Error('Réponse invalide');
            }

            tbody.replaceChildren();

            if (response.data.length === 0) {
                showBlock('empty');
            } else {
                response.data.forEach((item, index) => {
                    tbody.appendChild(config.row(item, index));
                });
                showBlock(null);
            }

            renderPaginationBar(response.meta);

            if (typeof config.onLoaded === 'function') {
                config.onLoaded(response);
            }
        } catch (error) {
            console.error('Chargement du tableau impossible :', error);
            tbody.replaceChildren();
            showBlock('error');
        }
    }

    /** Change les filtres (page ramenée à 1) et met l'URL à jour. */
    function setFilters(next) {
        state.filters = { ...next };
        state.page = 1;
        syncInputs();
        writeUrlFilters(state.filters);
        load();
    }

    /** Réinitialise les filtres et recharge. */
    function reset() {
        setFilters({});
    }

    // Formulaire de filtres : soumission et changement
    if (filterForm) {
        filterForm.addEventListener('submit', event => {
            event.preventDefault();
            setFilters(collectFilters());
        });

        filterForm.addEventListener('change', event => {
            if (event.target.matches('[data-filter]')) {
                setFilters(collectFilters());
            }
        });
    }

    // Boutons « Réinitialiser » (état vide) et « Réessayer » (erreur)
    document.querySelectorAll('[data-table-reset]').forEach(button => {
        button.addEventListener('click', reset);
    });

    document.querySelectorAll('[data-table-retry]').forEach(button => {
        button.addEventListener('click', load);
    });

    // État initial : filtres passés en configuration ou lus dans l'URL
    syncInputs();
    load();

    return {
        reload: load,
        setFilters: setFilters,
        reset: reset,
        getState: () => ({ page: state.page, filters: { ...state.filters } })
    };
}

/**
 * Remplit un <select> d'options textuelles.
 * @param {HTMLSelectElement} select
 * @param {Array<{value: string, label: string}>} options
 * @param {string} placeholder - Libellé de l'option vide (facultatif)
 */
function fillSelect(select, options, placeholder) {
    if (!select) return;

    select.replaceChildren();

    if (placeholder !== undefined) {
        const empty = document.createElement('option');
        empty.value = '';
        empty.textContent = placeholder;
        select.appendChild(empty);
    }

    options.forEach(option => {
        const el = document.createElement('option');
        el.value = String(option.value);
        el.textContent = option.label;
        select.appendChild(el);
    });
}
