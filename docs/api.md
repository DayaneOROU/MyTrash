# Rapport technique — API du backend Laravel MyTrash

> Établi par lecture directe du code (et non par recopie de `backend/docs/API.md`).
> Tous les chemins sont relatifs à la racine du projet. Version Laravel : **13.48.0**.
> Vérification du nombre de routes : `php artisan route:list --path=api` renvoie **45 routes**
> (dont 5 routes d'authentification sans nom), soit **45 endpoints** décrits ci-dessous,
> alors que `backend/docs/API.md` en documente **44** dans ses tableaux récapitulatifs
> (voir section 6 : `GET /api/admin/reports/series` n'y figure pas dans les tableaux).

## Conventions transverses

- Toutes les routes sont déclarées dans `backend/routes/api.php` sous le groupe global `api`
  (préfixe automatique `/api`, fourni par `withRouting(api: ...)` dans `backend/bootstrap/app.php`).
- Format de réponse commun (`backend/app/Http/Controllers/Api/Concerns/ApiResponse.php`) :
  `{"message": "...", "data": ...}` ; listes paginées : `+ "meta": {current_page, per_page, last_page, total}`.
- Pagination fixe : **15 éléments** (`paginate(15)` ou `new LengthAwarePaginator(..., 15, ...)`).
- Alias de middlewares (`backend/bootstrap/app.php`, `withMiddleware`) :
  `active` → `App\Http\Middleware\EnsureUserIsActive`,
  `password.changed` → `App\Http\Middleware\EnsurePasswordChanged`,
  `role` → `App\Http\Middleware\EnsureRole`.
- Authentification : **Sanctum** (`auth:sanctum`), expiration `null`
  (`backend/config/sanctum.php:53`) ; `statefulApi()` est activé (sessions du panneau web).
- Rôles (`backend/app/Enums/Role.php`) : `super_admin`, `sector_admin`, `collector`, `household`.
- Statuts de signalement (`backend/app/Enums/ReportStatus.php`) : `pending`, `collected`, `cancelled`.
- Statuts de demande de secteur (`backend/app/Enums/ChangeRequestStatus.php`) : `pending`, `approved`, `rejected`.
- Plateformes de jeton d'appareil (`backend/app/Enums/Platform.php`) : `android`, `ios`.
- Dates : `toIso8601String()` partout (fuseau `APP_TIMEZONE=Africa/Porto-Novo`).
- Erreurs 422 : structure Laravel standard `{"message": "...", "errors": {"champ": ["..."]}}`.

---

## 1. Tableau récapitulatif des endpoints

Colonne « Middlewares » : liste exacte, **dans l'ordre d'exécution**, obtenue via
`php artisan route:list --path=api --json` (le groupe global `api` est omis). Les 5 routes
d'authentification n'ont **aucun** `->name(...)` dans `backend/routes/api.php`.

| Méthode | URI complète | Nom de route | Rôle(s) autorisé(s) | Middlewares appliqués | Contrôleur + méthode | Fichier du contrôleur |
|---|---|---|---|---|---|---|
| POST | /api/auth/register | *(aucun)* | public | `throttle:register` | `AuthController@register` | `backend/app/Http/Controllers/Api/AuthController.php` |
| POST | /api/auth/login | *(aucun)* | public | `throttle:login` | `AuthController@login` | `backend/app/Http/Controllers/Api/AuthController.php` |
| POST | /api/auth/logout | *(aucun)* | authentifié (tous rôles) | `auth:sanctum` → `active` | `AuthController@logout` | `backend/app/Http/Controllers/Api/AuthController.php` |
| GET | /api/auth/me | *(aucun)* | authentifié (tous rôles) | `auth:sanctum` → `active` | `AuthController@me` | `backend/app/Http/Controllers/Api/AuthController.php` |
| POST | /api/auth/change-password | *(aucun)* | authentifié (tous rôles) | `auth:sanctum` → `active` | `AuthController@changePassword` | `backend/app/Http/Controllers/Api/AuthController.php` |
| POST | /api/household/reports | household.reports.store | household | `auth:sanctum` → `active` → `password.changed` → `role:household` | `Household\ReportController@store` | `backend/app/Http/Controllers/Api/Household/ReportController.php` |
| GET | /api/household/reports | household.reports.index | household | `auth:sanctum` → `active` → `password.changed` → `role:household` | `Household\ReportController@index` | `backend/app/Http/Controllers/Api/Household/ReportController.php` |
| GET | /api/household/reports/{report} | household.reports.show | household | `auth:sanctum` → `active` → `password.changed` → `role:household` | `Household\ReportController@show` | `backend/app/Http/Controllers/Api/Household/ReportController.php` |
| PATCH | /api/household/reports/{report}/cancel | household.reports.cancel | household | `auth:sanctum` → `active` → `password.changed` → `role:household` | `Household\ReportController@cancel` | `backend/app/Http/Controllers/Api/Household/ReportController.php` |
| GET | /api/household/status | household.status | household | `auth:sanctum` → `active` → `password.changed` → `role:household` | `Household\ReportController@status` | `backend/app/Http/Controllers/Api/Household/ReportController.php` |
| PATCH | /api/household/location | household.location.update | household | `auth:sanctum` → `active` → `password.changed` → `role:household` | `Household\LocationController@update` | `backend/app/Http/Controllers/Api/Household/LocationController.php` |
| GET | /api/collector/reports | collector.reports.index | collector | `auth:sanctum` → `active` → `password.changed` → `role:collector` | `Collector\ReportController@index` | `backend/app/Http/Controllers/Api/Collector/ReportController.php` |
| POST | /api/collector/reports/{report}/collect | collector.reports.collect | collector | `auth:sanctum` → `active` → `password.changed` → `role:collector` | `Collector\ReportController@collect` | `backend/app/Http/Controllers/Api/Collector/ReportController.php` |
| GET | /api/collector/route | collector.route.index | collector | `auth:sanctum` → `active` → `password.changed` → `role:collector` | `Collector\RouteController@index` | `backend/app/Http/Controllers/Api/Collector/RouteController.php` |
| POST | /api/collector/location | collector.location.store | collector | `auth:sanctum` → `active` → `password.changed` → `role:collector` | `Collector\ReportController@updateLocation` | `backend/app/Http/Controllers/Api/Collector/ReportController.php` |
| GET | /api/collector/sectors | collector.sectors.index | collector | `auth:sanctum` → `active` → `password.changed` → `role:collector` | `Collector\SectorController@index` | `backend/app/Http/Controllers/Api/Collector/SectorController.php` |
| GET | /api/collector/sector-change-requests | collector.sector-change-requests.index | collector | `auth:sanctum` → `active` → `password.changed` → `role:collector` | `Collector\SectorChangeRequestController@index` | `backend/app/Http/Controllers/Api/Collector/SectorChangeRequestController.php` |
| POST | /api/collector/sector-change-requests | collector.sector-change-requests.store | collector | `auth:sanctum` → `active` → `password.changed` → `role:collector` | `Collector\SectorChangeRequestController@store` | `backend/app/Http/Controllers/Api/Collector/SectorChangeRequestController.php` |
| GET | /api/collector/map | collector.map | collector | `auth:sanctum` → `active` → `password.changed` → `role:collector` | `MapController@index` | `backend/app/Http/Controllers/Api/MapController.php` |
| GET | /api/admin/stats | admin.stats | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\StatsController@index` | `backend/app/Http/Controllers/Api/Admin/StatsController.php` |
| GET | /api/admin/reports | admin.reports.index | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\ReportController@index` | `backend/app/Http/Controllers/Api/Admin/ReportController.php` |
| GET | /api/admin/reports/series | admin.reports.series | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\ReportController@series` | `backend/app/Http/Controllers/Api/Admin/ReportController.php` |
| GET | /api/admin/households | admin.households.index | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\HouseholdController@index` | `backend/app/Http/Controllers/Api/Admin/HouseholdController.php` |
| GET | /api/admin/households/{household} | admin.households.show | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\HouseholdController@show` | `backend/app/Http/Controllers/Api/Admin/HouseholdController.php` |
| GET | /api/admin/map | admin.map | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `MapController@index` | `backend/app/Http/Controllers/Api/MapController.php` |
| GET | /api/admin/users | admin.users.index | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\UserController@index` | `backend/app/Http/Controllers/Api/Admin/UserController.php` |
| POST | /api/admin/users | admin.users.store | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\UserController@store` | `backend/app/Http/Controllers/Api/Admin/UserController.php` |
| GET | /api/admin/users/{user} | admin.users.show | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\UserController@show` | `backend/app/Http/Controllers/Api/Admin/UserController.php` |
| PUT | /api/admin/users/{user} | admin.users.update | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\UserController@update` | `backend/app/Http/Controllers/Api/Admin/UserController.php` |
| PATCH | /api/admin/users/{user}/activate | admin.users.activate | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\UserController@activate` | `backend/app/Http/Controllers/Api/Admin/UserController.php` |
| PATCH | /api/admin/users/{user}/deactivate | admin.users.deactivate | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\UserController@deactivate` | `backend/app/Http/Controllers/Api/Admin/UserController.php` |
| DELETE | /api/admin/users/{user} | admin.users.destroy | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\UserController@destroy` | `backend/app/Http/Controllers/Api/Admin/UserController.php` |
| POST | /api/admin/users/{user}/reset-password | admin.users.reset-password | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\UserController@resetPassword` | `backend/app/Http/Controllers/Api/Admin/UserController.php` |
| GET | /api/admin/sectors | admin.sectors.index | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\SectorController@index` | `backend/app/Http/Controllers/Api/Admin/SectorController.php` |
| GET | /api/admin/sectors/{sector} | admin.sectors.show | super_admin, sector_admin | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` | `Admin\SectorController@show` | `backend/app/Http/Controllers/Api/Admin/SectorController.php` |
| POST | /api/admin/sectors | admin.sectors.store | **super_admin** | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` → `role:super_admin` | `Admin\SectorController@store` | `backend/app/Http/Controllers/Api/Admin/SectorController.php` |
| PUT | /api/admin/sectors/{sector} | admin.sectors.update | **super_admin** | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` → `role:super_admin` | `Admin\SectorController@update` | `backend/app/Http/Controllers/Api/Admin/SectorController.php` |
| DELETE | /api/admin/sectors/{sector} | admin.sectors.destroy | **super_admin** | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` → `role:super_admin` | `Admin\SectorController@destroy` | `backend/app/Http/Controllers/Api/Admin/SectorController.php` |
| GET | /api/admin/sector-change-requests | admin.sector-change-requests.index | **super_admin** | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` → `role:super_admin` | `Admin\SectorChangeRequestController@index` | `backend/app/Http/Controllers/Api/Admin/SectorChangeRequestController.php` |
| PATCH | /api/admin/sector-change-requests/{sectorChangeRequest}/approve | admin.sector-change-requests.approve | **super_admin** | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` → `role:super_admin` | `Admin\SectorChangeRequestController@approve` | `backend/app/Http/Controllers/Api/Admin/SectorChangeRequestController.php` |
| PATCH | /api/admin/sector-change-requests/{sectorChangeRequest}/reject | admin.sector-change-requests.reject | **super_admin** | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` → `role:super_admin` | `Admin\SectorChangeRequestController@reject` | `backend/app/Http/Controllers/Api/Admin/SectorChangeRequestController.php` |
| GET | /api/admin/audit-logs | admin.audit-logs.index | **super_admin** | `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin` → `role:super_admin` | `Admin\AuditLogController@index` | `backend/app/Http/Controllers/Api/Admin/AuditLogController.php` |
| GET | /api/sector | sector.mine | aucun filtre de rôle (authentifié) | `auth:sanctum` → `active` → `password.changed` | `Admin\SectorController@mine` | `backend/app/Http/Controllers/Api/Admin/SectorController.php` |
| POST | /api/device-tokens | device-tokens.store | aucun filtre de rôle (authentifié) | `auth:sanctum` → `active` → `password.changed` | `DeviceTokenController@store` | `backend/app/Http/Controllers/Api/DeviceTokenController.php` |
| DELETE | /api/device-tokens/{token} | device-tokens.destroy | aucun filtre de rôle (authentifié) | `auth:sanctum` → `active` → `password.changed` | `DeviceTokenController@destroy` | `backend/app/Http/Controllers/Api/DeviceTokenController.php` |

Contraintes de paramètres déclarées dans les routes (`->whereNumber(...)`) :
`{report}` (household ×2, collector ×1), `{household}` (×1), `{user}` (×6), `{sector}` (×3),
`{sectorChangeRequest}` (×2) sont **numériques** ; `{token}` (device-tokens) accepte tout
(`->where('token', '.*')`) afin de tolérer les jetons contenant `/`.

---

## 2. Fiches détaillées par endpoint (ordre de `backend/routes/api.php`)

### 2.1 `POST /api/auth/register` — inscription d'un ménage

- Nom de route : *(aucun)* — Rôle : public — Middlewares : `throttle:register`
 (limiteur `register` : `Limit::perMinute(10)` par IP, `backend/app/Providers/AppServiceProvider.php:33`).
- Contrôleur : `AuthController@register` — `backend/app/Http/Controllers/Api/AuthController.php`.
- Entrées (`backend/app/Http/Requests/Auth/RegisterRequest.php`) :
  `name` string **requis** max:255 · `email` string **requis** `email` max:255 `unique:users,email` ·
  `phone` string optionnel max:30 · `password` string **requis** `confirmed`,
  `Password::min(8)->letters()->numbers()` · `latitude` numeric **requis** between:-90,90 ·
  `longitude` numeric **requis** between:-180,180 · `address_note` string optionnel max:255 ·
  `device_name` string optionnel max:100 (défaut appliqué dans le contrôleur : `'mobile'`).
  `role_id`/`sector_id` envoyés par le client sont **ignorés** (seul `validated()` est utilisé).
- Succès : **201** `{"token": "<id|plainText>", "token_type": "Bearer", "user": UserResource}`.
  `UserResource` (`backend/app/Http/Resources/UserResource.php`) : `id, name, email, phone, role,
  sector{id,name,code}|null, latitude, longitude, address_note, is_active, must_change_password, last_login_at`.
- Erreurs : **422** validation (messages FR du FormRequest) ; **422**
  `errors.latitude = ["Votre position est hors des secteurs couverts."]` (levée par
  `ValidationException::withMessages` si `SectorLocator::find()` renvoie `null`) ;
  **429** `{"message": "Trop de tentatives. Réessayez dans une minute.", "code": "too_many_attempts"}` ;
  **500** si le rôle `household` n'existe pas (`Role::...->firstOrFail()`).
- Services : `SectorLocator::find()` (`backend/app/Services/SectorLocator.php`),
  `AuditLogger::log()` (`backend/app/Services/AuditLogger.php`).
- Modèles : `users` (création + `refresh()`), `roles` (lecture), `sectors` (lecture),
  `personal_access_tokens` (création), `audit_logs` (écriture).
- Audit : événement **`auth.register`**, `auditable = App\Models\User#id`,
  `new_values = {email, role: "household", sector_id}`.
- Note : `refresh()` est nécessaire car `is_active` et `must_change_password` sont des défauts SQL.

### 2.2 `POST /api/auth/login` — connexion (API mobile)

- Nom de route : *(aucun)* — Rôle : public — Middlewares : `throttle:login`
  (limiteur `login` : `Limit::perMinute(10)` par couple `email|ip`,
  `backend/app/Providers/AppServiceProvider.php:21`).
- Contrôleur : `AuthController@login` — `backend/app/Http/Controllers/Api/AuthController.php`.
- Entrées (`LoginRequest`) : `email` **requis** string email max:255 · `password` **requis** string ·
  `device_name` optionnel string max:100 (défaut `'mobile'`).
- Succès : **200** `{"token", "token_type": "Bearer", "user": UserResource, "must_change_password": bool}`.
- Erreurs :
  **423** `{"message": "Compte temporairement verrouillé.", "code": "account_locked", "locked_until": "<ISO8601|null>"}` ;
  **403** `{"message": "Compte désactivé.", "code": "account_disabled"}` (compte supprimé logiquement ou `is_active = false`) ;
  **403** `{"message": "Accès réservé aux administrateurs.", "code": "forbidden_role"}` — branche présente
  mais **jamais atteinte en API** : `LoginService::attempt()` est appelé sans `$allowedRoles`
  (`AuthController.php:84`), donc `LoginStatus::Forbidden` ne peut pas être retourné ici ;
  **401** `{"message": "Identifiants invalides."}` ; **422** validation ; **429** idem `register`.
- Services : `LoginService::attempt(email, password, request)` (préfixe d'événement par défaut `auth`),
  `LoginResult` (`backend/app/Services/LoginResult.php`).
- Modèles : `users` (`withTrashed()`, lecture + mise à jour de `failed_login_attempts`,
  `locked_until`, `last_login_at`), `personal_access_tokens` (création), `audit_logs` (écriture).
- Audit : **`auth.login.success`** (`new_values {email}`), **`auth.login.failed`**
  (`{email}` ou `{email, failed_login_attempts}` ou `{email, reason: "role_not_allowed"}`),
  **`auth.login.locked`** (`{email, locked_until}`).
- Notes : verrouillage après `MYTRASH_LOGIN_MAX_ATTEMPTS` (défaut 5) échecs, pour
  `MYTRASH_LOGIN_LOCK_MINUTES` (défaut 15) — `backend/config/mytrash.php`.
  Le compte désactivé est signalé **avant** la vérification du mot de passe côté API
  (`checkDisabledAfterPassword = false`), donc l'existence du compte est divulguée.

### 2.3 `POST /api/auth/logout` — déconnexion

- Nom de route : *(aucun)* — Rôle : authentifié — Middlewares : `auth:sanctum` → `active`.
- Contrôleur : `AuthController@logout`.
- Entrées : aucune.
- Succès : **204** sans corps (`response()->noContent()`).
- Erreurs : **401** `{"message": "Unauthenticated."}` (middleware `auth:sanctum`) ;
  **403** `{"message": "Compte désactivé.", "code": "account_disabled"}`.
- Modèles : `personal_access_tokens` (suppression du jeton courant uniquement).
- Audit : **aucun** (contrairement à la déconnexion web `auth.web.logout`) — voir §6.

### 2.4 `GET /api/auth/me` — profil courant

- Nom de route : *(aucun)* — Middlewares : `auth:sanctum` → `active`.
- Contrôleur : `AuthController@me`.
- Succès : **200** `{"user": UserResource}`.
- Erreurs : **401**, **403** (`active`).
- Modèles : `users` (lecture avec `role`, `sector`). Audit : aucun.

### 2.5 `POST /api/auth/change-password` — changement de mot de passe

- Nom de route : *(aucun)* — Middlewares : `auth:sanctum` → `active`. **Non** protégé par
  `password.changed` (c'est l'endpoint qui lève le drapeau).
- Contrôleur : `AuthController@changePassword`.
- Entrées (`ChangePasswordRequest`) : `current_password` **requis** string ·
  `password` **requis** string `confirmed` `different:current_password`
  `Password::min(8)->letters()->numbers()`.
- Succès : **200** `{"message": "Mot de passe mis à jour.", "user": UserResource}`.
- Erreurs : **422** validation (messages FR : « Le mot de passe actuel est obligatoire. »,
  « Le mot de passe doit contenir au moins 8 caractères. », etc.) ; **422**
  `errors.current_password = ["Le mot de passe actuel est incorrect."]` ; **401**, **403** (`active`).
- Modèles : `users` (`password`, `must_change_password = false`), `personal_access_tokens`
  (suppression de **tous les autres** jetons), `audit_logs` (écriture).
- Audit : **`auth.password.changed`**, `new_values {email, sessions_revoked: true}`.

### 2.6 `POST /api/household/reports` — créer un signalement

- Nom de route : `household.reports.store` — Rôle : `household` —
  Middlewares : `auth:sanctum` → `active` → `password.changed` → `role:household`.
- Contrôleur : `Household\ReportController@store` —
  `backend/app/Http/Controllers/Api/Household/ReportController.php`.
- Entrées : **aucune** (corps ignoré). Les coordonnées et le `sector_id` sont repris du compte
  ménage (`ReportController.php:49-58`).
- Succès : **201** `data = Report` :
  `{id, status: "pending", latitude, longitude, sector{id,name,code}|null, reported_at, collected_at: null, collector: null}`.
- Erreurs : **409** `{"message": "Vous avez déjà un signalement en attente."}` (défaut de
  `ApiResponse::invalid()`, aussi renvoyé en cas de violation de l'index unique
  `pending_household_id` → code SQL 1062) ; **422**
  `{"message": "Votre position n'est pas encore enregistrée dans un secteur."}` ;
  **401**, **403** (`active`, `password.changed`, `role`).
- Services : `AuditLogger::log()`. Modèles : `users` (lecture verrouillée `lockForUpdate`),
  `reports` (création), `sectors` (lecture via `load`), `audit_logs` (écriture).
- Audit : **`report.created`**, `new_values {sector_id, latitude, longitude}`.
- Note : un seul signalement `pending` par ménage, garanti par transaction + `lockForUpdate`
  et par l'index unique sur `reports.pending_household_id`
  (`backend/database/migrations/2026_12_16_000003_create_reports_table.php`).

### 2.7 `GET /api/household/reports` — historique du ménage

- Nom de route : `household.reports.index` — Rôle : `household` — mêmes middlewares que §2.6.
- Contrôleur : `Household\ReportController@index`.
- Entrées : `page` (pagination Laravel, défaut 1, 15 par page).
- Succès : **200** `{"message": "Historique des signalements.", "data": [Report...], "meta": {...}}`
  trié `reported_at DESC`, `id DESC`.
- Erreurs : **401**, **403**. Modèles : `reports` (lecture), `sectors`, `users` (collector). Audit : aucun.

### 2.8 `GET /api/household/reports/{report}` — détail d'un signalement

- Nom de route : `household.reports.show` — Rôle : `household` — mêmes middlewares.
- Contrôleur : `Household\ReportController@show` (`{report}` numérique).
- Succès : **200** `{"message": "Signalement récupéré.", "data": Report}`.
- Erreurs : **404** `{"message": "No query results for model [App\\Models\\Report] <id>"}`
  (`findOrFail` filtré sur `household_id` : le signalement d'un autre ménage est introuvable) ;
  **401**, **403**.

### 2.9 `PATCH /api/household/reports/{report}/cancel` — annuler

- Nom de route : `household.reports.cancel` — Rôle : `household` — mêmes middlewares.
- Contrôleur : `Household\ReportController@cancel`. Entrées : aucune.
- Succès : **200** `{"message": "Signalement annulé.", "data": Report}` (`status = "cancelled"`).
- Erreurs : **404** `{"message": "Signalement introuvable.", "data": null}` (corps `ApiResponse::ok(..., 404)`) ;
  **409** `{"message": "Seul un signalement en attente peut être annulé."}` ; **401**, **403**.
- Modèles : `reports` (`status`, `pending_household_id = null`), `audit_logs`.
- Audit : **`report.cancelled`**, `old {status: "pending"}` → `new {status: "cancelled"}`.

### 2.10 `GET /api/household/status` — état de l'écran d'accueil

- Nom de route : `household.status` — Rôle : `household` — mêmes middlewares.
- Contrôleur : `Household\ReportController@status`. Entrées : aucune.
- Succès : **200** `{"message": "Un signalement est en attente." | "Aucun signalement en attente.",
  "data": Report | null}`. Erreurs : **401**, **403**. Modèles : `reports`, `sectors`. Audit : aucun.

### 2.11 `PATCH /api/household/location` — déménagement du ménage

- Nom de route : `household.location.update` — Rôle : `household` — mêmes middlewares.
- Contrôleur : `Household\LocationController@update` —
  `backend/app/Http/Controllers/Api/Household/LocationController.php`.
- Entrées (validation inline, `LocationController.php:31-39`) : `latitude` **requis** numeric
  between:-90,90 · `longitude` **requis** numeric between:-180,180.
- Succès : **200** `{"message": "Position mise à jour.", "data": {"latitude", "longitude", "sector": {id,name,code}}}`.
- Erreurs : **422** `{"message": "Votre position est hors des secteurs couverts.",
  "errors": {"latitude": ["Votre position est hors des secteurs couverts."]}}` ;
  **422** `{"message": "Impossible de changer de position : un signalement est en attente.",
  "errors": {"latitude": ["Un signalement est en attente."]}}` ; **422** validation (messages FR) ;
  **401**, **403**.
- Services : `SectorLocator::find()`, `AuditLogger::log()`.
- Modèles : `users` (verrou `lockForUpdate` puis `latitude`, `longitude`, `sector_id`),
  `reports` (lecture verrouillée), `audit_logs`.
- Audit : **`household.location.updated`**, `old {latitude, longitude, sector_id}` →
  `new {latitude, longitude, sector_id}`.

### 2.12 `GET /api/collector/reports` — signalements en attente du secteur

- Nom de route : `collector.reports.index` — Rôle : `collector` —
  Middlewares : `auth:sanctum` → `active` → `password.changed` → `role:collector`.
- Contrôleur : `Collector\ReportController@index` —
  `backend/app/Http/Controllers/Api/Collector/ReportController.php`.
- Entrées : `latitude` optionnel numeric between:-90,90 · `longitude` optionnel numeric
  between:-180,180 · `page` (défaut 1). Si **les deux** coordonnées sont fournies, `distance_m` est
  ajouté et le tri est par distance croissante ; sinon tri `reported_at DESC`.
- Succès : **200** paginé `{"message": "Signalements en attente.", "data": [{id, household{name,phone}|null,
  latitude, longitude, distance_m: int|null, created_at}], "meta": {...}}`.
- Erreurs : **422** `{"message": "Aucun secteur associé à votre compte."}` (éboueur sans secteur) ;
  **422** validation ; **401**, **403**.
- Services : `GeoDistance::meters()` (`backend/app/Services/GeoDistance.php`).
- Modèles : `reports` (lecture), `users` (ménage). Audit : aucun.
- Note : pagination **manuelle** (`manualPaginate`, `ReportController.php:153`) car le tri est fait
  en mémoire après calcul des distances.

### 2.13 `POST /api/collector/reports/{report}/collect` — confirmer le ramassage

- Nom de route : `collector.reports.collect` — Rôle : `collector` — mêmes middlewares que §2.12.
- Contrôleur : `Collector\ReportController@collect`. Entrées : aucune.
- Succès : **200** `{"message": "Ramassage confirmé.", "data": {id, status: "collected", collected_at, collected_by}}`.
- Erreurs : **404** `{"message": "Signalement introuvable dans votre secteur.", "data": null}`
  (filtre `sector_id` appliqué dans la requête) ; **409** `{"message": "Ce signalement n'est plus en attente."}` ;
  **401**, **403**.
- Modèles : `reports` (`status`, `collected_at`, `collected_by`, `pending_household_id = null`), `audit_logs`.
- Audit : **`report.collected`**, `old {status: "pending"}` →
  `new {status: "collected", household_id, sector_id}`.

### 2.14 `GET /api/collector/route` — tournée optimisée

- Nom de route : `collector.route.index` — Rôle : `collector` — mêmes middlewares que §2.12.
- Contrôleur : `Collector\RouteController@index` —
  `backend/app/Http/Controllers/Api/Collector/RouteController.php`.
- Entrées (validation inline) : `latitude` **requis** numeric between:-90,90 ·
  `longitude` **requis** numeric between:-180,180 (messages FR : « Votre position est nécessaire
  pour calculer la tournée. »).
- Succès : **200**
  `{"message": "Tournée calculée.",
  "data": {"start": {latitude, longitude},
           "steps": [{step, id, household{name,phone}|null, latitude, longitude,
                      distance_from_previous_m, created_at}],
           "count": int, "total_m": int,
           "geometry": [[latitude, longitude], ...], "mode": "road" | "approximate"}}`.
- Erreurs : **422** `{"message": "Aucun secteur associé à votre compte."}` ; **422** validation ;
  **401**, **403**. Aucune erreur 500 possible en cas d'échec du service de routage
  (repli silencieux).
- Services : `GeoDistance::meters()` (distances des étapes, à vol d'oiseau) et
  `RoadRoute::forPoints()` (`backend/app/Services/RoadRoute.php`) pour `geometry`/`mode`.
  `RoadRoute` appelle `POST https://api.heigit.org/openrouteservice/v2/directions/driving-car/geojson`
  avec la clé `config('services.ors.key')` (`ORS_API_KEY`), par lots de 50 points maximum,
  budget total 10 s.
- Modèles : `reports` (lecture), `users` (ménage). Audit : aucun.
- Note : `total_m` et `distance_from_previous_m` **restent orthodromiques** ; seul `geometry`
  reflète le réseau routier.

### 2.15 `POST /api/collector/location` — position live de l'éboueur

- Nom de route : `collector.location.store` — Rôle : `collector` — mêmes middlewares que §2.12.
- Contrôleur : `Collector\ReportController@updateLocation`. Entrées : `latitude` **requis** numeric
  between:-90,90 · `longitude` **requis** numeric between:-180,180 (aucun message personnalisé).
- Succès : **200** `{"message": "Position enregistrée.", "data": {latitude, longitude, expires_in_minutes: 10}}`.
- Erreurs : **422** validation ; **401**, **403**.
- Modèles : **aucun** — écriture en cache uniquement : clé `collector_location:{user_id}`,
  valeur `{latitude, longitude, recorded_at}`, TTL 10 minutes
  (`ReportController.php:22-23, 133-141`), via `CACHE_STORE` (défaut `database`).
- Audit : aucun. **Aucune route ne relit cette valeur** (voir §7).

### 2.16 `GET /api/collector/sectors` — secteurs disponibles pour une mutation

- Nom de route : `collector.sectors.index` — Rôle : `collector` — mêmes middlewares que §2.12.
- Contrôleur : `Collector\SectorController@index` —
  `backend/app/Http/Controllers/Api/Collector/SectorController.php`. Entrées : aucune.
- Succès : **200** `{"message": "Secteurs disponibles.", "data": [{id, name, code}, ...]}` —
  tous les secteurs **sauf** celui de l'éboueur (`SectorController.php:23`), triés par `name`.
  Un éboueur sans secteur voit tous les secteurs.
- Erreurs : **401**, **403**. Modèles : `sectors` (lecture). Audit : aucun.

### 2.17 `GET /api/collector/sector-change-requests` — demandes de l'éboueur

- Nom de route : `collector.sector-change-requests.index` — Rôle : `collector` — mêmes middlewares.
- Contrôleur : `Collector\SectorChangeRequestController@index` —
  `backend/app/Http/Controllers/Api/Collector/SectorChangeRequestController.php`. Entrées : `page`.
- Succès : **200** paginé de
  `{id, status, from_sector{...}|null, to_sector{...}|null, reason, decision_note, decided_at,
  decided_by{id,name}|null, created_at}`.
- Erreurs : **401**, **403**. Modèles : `sector_change_requests`, `sectors`, `users`. Audit : aucun.

### 2.18 `POST /api/collector/sector-change-requests` — créer une demande

- Nom de route : `collector.sector-change-requests.store` — Rôle : `collector` — mêmes middlewares.
- Contrôleur : `Collector\SectorChangeRequestController@store`.
- Entrées : `to_sector_id` **requis** integer `exists:sectors,id` ·
  `reason` optionnel string max:500 (messages FR dédiés).
- Succès : **201** `{"message": "Demande envoyée.", "data": {…}}` (même projection que §2.17).
- Erreurs : **422** `{"message": "Aucun secteur associé à votre compte."}` ;
  **422** `{"message": "Le secteur cible doit être différent de votre secteur actuel."}` ;
  **409** `{"message": "Vous avez déjà une demande en attente."}` (contrôle explicite + filet SQL 1062) ;
  **422** validation ; **401**, **403**.
- Modèles : `sector_change_requests` (création, `pending_user_id = user_id`), `users`
  (verrou `lockForUpdate`), `audit_logs`.
- Audit : **`sector_change_request.created`**, `new_values {from_sector_id, to_sector_id}`.

### 2.19 `GET /api/collector/map` — carte des ménages du secteur

- Nom de route : `collector.map` — Rôle : `collector` — mêmes middlewares.
- Contrôleur : `MapController@index` — `backend/app/Http/Controllers/Api/MapController.php`.
  Entrées : aucune (le filtre `sector_id` en query n'est appliqué qu'au `super_admin`).
- Succès : **200** `{"message": "Carte des ménages.", "data": [{id, name, latitude, longitude,
  sector{id,name,code}|null, color: "green"|"red", has_pending_report: bool}, ...]}` —
  **non paginé**, ménages ayant des coordonnées uniquement.
- Erreurs : **401**, **403**. Modèles : `users` (ménages), `reports` (identifiants en attente), `sectors`.
- Note : pour un éboueur sans secteur, `->where('sector_id', null)` devient `is null` → liste vide.
### 2.20 `GET /api/admin/stats` — compteurs du tableau de bord

- Nom de route : `admin.stats` — Rôles : `super_admin`, `sector_admin` —
  Middlewares : `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin`.
- Contrôleur : `Admin\StatsController@index` —
  `backend/app/Http/Controllers/Api/Admin/StatsController.php`. Entrées : **aucune**.
- Succès : **200** `{"message": "Statistiques.", "data": {
  households: int, collectors: int, pending_reports: int, collected_today: int,
  by_sector: [{sector_id, sector_name, sector_code, households, collectors, pending_reports,
  collected_today}]}}`. `by_sector` est **présent uniquement pour un `super_admin`**
  (`StatsController.php:54-56`), absent (clé non émise) pour un `sector_admin`.
- Erreurs : **401**, **403**. Modèles : `users`, `reports`, `sectors` (lecture).
- Note : cloisonnement par `actingSectorId()` (`backend/app/Http/Controllers/Api/Concerns/AdminScope.php`).

### 2.21 `GET /api/admin/reports` — liste des signalements

- Nom de route : `admin.reports.index` — Rôles admin — mêmes middlewares que §2.20.
- Contrôleur : `Admin\ReportController@index` —
  `backend/app/Http/Controllers/Api/Admin/ReportController.php`.
- Entrées : `status` optionnel `Rule::enum(ReportStatus::class)` · `sector_id` optionnel integer
  `exists:sectors,id` · `from` optionnel `date` · `to` optionnel `date` `after_or_equal:from`.
- Succès : **200** paginé de `{id, status, latitude, longitude, reported_at, collected_at,
  household{id,name,email,phone}|null, sector{id,name,code}|null, collector{id,name}|null}`.
- Erreurs : **422** validation ; **401**, **403**. Modèles : `reports`, `users`, `sectors`.
- Note : pour un `sector_admin`, un `sector_id` demandé est **ignoré** au profit du sien
  (`ReportController.php:94`).

### 2.22 `GET /api/admin/reports/series` — série quotidienne

- Nom de route : `admin.reports.series` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\ReportController@series`.
- Entrées : `days` optionnel integer `in:7,30` (défaut **7** appliqué dans le contrôleur) ·
  `sector_id` optionnel integer `exists:sectors,id`.
- Succès : **200** `{"message": "Série quotidienne des signalements.", "data": [{date: "YYYY-MM-DD",
  pending: int, collected: int, cancelled: int, total: int}, ...]}` — un élément par jour, du plus
  ancien au plus récent, jours vides à 0.
- Erreurs : **422** validation ; **401**, **403**. Modèles : `reports` (une seule requête groupée
  `DATE(reported_at)` + `status`).
- Note : route déclarée **avant** `reports/{...}` dans `backend/routes/api.php` pour éviter la collision.

### 2.23 `GET /api/admin/households` — liste des ménages

- Nom de route : `admin.households.index` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\HouseholdController@index` —
  `backend/app/Http/Controllers/Api/Admin/HouseholdController.php`.
- Entrées : `sector_id` optionnel integer `exists:sectors,id` · `search` optionnel string max:100
  (LIKE sur `name`, `email`, `phone`).
- Succès : **200** paginé de `{id, name, email, phone, address_note, latitude, longitude, is_active,
  sector{...}|null, pending_reports_count, created_at}`.
- Erreurs : **422** validation ; **401**, **403**. Modèles : `users`, `reports` (`withCount`), `sectors`.

### 2.24 `GET /api/admin/households/{household}` — détail d'un ménage

- Nom de route : `admin.households.show` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\HouseholdController@show` (`{household}` numérique). Entrées : aucune.
- Succès : **200** `{"message": "Ménage.", "data": {…, reports_count, last_login_at}}` (projection
  détaillée : deux champs de plus qu'en §2.23).
- Erreurs : **404** `No query results for model [App\Models\User] <id>` — `findOrFail` filtré sur
  `sector_id` pour un `sector_admin` (hors périmètre = 404, pas 403) ; **401**, **403**.

### 2.25 `GET /api/admin/map` — carte des ménages

- Nom de route : `admin.map` — Rôles admin — mêmes middlewares.
- Contrôleur : `MapController@index` (contrôleur partagé avec §2.19).
- Entrées : `sector_id` optionnel (query brute `(int) $request->query('sector_id')`,
  **sans validation `exists`**), pris en compte **seulement** pour un `super_admin`
  (`MapController.php:34`).
- Succès : **200** identique à §2.19 (`color`, `has_pending_report`).
- Erreurs : **401**, **403**. Modèles : `users`, `reports`, `sectors`.

### 2.26 `GET /api/admin/users` — liste des comptes

- Nom de route : `admin.users.index` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\UserController@index` —
  `backend/app/Http/Controllers/Api/Admin/UserController.php`.
- Entrées : `role` optionnel `Rule::enum(RoleEnum::class)` (les 4 rôles) · `sector_id` optionnel
  integer `exists:sectors,id` · `is_active` optionnel boolean · `search` optionnel string max:100.
- Succès : **200** paginé de `{id, name, email, phone, role, sector{...}|null, is_active,
  must_change_password, created_by, last_login_at, created_at}`.
- Erreurs : **422** validation ; **401**, **403**. Modèles : `users`, `roles`, `sectors`.

### 2.27 `POST /api/admin/users` — création d'un compte

- Nom de route : `admin.users.store` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\UserController@store`.
- Entrées : `name` **requis** string max:255 · `email` **requis** string email max:255
  `unique:users,email` · `phone` optionnel string max:30 · `role` **requis** string
  `Rule::in(['sector_admin', 'collector'])` · `sector_id` optionnel integer `exists:sectors,id`
  (**ignoré** et forcé au secteur de l'acteur pour un `sector_admin`).
- Succès : **201** `{"message": "Compte créé.", "data": {"user": {…}, "temporary_password": "<12 caractères>"}}`.
- Erreurs : **403** `{"message": "Vous ne pouvez créer que des éboueurs."}` (`sector_admin`
  demandant un `sector_admin`) ; **422** `{"message": "Aucun secteur associé à votre compte."}` ;
  **422** `{"message": "Le secteur est obligatoire pour ce rôle.",
  "errors": {"sector_id": ["Le secteur est obligatoire pour ce rôle."]}}` (`super_admin` sans
  `sector_id`) ; **422** validation ; **401**, **403**.
- Modèles : `users` (création, `must_change_password = true`, `created_by`), `roles` (lecture),
  `audit_logs`.
- Audit : **`user.created`**, `new_values {email, role, sector_id}`.
- Note : `sector_admin` et `collector` sont les seuls rôles créables (`MANAGEABLE_ROLES`,
  `UserController.php:23`) ; aucun e-mail n'est envoyé.

### 2.28 `GET /api/admin/users/{user}` — détail d'un compte

- Nom de route : `admin.users.show` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\UserController@show` (`{user}` numérique). Entrées : aucune.
- Succès : **200** `{"message": "Compte.", "data": {…}}`.
- Erreurs : **404** si l'identifiant n'existe pas (`findOrFail`, **sans** filtre de secteur) ;
  **403** `{"message": "Compte hors de votre périmètre."}` si le compte n'est pas un `collector`
  du secteur de l'acteur (`denyUnlessManageable`, `UserController.php:286-297`) ; **401**, **403**.

### 2.29 `PUT /api/admin/users/{user}` — mise à jour d'un compte

- Nom de route : `admin.users.update` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\UserController@update`.
- Entrées : `name` optionnel (`sometimes`) string max:255 · `phone` optionnel
  (`sometimes`, `nullable`) string max:30 · `sector_id` optionnel (`sometimes`, `nullable`)
  integer `exists:sectors,id` — **règle présente uniquement pour un `super_admin`**
  (`UserController.php:153-155`), sinon le champ est ignoré.
- Succès : **200** `{"message": "Compte mis à jour.", "data": {…}}`.
- Erreurs : **404**, **403** `Compte hors de votre périmètre.`, **422** validation, **401**, **403**.
- Modèles : `users` (mise à jour), `audit_logs`.
- Audit : **`user.updated`**, `old {name, phone, sector_id}` → `new_values = $data` (champs validés).
- Note : `email`, `role`, `password`, `is_active` **ne sont pas modifiables** ici.

### 2.30 `PATCH /api/admin/users/{user}/activate` — réactivation

- Nom de route : `admin.users.activate` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\UserController@activate`. Entrées : aucune.
- Succès : **200** `{"message": "Compte activé.", "data": {…}}`. Erreurs : **404**, **403**, **401**.
- Modèles : `users` (`is_active = true`), `audit_logs`.
- Audit : **`user.activated`**, `old {is_active: false}` → `new {is_active: true}`.

### 2.31 `PATCH /api/admin/users/{user}/deactivate` — désactivation

- Nom de route : `admin.users.deactivate` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\UserController@deactivate`. Entrées : aucune.
- Succès : **200** `{"message": "Compte désactivé.", "data": {…}}` (corps de succès ; à ne pas
  confondre avec le 403 du middleware `active`, qui porte le même message).
- Erreurs : **403** `{"message": "Vous ne pouvez pas désactiver votre propre compte."}` ;
  **404**, **403** `Compte hors de votre périmètre.`, **401**.
- Modèles : `users` (`is_active = false`), `personal_access_tokens` (suppression de **tous** les
  jetons), `audit_logs`.
- Audit : **`user.deactivated`**, `old {is_active: true}` → `new {is_active: false}`.

### 2.32 `DELETE /api/admin/users/{user}` — suppression logique

- Nom de route : `admin.users.destroy` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\UserController@destroy`. Entrées : aucune.
- Succès : **200** `{"message": "Compte supprimé.", "data": null}`.
- Erreurs : **403** `{"message": "Vous ne pouvez pas supprimer votre propre compte."}` ;
  **404**, **403** `Compte hors de votre périmètre.`, **401**.
- Modèles : `users` (soft delete via `SoftDeletes`, `deleted_at`), `personal_access_tokens`
  (purge), `audit_logs`.
- Audit : **`user.deleted`**, `old {email}`, `new_values = null`.
- Note : la suppression physique est impossible (contraintes FK `restrictOnDelete` sur `reports`).

### 2.33 `POST /api/admin/users/{user}/reset-password` — réinitialisation

- Nom de route : `admin.users.reset-password` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\UserController@resetPassword`. Entrées : aucune.
- Succès : **200** `{"message": "Mot de passe réinitialisé.", "data": {"user": {…},
  "temporary_password": "<12 caractères>"}}`.
- Erreurs : **404**, **403** `Compte hors de votre périmètre.`, **401**, **403**.
- Modèles : `users` (`password`, `must_change_password = true`, `failed_login_attempts = 0`,
  `locked_until = null`), `personal_access_tokens` (purge), `audit_logs`.
- Audit : **`user.password.reset`**, `new_values {email}` (mot de passe jamais journalisé :
  `AuditLogger::SENSITIVE_KEYS`, `backend/app/Services/AuditLogger.php:14`).

### 2.34 `GET /api/admin/sectors` — liste des secteurs

- Nom de route : `admin.sectors.index` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\SectorController@index` —
  `backend/app/Http/Controllers/Api/Admin/SectorController.php`. Entrées : `page`.
- Succès : **200** paginé de `{id, name, code, description, boundary, users_count, reports_count,
  created_at}`. Un `sector_admin` ne voit **que son secteur**.
- Erreurs : **401**, **403**. Modèles : `sectors`, `users`, `reports` (`withCount`). Audit : aucun.

### 2.35 `GET /api/admin/sectors/{sector}` — détail d'un secteur

- Nom de route : `admin.sectors.show` — Rôles admin — mêmes middlewares.
- Contrôleur : `Admin\SectorController@show` (`{sector}` numérique). Entrées : aucune.
- Succès : **200** `{"message": "Secteur.", "data": {…}}`.
- Erreurs : **404** `No query results for model [App\Models\Sector] <id>` — requête filtrée par
  secteur pour un `sector_admin` ; **401**, **403**.

### 2.36 `POST /api/admin/sectors` — création (super_admin)

- Nom de route : `admin.sectors.store` — Rôle `super_admin` —
  Middlewares : `auth:sanctum` → `active` → `password.changed` → `role:super_admin,sector_admin`
  → `role:super_admin`.
- Contrôleur : `Admin\SectorController@store`.
- Entrées : `name` **requis** string max:100 `unique:sectors,name` · `code` **requis** string
  max:20 `unique:sectors,code` · `description` optionnel string max:255 · `boundary` optionnel,
  règle de closure `boundaryRule()` (`SectorController.php:160-185`) : GeoJSON `Polygon` (ou
  `Feature` dont la géométrie est un `Polygon`), anneau extérieur d'au moins 3 points, coordonnées
  `[longitude, latitude]` dans les bornes. Une chaîne JSON est acceptée puis normalisée en
  `{"type":"Polygon","coordinates":[ring]}`.
- Succès : **201** `{"message": "Secteur créé.", "data": {…}}`.
- Erreurs : **422** `errors.name = ["Ce nom de secteur existe déjà."]`,
  `errors.code = ["Ce code de secteur existe déjà."]` ; **422** messages de la règle `boundary`
  (« Le périmètre doit être un GeoJSON Polygon valide (coordonnées [longitude, latitude]). »,
  « Le périmètre doit contenir au moins 3 points. »,
  « Coordonnées hors limites : longitude -180..180, latitude -90..90. ») ; **401**, **403**.
- Modèles : `sectors` (création), `audit_logs`. Audit : **`sector.created`**, `new {name, code}`.

### 2.37 `PUT /api/admin/sectors/{sector}` — mise à jour (super_admin)

- Nom de route : `admin.sectors.update` — Rôle `super_admin` — mêmes middlewares que §2.36.
- Contrôleur : `Admin\SectorController@update`.
- Entrées : `name`, `code`, `description`, `boundary`, tous `sometimes` (les deux premiers avec
  `Rule::unique(...)->ignore($model->id)`).
- Succès : **200** `{"message": "Secteur mis à jour.", "data": {…}}`.
- Erreurs : **404** si l'id n'existe pas, **422** validation, **401**, **403**.
- Modèles : `sectors` (mise à jour), `audit_logs`.
- Audit : **`sector.updated`**, `old {name, code, description}` → `new {name, code}`
  (`boundary` non journalisé).

### 2.38 `DELETE /api/admin/sectors/{sector}` — suppression (super_admin)

- Nom de route : `admin.sectors.destroy` — Rôle `super_admin` — mêmes middlewares.
- Contrôleur : `Admin\SectorController@destroy`. Entrées : aucune.
- Succès : **200** `{"message": "Secteur supprimé.", "data": null}` (soft delete).
- Erreurs : **422** `{"message": "Impossible de supprimer ce secteur : N compte(s) actif(s) y sont
  rattachés."}` ; **404** ; **401**, **403**.
- Modèles : `sectors` (`deleted_at`), `users` (comptage), `audit_logs`.
- Audit : **`sector.deleted`**, `old {name, code}`, `new_values = null`.

### 2.39 `GET /api/admin/sector-change-requests` — toutes les demandes (super_admin)

- Nom de route : `admin.sector-change-requests.index` — Rôle `super_admin` — mêmes middlewares.
- Contrôleur : `Admin\SectorChangeRequestController@index` —
  `backend/app/Http/Controllers/Api/Admin/SectorChangeRequestController.php`.
- Entrées : `status` optionnel `Rule::enum(ChangeRequestStatus::class)` · `page`.
- Succès : **200** paginé de `{id, status, user{id,name,email}|null, from_sector{...}|null,
  to_sector{...}|null, reason, decision_note, decided_by{id,name}|null, decided_at, created_at}`.
- Erreurs : **422**, **401**, **403**. Modèles : `sector_change_requests`, `users`, `sectors`. Audit : aucun.

### 2.40 `PATCH /api/admin/sector-change-requests/{sectorChangeRequest}/approve` — approuver

- Nom de route : `admin.sector-change-requests.approve` — Rôle `super_admin` — mêmes middlewares.
- Contrôleur : `Admin\SectorChangeRequestController@approve`. Entrées : aucune.
- Succès : **200** `{"message": "Demande approuvée.", "data": {…}}` — l'éboueur est **réellement
  déplacé** (`users.sector_id = to_sector_id`) et `pending_user_id` repasse à `null`.
- Erreurs : **404** `{"message": "Demande introuvable.", "data": null}` ; **409**
  `{"message": "Cette demande a déjà été traitée."}` ; **401**, **403**.
- Modèles : `sector_change_requests` (`status`, `decided_by`, `decided_at`, `pending_user_id`),
  `users` (verrou puis `sector_id`), `audit_logs`.
- Audit : **`sector_change_request.approved`**, `old {status: "pending", sector_id}` →
  `new {status: "approved", sector_id}`.

### 2.41 `PATCH /api/admin/sector-change-requests/{sectorChangeRequest}/reject` — refuser

- Nom de route : `admin.sector-change-requests.reject` — Rôle `super_admin` — mêmes middlewares.
- Contrôleur : `Admin\SectorChangeRequestController@reject`.
- Entrées : `decision_note` optionnel string max:500 · `reason` optionnel string max:500
  (alias accepté : `decision_note` prioritaire, sinon `reason`, `SectorChangeRequestController.php:116`).
- Succès : **200** `{"message": "Demande refusée.", "data": {…}}`.
- Erreurs : **404**, **409** `Cette demande a déjà été traitée.`, **422**, **401**, **403**.
- Modèles : `sector_change_requests`, `audit_logs`.
- Audit : **`sector_change_request.rejected`**, `old {status: "pending"}` →
  `new {status: "rejected", decision_note}`.

### 2.42 `GET /api/admin/audit-logs` — journal d'audit (super_admin)

- Nom de route : `admin.audit-logs.index` — Rôle `super_admin` — mêmes middlewares.
- Contrôleur : `Admin\AuditLogController@index` —
  `backend/app/Http/Controllers/Api/Admin/AuditLogController.php`.
- Entrées : `user_id` optionnel integer `exists:users,id` · `action` optionnel string max:60
  (recherche `LIKE %…%` sur la colonne `event`) · `from` optionnel `date` · `to` optionnel `date`
  `after_or_equal:from`.
- Succès : **200** paginé de `{id, event, actor{id,name,email}|null, actor_role, auditable_type,
  auditable_id, old_values, new_values, ip_address, user_agent, created_at}`.
- Erreurs : **422**, **401**, **403**. Modèles : `audit_logs`, `users` (lecture seule). Audit : aucun.

### 2.43 `GET /api/sector` — secteur de l'utilisateur connecté

- Nom de route : `sector.mine` — **aucun** middleware `role` (tous rôles authentifiés) —
  Middlewares : `auth:sanctum` → `active` → `password.changed`.
- Contrôleur : `Admin\SectorController@mine` (même contrôleur que §2.34). Entrées : aucune.
- Succès : **200** `{"message": "Secteur.", "data": {id, name, code, boundary}}` ;
  si le compte n'a pas de secteur (ex. `super_admin`) : **200**
  `{"message": "Aucun secteur associé à ce compte.", "data": null}`.
- Erreurs : **401**, **403**. Modèles : `sectors` (lecture via la relation `User::sector`). Audit : aucun.

### 2.44 `POST /api/device-tokens` — enregistrer un jeton d'appareil

- Nom de route : `device-tokens.store` — aucun `role` (tous rôles authentifiés) —
  Middlewares : `auth:sanctum` → `active` → `password.changed`.
- Contrôleur : `DeviceTokenController@store` —
  `backend/app/Http/Controllers/Api/DeviceTokenController.php`.
- Entrées : `token` **requis** string max:255 · `platform` **requis** string
  `Rule::enum(Platform::class)` (`android` | `ios`).
- Succès : **201** `{"message": "Jeton enregistré.", "data": {id, platform, last_used_at}}`.
- Erreurs : **422** (messages FR : « Le jeton de l'appareil est obligatoire. »,
  « La plateforme est obligatoire. », « Plateforme inconnue (android ou ios). ») ; **401**, **403**.
- Modèles : `device_tokens` (`updateOrCreate` sur `token`, réaffecte `user_id`,
  `last_used_at = now()`). Audit : aucun.

### 2.45 `DELETE /api/device-tokens/{token}` — supprimer un jeton d'appareil

- Nom de route : `device-tokens.destroy` — aucun `role` — mêmes middlewares que §2.44.
- Contrôleur : `DeviceTokenController@destroy`. Entrées : `{token}` dans l'URL (toute chaîne).
- Succès : **200** `{"message": "Jeton supprimé.", "data": null}` ;
  **404** `{"message": "Jeton introuvable.", "data": null}` si aucun jeton de cet utilisateur
  ne correspond (suppression filtrée par `user_id`).
- Erreurs : **401**, **403**. Modèles : `device_tokens` (suppression physique).
- Note : aucun envoi de notification n'existe dans le code (voir §7).
---

## 3. Section « Contrôleurs »

Dossier `backend/app/Http/Controllers/` (arborescence complète) :

```
Controller.php                      (classe abstraite vide)
ProfileController.php               (web)
Auth/AuthenticatedSessionController.php  (web)
Api/AuthController.php
Api/DeviceTokenController.php
Api/MapController.php
Api/Concerns/ApiResponse.php        (trait, pas un contrôleur)
Api/Concerns/AdminScope.php         (trait, pas un contrôleur)
Api/Household/ReportController.php
Api/Household/LocationController.php
Api/Collector/ReportController.php
Api/Collector/RouteController.php
Api/Collector/SectorController.php
Api/Collector/SectorChangeRequestController.php
Api/Admin/StatsController.php
Api/Admin/ReportController.php
Api/Admin/HouseholdController.php
Api/Admin/UserController.php
Api/Admin/SectorController.php
Api/Admin/SectorChangeRequestController.php
Api/Admin/AuditLogController.php
```

### 3.1 `backend/app/Http/Controllers/Api/AuthController.php`

Constructeur injecté : `SectorLocator`, `AuditLogger`, `LoginService`.

| Méthode publique | Endpoint(s) | Services | Modèles | Audit émis |
|---|---|---|---|---|
| `register()` | `POST /api/auth/register` | `SectorLocator::find()`, `AuditLogger::log()` | `users` (W), `roles` (R), `sectors` (R), `personal_access_tokens` (W), `audit_logs` (W) | `auth.register` |
| `login()` | `POST /api/auth/login` | `LoginService::attempt()` (→ `AuditLogger` en interne) | `users` (R/W), `personal_access_tokens` (W), `audit_logs` (W) | `auth.login.success` / `auth.login.failed` / `auth.login.locked` (émis par le service) |
| `logout()` | `POST /api/auth/logout` | — | `personal_access_tokens` (D du jeton courant) | **aucun** |
| `me()` | `GET /api/auth/me` | — | `users` (R) | aucun |
| `changePassword()` | `POST /api/auth/change-password` | `AuditLogger::log()`, `Hash::check()` | `users` (W), `personal_access_tokens` (D hors jeton courant), `audit_logs` (W) | `auth.password.changed` |

Méthode privée : `invalidCredentials()` (réponse 401 `Identifiants invalides.`).

### 3.2 `backend/app/Http/Controllers/Api/DeviceTokenController.php`

| Méthode publique | Endpoint(s) | Services | Modèles | Audit |
|---|---|---|---|---|
| `store()` | `POST /api/device-tokens` | — | `device_tokens` (upsert) | aucun |
| `destroy()` | `DELETE /api/device-tokens/{token}` | — | `device_tokens` (D) | aucun |

Utilise le trait `ApiResponse` (`ok()`, `created()`).

### 3.3 `backend/app/Http/Controllers/Api/MapController.php`

| Méthode publique | Endpoint(s) | Services | Modèles | Audit |
|---|---|---|---|---|
| `index()` | `GET /api/collector/map`, `GET /api/admin/map` | — | `users` (R, ménages + secteur), `reports` (R, ids en attente) | aucun |

Contrôleur **partagé** entre deux groupes de rôles ; le cloisonnement dépend du rôle
(`role?->name === 'super_admin'`, `MapController.php:25`).

### 3.4 `backend/app/Http/Controllers/Api/Household/ReportController.php`

Constructeur : `AuditLogger`.

| Méthode publique | Endpoint(s) | Services | Modèles | Audit émis |
|---|---|---|---|---|
| `store()` | `POST /api/household/reports` | `AuditLogger::log()` | `users` (R + verrou), `reports` (W), `sectors` (R) | `report.created` |
| `index()` | `GET /api/household/reports` | — | `reports` (R), `sectors` (R), `users` (R) | aucun |
| `show()` | `GET /api/household/reports/{report}` | — | `reports` (R), `sectors`, `users` | aucun |
| `cancel()` | `PATCH /api/household/reports/{report}/cancel` | `AuditLogger::log()` | `reports` (W + verrou), `sectors` (R) | `report.cancelled` |
| `status()` | `GET /api/household/status` | — | `reports` (R), `sectors` (R) | aucun |

Méthode privée : `serialize(Report)` (projection JSON, `ReportController.php:159`).

### 3.5 `backend/app/Http/Controllers/Api/Household/LocationController.php`

Constructeur : `SectorLocator`, `AuditLogger`.

| Méthode publique | Endpoint(s) | Services | Modèles | Audit émis |
|---|---|---|---|---|
| `update()` | `PATCH /api/household/location` | `SectorLocator::find()`, `AuditLogger::log()`, `DB::transaction` | `users` (W + verrou), `reports` (R + verrou), `sectors` (R) | `household.location.updated` |

### 3.6 `backend/app/Http/Controllers/Api/Collector/ReportController.php`

Constructeur : `AuditLogger`. Constante privée `LOCATION_TTL_MINUTES = 10`.

| Méthode publique | Endpoint(s) | Services | Modèles | Audit émis |
|---|---|---|---|---|
| `index()` | `GET /api/collector/reports` | `GeoDistance::meters()` | `reports` (R), `users` (R) | aucun |
| `collect()` | `POST /api/collector/reports/{report}/collect` | `AuditLogger::log()` | `reports` (W + verrou), `audit_logs` (W) | `report.collected` |
| `updateLocation()` | `POST /api/collector/location` | `Cache::put()` | **aucun** (cache `collector_location:{id}`, TTL 10 min) | aucun |

Méthodes privées : `manualPaginate()`, `serialize(Report)`.

### 3.7 `backend/app/Http/Controllers/Api/Collector/RouteController.php`

| Méthode publique | Endpoint(s) | Services | Modèles | Audit |
|---|---|---|---|---|
| `index()` | `GET /api/collector/route` | `GeoDistance::meters()`, `RoadRoute::forPoints()` | `reports` (R), `users` (R) | aucun |

### 3.8 `backend/app/Http/Controllers/Api/Collector/SectorController.php`

| Méthode publique | Endpoint(s) | Services | Modèles | Audit |
|---|---|---|---|---|
| `index()` | `GET /api/collector/sectors` | — | `sectors` (R) | aucun |

### 3.9 `backend/app/Http/Controllers/Api/Collector/SectorChangeRequestController.php`

Constructeur : `AuditLogger`.

| Méthode publique | Endpoint(s) | Services | Modèles | Audit émis |
|---|---|---|---|---|
| `index()` | `GET /api/collector/sector-change-requests` | — | `sector_change_requests` (R), `sectors`, `users` | aucun |
| `store()` | `POST /api/collector/sector-change-requests` | `AuditLogger::log()` | `users` (verrou), `sector_change_requests` (W), `sectors` (R) | `sector_change_request.created` |

Méthode privée : `serialize()`.

### 3.10 `backend/app/Http/Controllers/Api/Admin/StatsController.php`

| Méthode publique | Endpoint(s) | Services | Modèles | Audit |
|---|---|---|---|---|
| `index()` | `GET /api/admin/stats` | — (trait `AdminScope`) | `users` (R), `reports` (R), `sectors` (R) | aucun |

Méthode privée : `perSector()` (4 requêtes groupées).

### 3.11 `backend/app/Http/Controllers/Api/Admin/ReportController.php`

| Méthode publique | Endpoint(s) | Services | Modèles | Audit |
|---|---|---|---|---|
| `series()` | `GET /api/admin/reports/series` | — (trait `AdminScope`) | `reports` (R, une requête `GROUP BY`) | aucun |
| `index()` | `GET /api/admin/reports` | — (trait `AdminScope`) | `reports` (R), `users`, `sectors` | aucun |

### 3.12 `backend/app/Http/Controllers/Api/Admin/HouseholdController.php`

| Méthode publique | Endpoint(s) | Services | Modèles | Audit |
|---|---|---|---|---|
| `index()` | `GET /api/admin/households` | — (trait `AdminScope`) | `users` (R), `reports` (`withCount`), `sectors` | aucun |
| `show()` | `GET /api/admin/households/{household}` | — | `users` (R), `reports` (count) | aucun |

Méthode privée : `serialize(User, bool $detailed)`.

### 3.13 `backend/app/Http/Controllers/Api/Admin/UserController.php`

Constructeur : `AuditLogger`. Constante `MANAGEABLE_ROLES = ['sector_admin', 'collector']`.

| Méthode publique | Endpoint(s) | Services | Modèles | Audit émis |
|---|---|---|---|---|
| `index()` | `GET /api/admin/users` | — (`AdminScope`) | `users` (R), `roles`, `sectors` | aucun |
| `store()` | `POST /api/admin/users` | `AuditLogger::log()` | `users` (W), `roles` (R), `audit_logs` (W) | `user.created` |
| `show()` | `GET /api/admin/users/{user}` | — | `users` (R) | aucun |
| `update()` | `PUT /api/admin/users/{user}` | `AuditLogger::log()` | `users` (W) | `user.updated` |
| `activate()` | `PATCH /api/admin/users/{user}/activate` | `AuditLogger::log()` | `users` (W) | `user.activated` |
| `deactivate()` | `PATCH /api/admin/users/{user}/deactivate` | `AuditLogger::log()` | `users` (W), `personal_access_tokens` (D) | `user.deactivated` |
| `destroy()` | `DELETE /api/admin/users/{user}` | `AuditLogger::log()` | `users` (soft D), `personal_access_tokens` (D) | `user.deleted` |
| `resetPassword()` | `POST /api/admin/users/{user}/reset-password` | `AuditLogger::log()` | `users` (W), `personal_access_tokens` (D) | `user.password.reset` |

Méthodes privées : `findScopedUser()`, `denyUnlessManageable()`, `temporaryPassword()`, `serialize()`.

### 3.14 `backend/app/Http/Controllers/Api/Admin/SectorController.php`

Constructeur : `AuditLogger`.

| Méthode publique | Endpoint(s) | Services | Modèles | Audit émis |
|---|---|---|---|---|
| `index()` | `GET /api/admin/sectors` | — (`AdminScope`) | `sectors` (R), `users`/`reports` (`withCount`) | aucun |
| `mine()` | `GET /api/sector` | — | `sectors` (R via `User::sector`) | aucun |
| `show()` | `GET /api/admin/sectors/{sector}` | — | `sectors` (R) | aucun |
| `store()` | `POST /api/admin/sectors` | `AuditLogger::log()` | `sectors` (W) | `sector.created` |
| `update()` | `PUT /api/admin/sectors/{sector}` | `AuditLogger::log()` | `sectors` (W) | `sector.updated` |
| `destroy()` | `DELETE /api/admin/sectors/{sector}` | `AuditLogger::log()` | `sectors` (soft D), `users` (R/comptage) | `sector.deleted` |

Méthodes privées : `boundaryRule()`, `extractRing()`, `normalizeBoundary()`, `serialize()`.

### 3.15 `backend/app/Http/Controllers/Api/Admin/SectorChangeRequestController.php`

Constructeur : `AuditLogger`.

| Méthode publique | Endpoint(s) | Services | Modèles | Audit émis |
|---|---|---|---|---|
| `index()` | `GET /api/admin/sector-change-requests` | — | `sector_change_requests`, `users`, `sectors` | aucun |
| `approve()` | `PATCH .../approve` | `AuditLogger::log()` | `sector_change_requests` (W + verrou), `users` (W + verrou) | `sector_change_request.approved` |
| `reject()` | `PATCH .../reject` | `AuditLogger::log()` | `sector_change_requests` (W + verrou) | `sector_change_request.rejected` |

Méthode privée : `serialize()`.

### 3.16 `backend/app/Http/Controllers/Api/Admin/AuditLogController.php`

| Méthode publique | Endpoint(s) | Services | Modèles | Audit |
|---|---|---|---|---|
| `index()` | `GET /api/admin/audit-logs` | — | `audit_logs` (R), `users` (R) | aucun |

### 3.17 Contrôleurs web (hors API, pour exhaustivité)

`backend/app/Http/Controllers/Auth/AuthenticatedSessionController.php` — routes `routes/auth.php` :
`create()` (`GET /login`, vue), `store()` (`POST /login`), `destroy()` (`POST /logout`).
Services : `LoginService` (préfixe `auth.web`, rôles autorisés `super_admin`, `sector_admin`,
`checkDisabledAfterPassword: true`), `AuditLogger` ; audit **`auth.web.logout`** uniquement
(`store()` n'émet que les événements `auth.web.login.*` du service).

`backend/app/Http/Controllers/ProfileController.php` — routes `routes/web.php` :
`edit()` (`GET /profile`, vue), `updatePassword()` (`PUT /password`) — utilise
`ChangePasswordRequest`, `AuditLogger` ; audit **`auth.password.changed`** avec
`new_values {email, channel: "web"}` ; invalide les autres sessions web (`DB::table('sessions')`).

---

## 4. Section « Middlewares »

Alias déclarés dans `backend/bootstrap/app.php` (`->withMiddleware(...)`) :

```php
'active'           => \App\Http\Middleware\EnsureUserIsActive::class,
'password.changed' => \App\Http\Middleware\EnsurePasswordChanged::class,
'role'             => \App\Http\Middleware\EnsureRole::class,
$middleware->statefulApi(); // Sanctum stateful (sessions du panneau web)
```

Ordre d'application effectif (route → middleware, exécution de haut en bas) :

```
groupe "api"                      (framework, routes/api.php)
  └─ auth:sanctum                 (Ill\Auth\Middleware\Authenticate:sanctum)
       └─ active                  (App\Http\Middleware\EnsureUserIsActive)
            └─ password.changed   (App\Http\Middleware\EnsurePasswordChanged)
                 └─ role:...      (App\Http\Middleware\EnsureRole) — éventuellement 2 fois
                      └─ contrôleur
```

Routes d'authentification : `throttle:login` / `throttle:register`
(`Illuminate\Routing\Middleware\ThrottleRequests`, limiteurs définis dans
`backend/app/Providers/AppServiceProvider.php`).

### 4.1 `backend/app/Http/Middleware/EnsureRole.php` (alias `role`)

- Vérifie : `$request->user()?->role?->name` ∈ la liste des rôles passés en paramètre
  (`role:household`, `role:collector`, `role:super_admin,sector_admin`, `role:super_admin`).
- `$user === null` (sans `auth:sanctum` en amont) → **401**
  `{"message": "Non authentifié."}` pour `api/*` ou requête JSON, sinon redirection `login`.
- Rôle absent ou non autorisé → **403** `{"message": "Accès refusé pour votre rôle."}`
  (JSON) ; pour le web : `abort(403, 'Accès réservé aux administrateurs.')`.
- Où : `backend/routes/api.php:38` (`role:household`), `:54` (`role:collector`),
  `:79` (`role:super_admin,sector_admin`), `:112` (`role:super_admin` imbriqué) ;
  `backend/routes/web.php:8` et `:19`.
- **Empilement** : sur les routes super_admin, `role` est exécuté **deux fois**
  (`role:super_admin,sector_admin` puis `role:super_admin`) — redondant mais sans effet de bord
  (voir §6).

### 4.2 `backend/app/Http/Middleware/EnsureUserIsActive.php` (alias `active`)

- Vérifie : `$user !== null`, `! $user->trashed()`, `$user->is_active` truthy.
- Échec → **403** `{"message": "Compte désactivé.", "code": "account_disabled"}` (JSON /
  `api/*`) ; pour le web : `Auth::guard('web')->logout()`, invalidation de session et
  redirection vers `login` avec l'erreur « Votre compte a été désactivé. ».
- **Effet de bord** : `$user?->tokens()->delete()` — tous les jetons Sanctum de l'utilisateur
  sont supprimés, donc l'appel suivant renvoie **401** du middleware `auth:sanctum`.
- Où : toutes les routes métier + `logout`, `me`, `change-password` (`routes/api.php:22` et `:36`).

### 4.3 `backend/app/Http/Middleware/EnsurePasswordChanged.php` (alias `password.changed`)

- Vérifie : `$request->user()?->must_change_password` est faux.
- Échec → **403** `{"message": "Vous devez changer votre mot de passe avant de continuer.",
  "code": "password_change_required"}` ; web : redirection `profile.edit`.
- **Non appliqué** à `POST /api/auth/change-password`, `logout`, `me` (c'est l'endpoint qui lève
  le drapeau) ; **appliqué** à `device-tokens` et `GET /api/sector`.
- Où : `backend/routes/api.php:36`.

### 4.4 Middlewares du framework (non écrits dans le projet)

| Middleware | Fichier | Effet / erreurs |
|---|---|---|
| `auth:sanctum` | `vendor/laravel/sanctum` + `Illuminate\Auth\Middleware\Authenticate` | **401** `{"message": "Unauthenticated."}` si jeton absent/invalide/révoqué |
| `throttle:login` | `AppServiceProvider.php:21` | 10/min par `email|ip` → **429** `{"message": "Trop de tentatives de connexion. Réessayez dans une minute.", "code": "too_many_attempts"}` |
| `throttle:register` | `AppServiceProvider.php:33` | 10/min par IP → **429** `{"message": "Trop de tentatives. Réessayez dans une minute.", "code": "too_many_attempts"}` |
| groupe `api` | `backend/bootstrap/app.php` | préfixe `/api`, rendu JSON des erreurs pour `api/*` (`shouldRenderJsonWhen`) |

Aucun middleware de sécurité supplémentaire (CORS, signature, idempotence) n'est déclaré
dans le projet.

---

## 5. Section « Services »

### 5.1 `backend/app/Services/AuditLogger.php`

- `log(string $event, ?User $user, ?string $auditableType = null, ?int $auditableId = null,
  ?array $oldValues = null, ?array $newValues = null, ?Request $request = null): AuditLog`
  → insère une ligne dans `audit_logs` : `user_id`, `actor_role` (rôle de l'acteur),
  `event`, `auditable_type`, `auditable_id`, `old_values`, `new_values`, `ip_address`,
  `user_agent` (tronqué à 512 caractères).
- `sanitize()` (privé) supprime toute clé contenant `password`, `password_confirmation`,
  `token`, `access_token`, `secret`.
- Utilisé par : `AuthController` (`register`, `changePassword`), `LoginService` (tous les
  événements `*.login.*`), `Household\ReportController`, `Household\LocationController`,
  `Collector\ReportController` (`collect`), `Collector\SectorChangeRequestController`,
  `Admin\UserController`, `Admin\SectorController`, `Admin\SectorChangeRequestController`,
  `ProfileController`, `Auth\AuthenticatedSessionController`.

### 5.2 `backend/app/Services/LoginService.php`

- `attempt(string $email, string $password, Request $request, string $eventPrefix = 'auth',
  ?array $allowedRoles = null, bool $checkDisabledAfterPassword = false): LoginResult`
  → verrou → compte inexistant → compte désactivé → mot de passe → rôle → succès
  (remise à zéro de `failed_login_attempts`, `locked_until`, mise à jour de `last_login_at`).
- `static throttleKey(string $email, ?string $ip): string` → `"email|ip"` en minuscules ;
  utilisé par le limiteur `login` et par `AuthenticatedSessionController`.
- Événements émis : `{prefix}.login.success`, `{prefix}.login.failed`, `{prefix}.login.locked`.
- Utilisé par : `AuthController@login` (préfixe `auth`, sans restriction de rôle),
  `Auth\AuthenticatedSessionController@store` (préfixe `auth.web`, rôles admin seulement).

### 5.3 `backend/app/Services/LoginResult.php`

Objet immuable : `status: LoginStatus`, `user: ?User`, `lockedUntil: ?Carbon` ;
fabriques `success()`, `invalid()`, `locked()`, `disabled()`, `forbidden()`.
Utilisé uniquement par `LoginService` et ses appelants (`AuthController`, `AuthenticatedSessionController`).

### 5.4 `backend/app/Services/SectorLocator.php`

- `find(float $lat, float $lng): ?Sector` → premier secteur (ordre `id`) dont le polygone
  `sectors.boundary` contient le point, avec la tolérance
  `config('mytrash.sectors.tolerance_meters')` (`BOUNDARY_TOLERANCE_METERS`, défaut 50 m).
- Méthodes privées : `covers()`, `polygonRing()`.
- Utilisé par : `AuthController@register` (§2.1), `Household\LocationController@update` (§2.11).

### 5.5 `backend/app/Services/GeoDistance.php`

- `static meters(float $lat1, float $lng1, float $lat2, float $lng2): float` — distance
  orthodromique (Haversine, rayon 6 371 000 m).
- Utilisé par : `Collector\ReportController@index` (`distance_m`), `Collector\RouteController@index`
  (`distance_from_previous_m`, `total_m`).

### 5.6 `backend/app/Services/RoadRoute.php`

- `static forPoints(float $startLat, float $startLng, array $points): array`
  → `{mode: "road"|"approximate", geometry: [[lat, lng], ...]}`.
- Comportement : aucun appel si moins de 2 points (retourne `geometry: []`) ; sans clé
  `services.ors.key` → `approximate` + segments droits ; sinon `POST` vers
  `config('services.ors.endpoint')` (`https://api.heigit.org/openrouteservice/v2/directions/driving-car/geojson`),
  en-têtes `Authorization: <clé>` + `Accept: application/geo+json`, coordonnées envoyées en
  `[longitude, latitude]` ; lots de **50 points** max ; budget total **10 s** ; toute anomalie
  (statut non 2xx, 429, exception, JSON inattendu) → repli `approximate`.
- Méthode privée : `request()`.
- Utilisé par : `Collector\RouteController@index` uniquement.
- Configuration : `backend/config/services.php` → `ors.key` (`ORS_API_KEY`),
  `ors.endpoint` (`ORS_ENDPOINT` optionnel).

### 5.7 Traits partagés des contrôleurs

- `backend/app/Http/Controllers/Api/Concerns/ApiResponse.php` : `ok()`, `created()`,
  `invalid()` (statut par défaut **409**), `paginated()`. Utilisé par : `DeviceTokenController`,
  `MapController`, `Household\ReportController`, `Household\LocationController`,
  `Collector\ReportController`, `Collector\RouteController`, `Collector\SectorController`,
  `Collector\SectorChangeRequestController`, `Admin\StatsController`, `Admin\ReportController`,
  `Admin\HouseholdController`, `Admin\UserController`, `Admin\SectorController`,
  `Admin\SectorChangeRequestController`, `Admin\AuditLogController`.
  **Seule exception : `AuthController`**, qui construit ses réponses JSON à la main
  (`response()->json([...])`) et n'utilise pas le trait.
- `backend/app/Http/Controllers/Api/Concerns/AdminScope.php` : `isSuperAdmin(Request)`,
  `actingSectorId(Request)` (null pour un `super_admin`). Utilisé par `Admin\StatsController`,
  `Admin\ReportController`, `Admin\HouseholdController`, `Admin\UserController`,
  `Admin\SectorController`.

---

## 6. Section « Incohérences et manques »

Toutes les constatations ci-dessous comparent le **code réel** à `backend/docs/API.md`.

### 6.1 Endpoints présents dans le code mais absents des tableaux de `API.md`

| Constat | Preuve |
|---|---|
| `GET /api/admin/reports/series` existe dans le code et est décrit en §« endpoint ajouté » (ligne 1821 de `API.md`), mais **absent des tableaux récapitulatifs** (lignes 1579-1600) : les tableaux listent 22 endpoints admin, le code en a 23 | `backend/routes/api.php:86` ; `backend/docs/API.md:1579-1600` |
| Total : **45 routes** `api/*` dans le code contre **44** listées dans `API.md` | `php artisan route:list --path=api` |

Aucun endpoint présent dans `API.md` n'est absent du code (les 44 listés existent tous).

### 6.2 Documentation périmée après ajout du routage

| Constat | Preuve |
|---|---|
| `API.md` §11 affirme encore « **Itinéraire routier** — *Absent*. Les distances de la tournée sont orthodromiques (Haversine, à vol d'oiseau) ». Or `GET /api/collector/route` renvoie désormais `geometry` + `mode` via openrouteservice | `backend/app/Services/RoadRoute.php` ; `backend/app/Http/Controllers/Api/Collector/RouteController.php` ; `backend/docs/API.md:4253` |
| Contradiction interne à `API.md` : §5.3 décrit `geometry`/`mode`, §11 dit l'inverse | `backend/docs/API.md` (§5.3 vs §11) |

### 6.3 Routes sans middleware de rôle alors qu'elles en ont un besoin discutable

| Endpoint | Constat |
|---|---|
| `GET /api/sector` | Volontairement ouvert à tous les rôles (`routes/api.php:133`), sans `role` : un `super_admin` sans secteur reçoit 200 + `data: null` (comportement explicitement codé, `Admin\SectorController@mine`) |
| `POST/DELETE /api/device-tokens` | Aucun `role`, cloisonnement par `user_id` uniquement (`DeviceTokenController.php`) : un ménage peut enregistrer un jeton (normal), mais **aucun** contrôle de plateforme par rôle |
| `POST /api/auth/logout`, `GET /api/auth/me`, `POST /api/auth/change-password` | Pas de `role` (attendu), mais **pas non plus** de `password.changed` (voulu pour `change-password`) |

Aucun endpoint API n'est totalement dépourvu d'authentification en dehors de `register` et `login`.

### 6.4 Validations manquantes ou incohérentes

| Constat | Preuve |
|---|---|
| `GET /api/admin/map?sector_id` : **aucune validation** (`(int) $request->query('sector_id')`), contrairement à tous les autres endpoints admin qui utilisent `exists:sectors,id` | `backend/app/Http/Controllers/Api/MapController.php:27` |
| `GET /api/collector/map` : le paramètre `sector_id` est **silencieusement ignoré** (seul le `super_admin` l'utilise) — l'app mobile peut croire le filtre actif | `MapController.php:33-34` |
| Incohérence de cloisonnement : hors périmètre donne **404** pour les ménages (`Admin\HouseholdController@show`) et les secteurs (`Admin\SectorController@show`), mais **403** `Compte hors de votre périmètre.` pour les comptes (`Admin\UserController@findScopedUser` + `denyUnlessManageable`) | `HouseholdController.php:56`, `SectorController.php:68`, `UserController.php:286-297` |
| Deux formats de 404 différents : `ApiResponse::ok('…', null, 404)` (`message` + `data: null`) pour les ressources filtrées (`cancel`, `collect`, `approve`, `reject`, `device-tokens`) vs message Laravel anglais `No query results for model [...]` pour les `findOrFail` | `Household\ReportController.php:115`, `Collector\ReportController.php:88`, `Admin\SectorChangeRequestController.php:55,104`, `Admin\HouseholdController.php:56`, `Admin\SectorController.php:68` |
| `PUT /api/admin/users/{user}` : `sector_id` **non validé du tout** pour un `sector_admin` (règle empilée seulement si `isSuperAdmin`), donc le champ est ignoré sans erreur | `UserController.php:153-155` |
| `PUT /api/admin/sectors/{sector}` : `boundary` **jamais journalisé** dans l'audit (seuls `name`/`code` le sont) alors que c'est le champ le plus sensible | `Admin\SectorController.php:114-125` |
| `POST /api/admin/sectors` accepte `boundary` en chaîne JSON (tolérance client « peu strict ») : la validation est une closure, pas une règle `array` | `Admin\SectorController.php:160-198` |
| `GET /api/admin/users` : `role` est validé par `Rule::enum(RoleEnum::class)` — les 4 rôles sont acceptés en filtre, y compris `super_admin`/`household` | `UserController.php:33` |
| Aucune validation des paramètres `page` (Laravel accepte n'importe quelle valeur et retombe sur 1) : `?page=abc` ne renvoie pas 422 | inchangé sur tous les endpoints paginés |

### 6.5 Branche morte / asymétries

| Constat | Preuve |
|---|---|
| `AuthController@login` traite `LoginStatus::Forbidden` (403 `Accès réservé aux administrateurs.`) mais `LoginService::attempt()` est appelé **sans** `$allowedRoles` : la branche est **inatteignable en API** (elle ne sert qu'au web) | `AuthController.php:84` (appel) vs `:100-105` (case) ; `AuthenticatedSessionController.php:42-49` |
| `POST /api/auth/logout` n'écrit **aucun** audit, alors que `POST /logout` (web) journalise `auth.web.logout` | `AuthController.php:135-142` vs `AuthenticatedSessionController.php:78-94` |
| Les 5 routes `api/auth/*` n'ont **pas** de `->name()` alors que les 40 autres en ont un | `backend/routes/api.php:18-26` |
| Sur les routes réservées au `super_admin`, le middleware `role` est exécuté **deux fois** (`role:super_admin,sector_admin` puis `role:super_admin`) : redondant | `routes/api.php:79` et `:112` |
| `reports/series` est déclaré après `admin/reports` mais avant `households/{...}` ; le commentaire du fichier justifie seulement l'ordre vis-à-vis des routes paramétrées `reports/{...}` | `routes/api.php:83-88` |
| `Admin\UserController@deactivate` renvoie **200** avec `{"message": "Compte désactivé."}`, message identique au **403** du middleware `active` : ambiguïté pour un client qui teste le message | `UserController.php:208` vs `EnsureUserIsActive.php:18-21` |

### 6.6 Points en suspens connus — état réel dans le code

| Point | État | Preuve |
|---|---|---|
| **Correctif 403 « compte désactivé »** | **Présent** : `EnsureUserIsActive` renvoie 403 `code: account_disabled` et supprime les jetons de l'utilisateur, ce qui transforme l'appel suivant en 401 | `backend/app/Http/Middleware/EnsureUserIsActive.php:11-27` |
| **Position live des éboueurs** | **Partiel** : écriture seule en cache (`collector_location:{id}`, 10 min) ; **aucune** route de lecture, aucune colonne en base | `Collector\ReportController.php:126-148` |
| **Notifications push** | **Absent** : les jetons d'appareil sont stockés/supprimés (`device_tokens`), aucun envoi FCM/APNs, aucune classe `Notification`, aucune dépendance de notification dans `composer.json` | `DeviceTokenController.php` ; `grep -rni "fcm\|firebase\|notify(" app/ config/` → 0 résultat |
| **Mot de passe oublié / reset autonome** | **Absent** : aucune route `forgot-password`/`reset-password` publique en API ni dans `routes/web.php` ; la table `password_reset_tokens` existe (migration `0001_01_01_000000_create_users_table.php`) mais n'est jamais utilisée ; seul le reset par un admin existe (§2.33) | `backend/routes/api.php`, `backend/routes/auth.php`, `backend/routes/web.php` |
| **`remember_token`** | **Absent de la table `users`** (colonne non créée) : cohérent avec l'usage (aucun « se souvenir de moi » — `Auth::guard('web')->login($user)` sans second argument, et `AuthenticatedSessionController` n'expose pas d'option `remember`). Aucun code n'accède à `remember_token` | colonnes réelles de `users` : `id, name, email, phone, password, role_id, sector_id, latitude, longitude, address_note, is_active, must_change_password, failed_login_attempts, locked_until, last_login_at, created_by, created_at, updated_at, deleted_at` |

---

## 7. Section « Ce que l'API ne fournit pas »

Fonctionnalités attendues par une app mobile (ménage / éboueur / admin) et **absentes** ou
**partielles** dans le code, avec la preuve :

| Fonctionnalité | État | Preuve (fichier + ligne, ou absence) |
|---|---|---|
| **Lecture de la position live d'un éboueur** (pour la carte ménage ou admin) | Absent | Seule écriture : `Collector\ReportController@updateLocation` (`Collector/ReportController.php:126-148`) → `Cache::put('collector_location:{id}', …)`. Aucun `Cache::get` sur ce préfixe ailleurs dans `backend/app/` (`grep -rn "collector_location" app/` → une seule occurrence, l'écriture) |
| **Envoi de notifications push** (FCM/APNs) | Absent | Aucune occurrence de `fcm`, `firebase`, `Notification::send`, `notify(` dans `backend/app/`, `backend/config/`, `backend/routes/` |
| **Liste des jetons d'appareil d'un utilisateur** (pour purge/audit) | Absent | `DeviceTokenController` n'expose que `store` et `destroy` ; aucune route `GET /api/device-tokens` |
| **Mot de passe oublié en autonomie** | Absent | Aucune route publique de reset dans `backend/routes/api.php` ni `backend/routes/auth.php` |
| **Rafraîchissement / expiration de jeton Sanctum** | Absent | `backend/config/sanctum.php:53` → `'expiration' => null` ; aucune route `refresh` |
| **Liste des secteurs pour un ménage** | Absent | `GET /api/collector/sectors` est protégé par `role:collector` (`routes/api.php:54` et `:69`) ; le ménage n'a aucun équivalent : son secteur ne change que via `PATCH /api/household/location` |
| **Création / modification d'un ménage par un admin** | Absent | `Admin\HouseholdController` n'a que `index` et `show` (`Admin/HouseholdController.php`) |
| **Photos / commentaires / type de déchet sur un signalement** | Absent | Table `reports` : `household_id, sector_id, latitude, longitude, status, reported_at, collected_at, collected_by, pending_household_id` (`database/migrations/2026_12_16_000003_create_reports_table.php`) |
| **Modification ou réouverture d'un signalement** | Absent | Seuls `store`, `cancel` (si `pending`) et `collect` existent (`Household/ReportController.php`, `Collector/ReportController.php`) |
| **Suppression d'un signalement / purge RGPD côté utilisateur** | Absent | Aucune route `DELETE` sur `reports` ; les signalements sont en suppression logique jamais déclenchée |
| **Annulation d'une demande de changement de secteur par l'éboueur** | Absent | `Collector\SectorChangeRequestController` n'a que `index` et `store` ; une demande `pending` bloque toute nouvelle demande (409) |
| **Écriture d'un secteur par un `sector_admin`** | Absent (voulu) | `routes/api.php:112` : sous-groupe `role:super_admin` |
| **Historique d'audit pour un non-`super_admin`** | Absent | `GET /api/admin/audit-logs` est dans le sous-groupe `role:super_admin` (`routes/api.php:112`) |
| **Géocodage inverse (coordonnées → adresse)** | Absent | `address_note` est une saisie libre ; aucun client HTTP géocodage dans `backend/app/Services/` (seul `RoadRoute` appelle une API externe) |
| **Temps réel (WebSocket / SSE)** | Absent | Aucun `Broadcast`, aucun `ShouldBroadcast`, aucune route `stream`/`sse` ; `BROADCAST_CONNECTION=log` (`backend/.env.example`) |
| **Notifications in-app** | Absent | Aucune route `notifications`, aucune table dédiée |
| **Statistiques pour un éboueur** | Absent | `GET /api/admin/stats` est réservé aux admins (`routes/api.php:79`) |
| **Recherche plein texte / tri configurable sur `reports`** | Absent | `Admin\ReportController@index` : filtres `status`, `sector_id`, `from`, `to` uniquement, tri figé `reported_at DESC` (`Admin/ReportController.php:86-107`) |
| **Pagination configurable** | Absent | 15 en dur partout (`paginate(15)`, `manualPaginate` `$perPage = 15`) |

---

## 8. Commandes de vérification

```bash
# 1) Liste exhaustive des routes API avec noms, URIs et middlewares (source du tableau §1)
php artisan route:list --path=api
php artisan route:list --path=api --json          # version machine (utilisée pour ce rapport)
php artisan route:list --path=api -v              # avec les noms de middlewares résolus

# 2) Comptage (attendu : 45)
php artisan route:list --path=api --json | python -c "import sys,json;print(len(json.load(sys.stdin)))"

# 3) Vérifier les alias et l'ordre des middlewares
grep -n "withMiddleware" -A 10 backend/bootstrap/app.php

# 4) Vérifier qu'aucune route API n'a de nom manquant (hors /api/auth/*)
php artisan route:list --path=api --json | python -c "import sys,json;print([r['uri'] for r in json.load(sys.stdin) if not r.get('name')])"

# 5) Inventaire des contrôleurs et de leurs méthodes publiques
grep -rn "public function" backend/app/Http/Controllers

# 6) Inventaire des points d'audit réellement émis
grep -rn "auditLogger->log(" backend/app | sed 's/.*log(//'

# 7) Vérifier les événements d'audit en base (après usage réel de l'API)
php artisan tinker --execute="print_r(App\Models\AuditLog::query()->select('event')->distinct()->pluck('event')->all());"

# 8) Confirmer l'absence d'envoi de push et de lecture de la position live
grep -rni "fcm\|firebase\|notify(" backend/app backend/config backend/routes
grep -rn "collector_location" backend/app

# 9) Confirmer l'absence de remember_token dans la table users
php artisan tinker --execute="print_r(Illuminate\Support\Facades\Schema::getColumnListing('users'));"

# 10) Configuration du routage ORS et présence de la clé (sans afficher sa valeur)
php artisan tinker --execute="echo config('services.ors.endpoint').PHP_EOL; echo config('services.ors.key') ? 'cle definie' : 'cle absente';"

# 11) Rejouer les tests existants
php artisan test

# 12) Vérifier le paramétrage de Sanctum et des limiteurs
grep -n "expiration" backend/config/sanctum.php
grep -n "RateLimiter::for" -A 8 backend/app/Providers/AppServiceProvider.php
```

---

*Rapport produit sans modification du code source. Les seuls fichiers créés sont ceux de
documentation (`docs/api_deepseek.md`).*
