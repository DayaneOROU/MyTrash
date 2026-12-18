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

    const finalOptions = { ...defaultOptions, ...options };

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
    const bsToast = new bootstrap.Toast(toastEl, { delay: 5000 });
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
