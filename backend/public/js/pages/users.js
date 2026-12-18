/**
 * Page « Comptes » (super_admin) et « Éboueurs » (sector_admin).
 * Aucune logique métier ici : uniquement des appels à /api/admin/* via apiFetch (api.js).
 * Toutes les données affichées sont insérées avec textContent ou escapeHtml.
 */
// Attend que tout le DOM et les scripts du layout (Tabler, api.js) soient chargés
document.addEventListener('DOMContentLoaded', function () {
    'use strict';

    // Conteneur racine : présent seulement sur la page /admin/users
    const page = document.getElementById('users-page');
    if (!page) return;

    // Rôle de l'utilisateur connecté et identifiants utiles
    const isSuperAdmin = page.dataset.role === 'super_admin';
    const currentUserId = Number(page.dataset.currentUserId || 0);

    // Libellés et classes CSS des rôles renvoyés par l'API
    const ROLE_META = {
        super_admin: { label: 'Super administrateur', className: 'badge-role-super' },
        sector_admin: { label: 'Admin de secteur', className: 'badge-role-admin' },
        collector: { label: 'Éboueur', className: 'badge-role-collector' },
        household: { label: 'Ménage', className: 'badge-role-household' }
    };

    // État local de la page (page courante uniquement, aucune donnée sensible)
    let currentPage = 1;
    let editingUserId = null;
    let editingUserRole = null;

    // Références DOM
    const tbody = document.getElementById('users-body');
    const paginationEl = document.getElementById('users-pagination');
    const searchInput = document.getElementById('filter-search');
    const roleFilter = document.getElementById('filter-role');
    const sectorFilter = document.getElementById('filter-sector');
    const statusFilter = document.getElementById('filter-status');
    const resetFiltersBtn = document.getElementById('filter-reset-btn');
    const createBtn = document.getElementById('user-create-btn');

    const formModalEl = document.getElementById('user-form-modal');
    const formEl = document.getElementById('user-form');
    const formTitle = document.getElementById('user-form-title');
    const formId = document.getElementById('user-form-id');
    const nameInput = document.getElementById('user-name');
    const emailInput = document.getElementById('user-email');
    const phoneInput = document.getElementById('user-phone');
    const roleSelect = document.getElementById('user-role');
    const sectorSelect = document.getElementById('user-sector');
    const fieldEmail = document.getElementById('field-email');
    const fieldRole = document.getElementById('field-role');
    const submitBtn = document.getElementById('user-form-submit');

    const passwordModalEl = document.getElementById('password-modal');
    const passwordTargetEl = document.getElementById('password-modal-target');
    const tempPasswordEl = document.getElementById('temp-password');
    const copyPasswordBtn = document.getElementById('copy-password-btn');

    // Instances Bootstrap des modales (créées une seule fois)
    const formModal = new tabler.Modal(formModalEl);
    const passwordModal = new tabler.Modal(passwordModalEl);

    // Anti-rebond pour la recherche
    let searchTimer = null;

    /**
     * Construit l'URL de liste avec seulement les filtres acceptés par l'API.
     * @param {number} page - Numéro de page demandé
     * @returns {string} URL complète de l'endpoint GET /api/admin/users
     */
    function buildUsersUrl(page) {
        const params = new URLSearchParams();
        params.set('page', String(page));

        // Pour un admin de secteur, la page ne montre que les éboueurs :
        // on utilise le filtre officiel role=collector de l'API.
        if (!isSuperAdmin) {
            params.set('role', 'collector');
        } else if (roleFilter && roleFilter.value) {
            params.set('role', roleFilter.value);
        }

        // Le filtre secteur n'existe côté UI que pour le super_admin
        if (isSuperAdmin && sectorFilter && sectorFilter.value) {
            params.set('sector_id', sectorFilter.value);
        }

        if (statusFilter && statusFilter.value !== '') {
            params.set('is_active', statusFilter.value);
        }

        const search = searchInput ? searchInput.value.trim() : '';
        if (search) {
            params.set('search', search);
        }

        return '/api/admin/users?' + params.toString();
    }

    /**
     * Affiche des lignes de squelette pendant le chargement du tableau.
     */
    function showTableSkeleton() {
        tbody.textContent = '';
        for (let i = 0; i < 4; i++) {
            const tr = document.createElement('tr');
            const td = document.createElement('td');
            td.colSpan = 7;
            td.className = 'table-state-cell';
            const bar = document.createElement('div');
            bar.className = 'skeleton-loading mx-auto';
            bar.style.height = '18px';
            bar.style.width = (50 + i * 8) + '%';
            td.appendChild(bar);
            tr.appendChild(td);
            tbody.appendChild(tr);
        }
    }

    /**
     * Affiche une ligne d'état (vide ou erreur) dans le tableau.
     * @param {string} message - Texte à afficher
     * @param {boolean} isError - true pour une erreur avec bouton Réessayer
     */
    function showTableState(message, isError) {
        tbody.textContent = '';
        const tr = document.createElement('tr');
        const td = document.createElement('td');
        td.colSpan = 7;
        td.className = 'table-state-cell' + (isError ? ' text-danger' : '');

        const text = document.createElement('div');
        text.textContent = message;
        td.appendChild(text);

        // Bouton « Réessayer » uniquement en cas d'erreur de chargement
        if (isError) {
            const retryBtn = document.createElement('button');
            retryBtn.type = 'button';
            retryBtn.className = 'btn btn-sm btn-outline-primary mt-2';
            const icon = document.createElement('i');
            icon.className = 'ti ti-refresh me-1';
            icon.setAttribute('aria-hidden', 'true');
            retryBtn.appendChild(icon);
            retryBtn.appendChild(document.createTextNode('Réessayer'));
            retryBtn.addEventListener('click', function () {
                loadUsers(currentPage);
            });
            td.appendChild(retryBtn);
        }

        tr.appendChild(td);
        tbody.appendChild(tr);
    }

    /**
     * Crée un bouton d'action avec une icône Tabler (classe ti-*).
     * @param {string} iconClass - Classe d'icône Tabler (ex. 'ti ti-pencil')
     * @param {string} label - Libellé accessible et infobulle
     * @param {string} variant - Classe de couleur Bootstrap (ex. 'btn-outline-primary')
     * @param {function} onClick - Gestionnaire de clic
     * @returns {HTMLButtonElement}
     */
    function createActionButton(iconClass, label, variant, onClick) {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'btn btn-sm ' + variant;
        btn.title = label;
        btn.setAttribute('aria-label', label);

        const icon = document.createElement('i');
        icon.className = iconClass;
        icon.setAttribute('aria-hidden', 'true');
        btn.appendChild(icon);

        btn.addEventListener('click', onClick);
        return btn;
    }

    /**
     * Crée une cellule texte simple (textContent = échappement automatique).
     * @param {string} text - Contenu de la cellule
     * @returns {HTMLTableCellElement}
     */
    function createTextCell(text) {
        const td = document.createElement('td');
        td.textContent = (text === null || text === undefined || text === '') ? '—' : String(text);
        return td;
    }

    /**
     * Crée une cellule contenant un badge (rôle ou statut).
     * @param {string} label - Texte du badge
     * @param {string} className - Classe de style du badge
     * @returns {HTMLTableCellElement}
     */
    function createBadgeCell(label, className) {
        const td = document.createElement('td');
        const badge = document.createElement('span');
        badge.className = 'badge-role ' + className;
        badge.textContent = label;
        td.appendChild(badge);
        return td;
    }

    /**
     * Construit une ligne du tableau pour un compte renvoyé par l'API.
     * @param {object} user - Compte sérialisé par GET /api/admin/users
     * @returns {HTMLTableRowElement}
     */
    function createUserRow(user) {
        const tr = document.createElement('tr');

        // Nom et e-mail (échappés par textContent)
        tr.appendChild(createTextCell(user.name));
        tr.appendChild(createTextCell(user.email));

        // Rôle en badge ; valeur inconnue affichée telle quelle avec un style neutre
        const roleMeta = ROLE_META[user.role] || { label: user.role || '—', className: 'badge-role-household' };
        tr.appendChild(createBadgeCell(roleMeta.label, roleMeta.className));

        // Secteur (objet ou null)
        tr.appendChild(createTextCell(user.sector ? user.sector.name : '—'));

        // Statut actif / désactivé
        if (user.is_active) {
            tr.appendChild(createBadgeCell('Actif', 'badge-account-active'));
        } else {
            tr.appendChild(createBadgeCell('Désactivé', 'badge-account-disabled'));
        }

        // Dernière connexion formatée en français
        tr.appendChild(createTextCell(formatDate(user.last_login_at)));

        // Actions
        const actionsTd = document.createElement('td');
        actionsTd.className = 'text-end';
        const actions = document.createElement('div');
        actions.className = 'user-actions justify-content-end';

        // Modifier : bouton toujours disponible
        actions.appendChild(createActionButton('ti ti-pencil', 'Modifier', 'btn-outline-primary', function () {
            openEditModal(user);
        }));

        // Réinitialiser le mot de passe : masqué pour son propre compte
        if (user.id !== currentUserId) {
            actions.appendChild(createActionButton('ti ti-key', 'Réinitialiser le mot de passe', 'btn-outline-warning', function () {
                resetPassword(user);
            }));
        }

        // Désactiver / réactiver : masqué pour son propre compte
        if (user.id !== currentUserId) {
            if (user.is_active) {
                actions.appendChild(createActionButton('ti ti-user-off', 'Désactiver', 'btn-outline-danger', function () {
                    toggleActive(user, false);
                }));
            } else {
                actions.appendChild(createActionButton('ti ti-user-check', 'Réactiver', 'btn-outline-success', function () {
                    toggleActive(user, true);
                }));
            }
        }

        // Supprimer (suppression logique) : masqué pour son propre compte
        if (user.id !== currentUserId) {
            actions.appendChild(createActionButton('ti ti-trash', 'Supprimer', 'btn-outline-danger', function () {
                deleteUser(user);
            }));
        }

        actionsTd.appendChild(actions);
        tr.appendChild(actionsTd);
        return tr;
    }

    /**
     * Charge une page de comptes depuis l'API et met à jour le tableau.
     * @param {number} page - Numéro de page (1-based)
     */
    async function loadUsers(page) {
        // Garde-fou : numéro de page valide
        currentPage = Math.max(1, Number(page) || 1);
        showTableSkeleton();
        paginationEl.textContent = '';

        try {
            const response = await apiFetch(buildUsersUrl(currentPage));

            // Réponse absente (erreur déjà signalée par apiFetch) : état erreur
            if (!response || !Array.isArray(response.data)) {
                showTableState('Impossible de charger les comptes.', true);
                return;
            }

            const users = response.data;
            const meta = response.meta || null;

            // Page devenue vide après une suppression : revenir à la page précédente
            if (users.length === 0 && currentPage > 1 && meta && meta.total > 0) {
                loadUsers(currentPage - 1);
                return;
            }

            if (users.length === 0) {
                showTableState('Aucun compte trouvé.', false);
            } else {
                tbody.textContent = '';
                users.forEach(function (user) {
                    tbody.appendChild(createUserRow(user));
                });
            }

            // Pagination partagée (api.js) ; la page est mémorisée avant le callback
            if (meta) {
                renderPagination(meta, paginationEl, function (nextPage) {
                    loadUsers(nextPage);
                });
            }
        } catch (error) {
            // Erreur réseau : état erreur avec bouton Réessayer
            console.error('Erreur de chargement des comptes :', error);
            showTableState('Impossible de charger les comptes.', true);
        }
    }

    /**
     * Ajoute des options de secteur à un <select> à partir de la liste API.
     * @param {HTMLSelectElement} select - Élément select à remplir
     * @param {string} emptyLabel - Libellé de l'option vide
     * @param {Array} sectors - Liste {id, name, code}
     */
    function fillSectorSelect(select, emptyLabel, sectors) {
        if (!select) return;
        // Conserve la valeur sélectionnée avant de vider
        const previous = select.value;
        select.textContent = '';
        const empty = document.createElement('option');
        empty.value = '';
        empty.textContent = emptyLabel;
        select.appendChild(empty);

        sectors.forEach(function (sector) {
            const opt = document.createElement('option');
            opt.value = String(sector.id);
            opt.textContent = sector.name + (sector.code ? ' (' + sector.code + ')' : '');
            select.appendChild(opt);
        });

        // Restaure la sélection précédente si elle existe encore
        if (previous && Array.from(select.options).some(function (o) { return o.value === previous; })) {
            select.value = previous;
        }
    }

    /**
     * Charge tous les secteurs (GET /api/admin/sectors, paginé) pour les listes déroulantes.
     * Un sector_admin ne reçoit que son propre secteur.
     */
    async function loadSectors() {
        const sectors = [];
        let pageNum = 1;
        try {
            // Boucle sur les pages jusqu'à la dernière (per_page fixé à 15 par l'API)
            while (true) {
                const response = await apiFetch('/api/admin/sectors?page=' + pageNum);
                if (!response || !Array.isArray(response.data)) break;
                response.data.forEach(function (sector) { sectors.push(sector); });
                const lastPage = response.meta ? Number(response.meta.last_page) : 1;
                if (pageNum >= lastPage) break;
                pageNum++;
            }
        } catch (error) {
            console.error('Erreur de chargement des secteurs :', error);
        }

        fillSectorSelect(sectorFilter, 'Tous les secteurs', sectors);
        fillSectorSelect(sectorSelect, 'Choisir un secteur', sectors);
    }

    /**
     * Affiche la modale de mot de passe provisoire.
     * Le mot de passe n'est écrit que dans le DOM de la modale, puis effacé à sa fermeture.
     * @param {string} plainPassword - Mot de passe provisoire renvoyé une seule fois par l'API
     * @param {string} targetLabel - Nom ou e-mail du compte concerné
     */
    function showPasswordModal(plainPassword, targetLabel) {
        passwordTargetEl.textContent = targetLabel ? 'Compte : ' + targetLabel : '';
        tempPasswordEl.textContent = String(plainPassword || '');
        passwordModal.show();
    }

    // À la fermeture de la modale du mot de passe : effacer sa valeur du DOM
    passwordModalEl.addEventListener('hidden.bs.modal', function () {
        tempPasswordEl.textContent = '';
        passwordTargetEl.textContent = '';
    });

    /**
     * Affiche la modale de création d'un compte.
     */
    function openCreateModal() {
        editingUserId = null;
        editingUserRole = null;
        formEl.reset();
        clearFormErrors(formEl);

        formTitle.textContent = isSuperAdmin ? 'Nouveau compte' : 'Nouvel éboueur';
        formId.value = '';

        // En création : e-mail, rôle (super_admin) et secteur (super_admin) sont visibles
        if (fieldEmail) fieldEmail.classList.remove('d-none');
        if (emailInput) emailInput.required = true;
        if (fieldRole) fieldRole.classList.remove('d-none');
        if (roleSelect) roleSelect.disabled = false;
        if (sectorSelect) sectorSelect.required = isSuperAdmin;

        submitBtn.disabled = false;
        formModal.show();
    }

    /**
     * Affiche la modale de modification d'un compte.
     * Seuls nom, téléphone (et secteur pour le super_admin) sont modifiables par l'API.
     * @param {object} user - Compte à modifier
     */
    function openEditModal(user) {
        editingUserId = user.id;
        editingUserRole = user.role;
        formEl.reset();
        clearFormErrors(formEl);

        formTitle.textContent = 'Modifier le compte';
        formId.value = String(user.id);
        nameInput.value = user.name || '';
        phoneInput.value = user.phone || '';

        // E-mail non modifiable : masqué en modification
        if (fieldEmail) fieldEmail.classList.add('d-none');
        if (emailInput) emailInput.required = false;

        // Rôle non modifiable : masqué en modification
        if (fieldRole) fieldRole.classList.add('d-none');

        // Secteur modifiable pour le super_admin uniquement
        if (sectorSelect) {
            sectorSelect.value = user.sector ? String(user.sector.id) : '';
            // Le secteur est obligatoire seulement pour les rôles gérés (admin/éboueur)
            sectorSelect.required = isSuperAdmin && (user.role === 'sector_admin' || user.role === 'collector');
        }

        submitBtn.disabled = false;
        formModal.show();
    }

    /**
     * Envoie la création ou la modification du compte.
     * @param {Event} event - Événement submit du formulaire
     */
    async function submitUserForm(event) {
        event.preventDefault();
        clearFormErrors(formEl);

        // Validation locale minimale : le serveur reste la référence (422)
        const name = nameInput.value.trim();
        if (!name) {
            renderFormErrors(formEl, { name: ['Le nom est obligatoire.'] });
            return;
        }

        const payload = {
            name: name,
            phone: phoneInput.value.trim() === '' ? null : phoneInput.value.trim()
        };

        const isEdit = editingUserId !== null;
        let response;

        submitBtn.disabled = true;
        try {
            if (!isEdit) {
                // Création : e-mail obligatoire
                const email = emailInput ? emailInput.value.trim() : '';
                if (!email) {
                    renderFormErrors(formEl, { email: ["L'adresse e-mail est obligatoire."] });
                    return;
                }
                payload.email = email;

                if (isSuperAdmin) {
                    // Rôle et secteur choisis par le super_admin
                    payload.role = roleSelect ? roleSelect.value : 'collector';
                    if (!sectorSelect || !sectorSelect.value) {
                        renderFormErrors(formEl, { sector_id: ['Le secteur est obligatoire pour ce rôle.'] });
                        sectorSelect.focus();
                        return;
                    }
                    payload.sector_id = Number(sectorSelect.value);
                } else {
                    // Admin de secteur : rôle éboueur, secteur forcé par l'API
                    payload.role = 'collector';
                }

                response = await apiFetch('/api/admin/users', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify(payload)
                });
            } else {
                // Modification : secteur seulement pour le super_admin
                if (isSuperAdmin && sectorSelect) {
                    const requiresSector = editingUserRole === 'sector_admin' || editingUserRole === 'collector';
                    if (requiresSector && !sectorSelect.value) {
                        renderFormErrors(formEl, { sector_id: ['Le secteur est obligatoire pour ce rôle.'] });
                        sectorSelect.focus();
                        return;
                    }
                    payload.sector_id = sectorSelect.value ? Number(sectorSelect.value) : null;
                }

                response = await apiFetch('/api/admin/users/' + encodeURIComponent(editingUserId), {
                    method: 'PUT',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify(payload)
                });
            }

            // Réponse absente : erreur déjà traitée par apiFetch (toast)
            if (!response) return;

            // Erreurs de validation 422 : affichage sous chaque champ
            if (response.errors) {
                const displayed = renderFormErrors(formEl, response.errors);
                if (!displayed && response.message) {
                    toast(response.message, 'danger');
                }
                return;
            }

            // Succès : fermer la modale, notifier et recharger la liste
            const createdPassword = !isEdit && response.data ? response.data.temporary_password : null;
            const createdLabel = !isEdit && response.data && response.data.user
                ? response.data.user.email
                : null;
            formModal.hide();
            toast(response.message || (isEdit ? 'Compte mis à jour.' : 'Compte créé.'), 'success');

            // Le mot de passe provisoire n'est affiché qu'une fois, dans sa modale dédiée
            if (createdPassword) {
                showPasswordModal(createdPassword, createdLabel);
            }

            loadUsers(isEdit ? currentPage : 1);
        } catch (error) {
            console.error('Erreur lors de l\'enregistrement du compte :', error);
            toast('Erreur de connexion au serveur', 'danger');
        } finally {
            submitBtn.disabled = false;
        }
    }

    /**
     * Désactive ou réactive un compte après confirmation.
     * @param {object} user - Compte concerné
     * @param {boolean} activate - true pour réactiver, false pour désactiver
     */
    async function toggleActive(user, activate) {
        const ok = await confirmDialog({
            title: activate ? 'Réactiver le compte' : 'Désactiver le compte',
            message: activate
                ? 'Réactiver le compte de ' + user.name + ' ? L\'utilisateur devra se reconnecter.'
                : 'Désactiver le compte de ' + user.name + ' ? Ses sessions seront fermées immédiatement.',
            confirmLabel: activate ? 'Réactiver' : 'Désactiver',
            variant: activate ? 'success' : 'danger'
        });
        if (!ok) return;

        const url = '/api/admin/users/' + encodeURIComponent(user.id) + (activate ? '/activate' : '/deactivate');
        const response = await apiFetch(url, { method: 'PATCH' });
        if (!response) return;

        toast(response.message || (activate ? 'Compte activé.' : 'Compte désactivé.'), 'success');
        loadUsers(currentPage);
    }

    /**
     * Réinitialise le mot de passe d'un compte après confirmation.
     * Le nouveau mot de passe provisoire est affiché dans la modale dédiée.
     * @param {object} user - Compte concerné
     */
    async function resetPassword(user) {
        const ok = await confirmDialog({
            title: 'Réinitialiser le mot de passe',
            message: 'Générer un nouveau mot de passe provisoire pour ' + user.name + ' ? Ses sessions seront fermées.',
            confirmLabel: 'Réinitialiser',
            variant: 'warning'
        });
        if (!ok) return;

        const response = await apiFetch('/api/admin/users/' + encodeURIComponent(user.id) + '/reset-password', {
            method: 'POST'
        });
        if (!response || !response.data) return;

        toast(response.message || 'Mot de passe réinitialisé.', 'success');
        // Le mot de passe ne vit que dans la modale, jusqu'à sa fermeture
        showPasswordModal(response.data.temporary_password, user.email);
        loadUsers(currentPage);
    }

    /**
     * Supprime logiquement un compte après confirmation.
     * @param {object} user - Compte concerné
     */
    async function deleteUser(user) {
        const ok = await confirmDialog({
            title: 'Supprimer le compte',
            message: 'Supprimer le compte de ' + user.name + ' ? Cette action est irréversible.',
            confirmLabel: 'Supprimer',
            variant: 'danger'
        });
        if (!ok) return;

        const response = await apiFetch('/api/admin/users/' + encodeURIComponent(user.id), {
            method: 'DELETE'
        });
        if (!response) return;

        toast(response.message || 'Compte supprimé.', 'success');
        // Si la page devient vide, loadUsers() revient automatiquement à la précédente
        loadUsers(currentPage);
    }

    /**
     * Copie le mot de passe provisoire affiché dans la modale vers le presse-papiers.
     */
    async function copyTemporaryPassword() {
        const value = tempPasswordEl.textContent;
        if (!value) return;

        try {
            if (navigator.clipboard && navigator.clipboard.writeText) {
                await navigator.clipboard.writeText(value);
            } else {
                // Repli pour les navigateurs sans API Clipboard : sélection + copie
                const range = document.createRange();
                range.selectNodeContents(tempPasswordEl);
                const selection = window.getSelection();
                selection.removeAllRanges();
                selection.addRange(range);
                document.execCommand('copy');
                selection.removeAllRanges();
            }
            toast('Mot de passe copié.', 'success');
        } catch (error) {
            console.error('Copie impossible :', error);
            toast('Copie impossible. Sélectionnez le mot de passe à la main.', 'warning');
        }
    }

    /**
     * Recharge la liste à partir de la page 1 (changement de filtre).
     */
    function reloadFromFilters() {
        loadUsers(1);
    }

    // --- Initialisation et événements ---

    // Création d'un compte
    createBtn.addEventListener('click', openCreateModal);

    // Envoi du formulaire de création / modification
    formEl.addEventListener('submit', submitUserForm);

    // À la fermeture de la modale de formulaire, on oublie le compte en cours d'édition
    formModalEl.addEventListener('hidden.bs.modal', function () {
        editingUserId = null;
        editingUserRole = null;
        formEl.reset();
        clearFormErrors(formEl);
    });

    // Copie du mot de passe provisoire
    copyPasswordBtn.addEventListener('click', copyTemporaryPassword);

    // Filtres : rôle, secteur et statut rechargent immédiatement la page 1
    if (roleFilter) roleFilter.addEventListener('change', reloadFromFilters);
    if (sectorFilter) sectorFilter.addEventListener('change', reloadFromFilters);
    if (statusFilter) statusFilter.addEventListener('change', reloadFromFilters);

    // Recherche : anti-rebond de 300 ms pour éviter un appel par frappe
    if (searchInput) {
        searchInput.addEventListener('input', function () {
            clearTimeout(searchTimer);
            searchTimer = setTimeout(reloadFromFilters, 300);
        });
    }

    // Réinitialiser les filtres
    if (resetFiltersBtn) {
        resetFiltersBtn.addEventListener('click', function () {
            if (searchInput) searchInput.value = '';
            if (roleFilter) roleFilter.value = '';
            if (sectorFilter) sectorFilter.value = '';
            if (statusFilter) statusFilter.value = '';
            reloadFromFilters();
        });
    }

    // Démarrage : charger les secteurs (listes déroulantes) puis la première page de comptes
    loadSectors().then(function () {
        loadUsers(1);
    });
});
