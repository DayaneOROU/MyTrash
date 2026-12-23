# MyTrash

## Membres du groupe

- AKPAMOLI Maribelle
- BALOGOUN Naïlath
- BOCO Giovania
- OROU SIME Dayane
- YAMADJAKO Maristelle

## Contexte du projet

- **Problème :** les éboueurs passent dans les quartiers sans savoir quelles poubelles sont pleines.
- **Solution :** le ménage signale « poubelle pleine » ; les éboueurs du secteur voient la liste (la plus proche en haut) et un itinéraire.
- **Cadre :** projet de cours, MVP en 4 à 5 jours, équipe de 5. Budget zéro.
- **Rôles :**
  - Super admin (web uniquement) : gère tout (secteurs, éboueurs, demande de changement de secteur, journal d'audit).
  - Admin de secteur (web et mobile) : crée et gère les éboueurs de son secteur, consulte statistiques, ménages et signalements.
  - Éboueur (un seul secteur) : consulte les signalements de son secteur, confirme le ramassage, voit la carte des ménages et la tournée optimisée, demande un changement de secteur.
  - Ménage : s'inscrit seul (position GPS obligatoire), signale une poubelle pleine, annule son signalement, modifie sa position.
- **Stack :**
  - Backend : Laravel 13, Sanctum 4, MySQL 8.4, fuseau Africa/Porto-Novo, soft delete, journal d'audit.
  - Web admin : Blade, Breeze, Tabler, Leaflet + OpenStreetMap.
  - Mobile : Flutter (`dio`, `flutter_secure_storage`, `provider`, `go_router`, `geolocator`, `flutter_map`, `latlong2`).
- **Ce que couvre le MVP :**
  - Authentification complète : connexion, inscription ménage (double étape : infos puis position), mot de passe oublié avec code à 6 chiffres, changement forcé au premier login, modification du profil.
  - Carte et itinéraire éboueur avec arrêts numérotés sur fond OpenStreetMap, tracé routier via OpenRouteService ou approximation par lignes droites.
  - Signalement « poubelle pleine » et annulation côté ménage, avec contrainte d'un seul signalement en attente par ménage.
  - Collecte côté éboueur, changement de secteur soumis à approbation super admin.
  - Tableau de bord admin avec compteurs et série quotidienne, gestion des éboueurs (création, activation/désactivation, réinitialisation mot de passe).
  - Gestion des ménages, des signalements filtrés par statut et période, et profil côté admin.

## Fonctionnement de l'API

Toutes les routes métier sont préfixées par `/api`. Authentification par **Sanctum** (token Bearer). Trois middlewares s'appliquent systématiquement dans cet ordre : `auth:sanctum` → `active` (vérifie `is_active`) → `password.changed` (interdit si `must_change_password = true`) → `role:<rôle>` (reste de l'accès).

### Authentification

| Méthode | Chemin | Rôle | Description |
|---|---|---|---|
| `POST` | `/api/auth/register` | public (ménage uniquement) | Inscription avec `name`, `email`, `password`, `latitude`, `longitude` (obligatoires), `phone`, `address_note` (optionnels). Le rôle est forcément `household`, le secteur est déduit des coordonnées. Limiteur 10/min/IP. Réponse 201 avec `token`, `user` — aucun enveloppe `data`/`message`. |
| `POST` | `/api/auth/login` | public | Connexion avec `email`, `password` (obligatoires), `device_name` (optionnel). Limiteur 10/min/IP. Retourne `token`, `token_type: "Bearer"`, `user`, `must_change_password`. |
| `POST` | `/api/auth/logout` | authentifié | Déconnexion. Supprime le jeton courant. Réponse 204 No Content. |
| `GET` | `/api/auth/me` | authentifié | Retourne l'utilisateur connecté sous la clé `user`. |
| `POST` | `/api/auth/change-password` | authentifié | Change le mot de passe (`current_password`, `password`, `password_confirmation`). Útile quand `must_change_password = true`. |

Verrouillage après 5 échecs de mot de passe : 423 avec `code: account_locked` et `locked_until` (15 min par défaut). Limiteur réseau séparé : 429 avec `code: too_many_attempts` après 10 tentatives/min/IP.

### Ménage

| Méthode | Chemin | Rôle | Description |
|---|---|---|---|
| `GET` | `/api/household/status` | household | Retourne le signalement `pending` actuel ou `null` si aucun. |
| `POST` | `/api/household/reports` | household | Crée un signalement « poubelle pleine ». Position issue du compte. 409 si déjà en attente. |
| `GET` | `/api/household/reports` | household | Historique paginé de tous les signalements (tri décroissant par date). |
| `GET` | `/api/household/reports/{report}` | household | Détail d'un signalement (404 si n'appartient pas au ménage). |
| `PATCH` | `/api/household/reports/{report}/cancel` | household | Annule un signalement (uniquement si `pending`). |
| `PATCH` | `/api/household/location` | household | Met à jour la position GPS du ménage. Recalcule le secteur. 422 si signalement en attente ou position hors secteur. |

### Éboueur

| Méthode | Chemin | Rôle | Description |
|---|---|---|---|
| `GET` | `/api/collector/reports` | collector | Signalements `pending` du secteur. Si `latitude` + `longitude` fournis : tri par distance croissante avec champ `distance_m`. Sinon tri chronologique. Paginé. |
| `POST` | `/api/collector/reports/{report}/collect` | collector | Confirme le ramassage. Passe le signalement à `collected`. 409 si déjà traité, 404 si hors secteur. |
| `GET` | `/api/collector/route` | collector | Tournée optimisée (algorithme plus-proche-enchaîné). Requiert `latitude` + `longitude` (point de départ). Retourne étapes ordonnées, `geometry` (tracé routier via OpenRouteService ou approximation), et `mode` (`road` / `approximate`). |
| `POST` | `/api/collector/location` | collector | Enregistre la position live de l'éboueur en cache 10 minutes. Non persistée en base. |
| `GET` | `/api/collector/map` | collector | Carte de tous les ménages géolocalisés du secteur (non paginé). Chaque marqueur porte un code couleur (`green` / `red`) selon présence d'un signalement en attente. |
| `GET` | `/api/collector/sector-change-requests` | collector | Mes demandes de changement de secteur, paginées. |
| `POST` | `/api/collector/sector-change-requests` | collector | Demande un changement de secteur (`to_sector_id`, `reason`). Une seule demande `pending` autorisée. |
| `GET` | `/api/collector/sectors` | collector | Listes tous les secteurs sauf le secteur actuel (sans pagination). |

### Admin de secteur

| Méthode | Chemin | Rôle | Description |
|---|---|---|---|
| `GET` | `/api/admin/stats` | sector_admin, super_admin | Compteurs globaux (nombre de ménages, éboueurs, signalements en attente, ramassés aujourd'hui). `super_admin` reçoit en plus `by_sector` (détails par secteur). |
| `GET` | `/api/admin/reports/series` | sector_admin, super_admin | Série quotidienne des signalements (`days` = 7 ou 30). Retourne `{date, pending, collected, cancelled, total}` par jour. |
| `GET` | `/api/admin/reports` | sector_admin, super_admin | Liste paginée des signalements, filtrable par `status`, `from`, `to`, `sector_id`. Cloisonné au secteur de l'admin. |
| `GET` | `/api/admin/households` | sector_admin, super_admin | Liste paginée des ménages, recherche par `search` sur nom/telephone/email. |
| `GET` | `/api/admin/households/{id}` | sector_admin, super_admin | Détail d'un ménage (read-only). |
| `GET` | `/api/admin/map` | sector_admin, super_admin | Même format que `collector/map` mais périmètre de l'admin. |
| `GET` | `/api/admin/users` | sector_admin, super_admin | Liste paginée des comptes (utilisateurs, éboueurs, etc.). |
| `POST` | `/api/admin/users` | sector_admin, super_admin | Crée un éboueur (champ `role` fixé à `collector`). Retourne le compte et un `temporary_password` unique en clair. |
| `GET` | `/api/admin/users/{id}` | sector_admin, super_admin | Détail d'un compte. |
| `PUT` | `/api/admin/users/{id}` | sector_admin, super_admin | Modifie `name`, `phone`. Super admin seul peut modifier `sector_id`. |
| `PATCH` | `/api/admin/users/{id}/activate` | sector_admin, super_admin | Active un compte. |
| `PATCH` | `/api/admin/users/{id}/deactivate` | sector_admin, super_admin | Désactive un compte. |
| `DELETE` | `/api/admin/users/{id}` | sector_admin, super_admin | Supprime un compte (soft delete). |
| `POST` | `/api/admin/users/{id}/reset-password` | sector_admin, super_admin | Réinitialise le mot de passe, retourne un nouveau mot de passe temporaire. |

### Super admin exclusif

Les routes suivantes sont exclusivement accessibles au `super_admin` :

| Méthode | Chemin | Description |
|---|---|---|
| `POST` | `/api/admin/sectors` | Crée un secteur (nom, code, description, boundary GeoJSON). |
| `PUT` | `/api/admin/sectors/{sector}` | Modifie un secteur. |
| `DELETE` | `/api/admin/sectors/{sector}` | Supprime un secteur. |
| `GET` | `/api/admin/sector-change-requests` | Liste toutes les demandes de changement de secteur (tous éboueurs). |
| `PATCH` | `/api/admin/sector-change-requests/{id}/approve` | Approuve une demande de changement. |
| `PATCH` | `/api/admin/sector-change-requests/{id}/reject` | Refuse une demande (avec `decision_note`). |
| `GET` | `/api/admin/audit-logs` | Journal d'audit complet (`?action=` pour filtrer par type d'événement). |

### Endpoints communs

| Méthode | Chemin | Rôle | Description |
|---|---|---|---|
| `GET` | `/api/sector` | tous | Secteur associé à l'utilisateur connecté (null pour super admin). |
| `POST` | `/api/device-tokens` | tous | Enregistre un jeton de notification (FCM/APNs). Upsert par `token`. |
| `DELETE` | `/api/device-tokens/{token}` | tous | Supprime un jeton de notification. |

### Format des réponses

- Succès standard : `{"message": "...", "data": {...}}` où `data` est un objet, un tableau, ou `null`.
- Listes paginées : ajout du bloc `meta` avec `current_page`, `per_page` (fixe 15), `last_page`, `total`.
- Exceptions : `POST /api/auth/login` et `register` ne contiennent ni `message` ni `data`. `POST /api/auth/logout` renvoie 204 sans corps.
- Codes d'erreur courants :
  - **401** — pas de jeton, jeton révoqué ou inconnu.
  - **403** — rôle non autorisé, mot de passe provisoire à changer (`password_change_required`), compte désactivé (`account_disabled`).
  - **404** — ressource inexistante ou hors périmètre.
  - **409** — conflit métier (déjà en attente, déjà ramassé, etc.).
  - **422** — erreur de validation ou règle métier de validation (`errors` par champ).
  - **423** — compte temporairement verrouillé (5 échecs de mot de passe).
  - **429** — trop de tentatives (limiteur réseau).
