# RAPPORT — Installation de Laravel Breeze (stack Blade) et adaptation MyTrash

Date : 2026-12-16 · Laravel 13.48.0 · PHP 8.3.30 · MySQL 8.4.3 · Node 22.18.0 / npm 11.17.0

---

## 1. Préparation

- `git status` : **impossible**, le dossier `backend` (et son parent) n'est pas un dépôt git (`fatal: not a git repository`). Les sauvegardes de fichiers ont donc servi de référence.
- Sauvegardes dans `/tmp/mytrash-breeze-backup/` (hors dépôt) : `routes/web.php`, `routes/api.php`, `bootstrap/app.php`, `app/Models/User.php`, `config/auth.php`, `phpunit.xml`, plus `api-routes-before.txt` et `routes-before.txt`.
- `node -v` → `v22.18.0`, `npm -v` → `11.17.0` (présents).
- `SESSION_DRIVER=database` dans `.env` et `.env.example` (déjà correct, table `sessions` existante).

### Routes avant installation (référence)
```
GET|HEAD  /                     routes/web.php:5
POST      api/auth/change-password   Api\AuthController@changePassword
POST      api/auth/login             Api\AuthController@login
POST      api/auth/logout            Api\AuthController@logout
GET|HEAD  api/auth/me                Api\AuthController@me
POST      api/auth/register          Api\AuthController@register
GET|HEAD  sanctum/csrf-cookie / storage/{path} (x2) / up
Showing [10] routes
```

## 2. Installation

- `composer require laravel/breeze --dev` → `Using version ^2.4 for laravel/breeze`.
- `php artisan breeze:install blade --no-interaction` → scaffolding + `npm install` (130 paquets) + `vite build` OK.
- **Aucun `php artisan migrate`** n'a été lancé.

### Diff avec les sauvegardes (étape 5)

| Fichier sauvegardé | Résultat | Action |
|---|---|---|
| `routes/api.php` | **identique** | aucune restauration |
| `app/Models/User.php` | **identique** | aucune restauration |
| `config/auth.php` | **identique** | aucune restauration |
| `bootstrap/app.php` | **identique** (alias `active`, `password.changed`, `role` conservés) | aucune restauration |
| `phpunit.xml` | **identique** (`DB_CONNECTION=sqlite`, `DB_DATABASE=:memory:` déjà présents) | conservé tel quel |
| `routes/web.php` | réécrit par Breeze | réécrit à la main (accueil → `/login`) |

⚠️ **Seule régression détectée** : Breeze a **écrasé `app/Http/Requests/Auth/LoginRequest.php`** (la version de l'API, avec `device_name`, `max:255` et les messages français, a été remplacée par la version Breeze qui appelle `Auth::attempt()`). Ce fichier a été **restauré/réécrit** dans une version compatible API **et** web (validation uniquement, sans `authenticate()`).

## 3. Tests supprimés et configuration PHPUnit

- Supprimés : `tests/Feature/Auth/` (`AuthenticationTest`, `EmailVerificationTest`, `PasswordConfirmationTest`, `PasswordResetTest`, `PasswordUpdateTest`, `RegistrationTest`) et `tests/Feature/ProfileTest.php`.
- Aucun test restant n'utilise `RefreshDatabase`.
- `phpunit.xml` : `DB_CONNECTION=sqlite`, `DB_DATABASE=:memory:`, `DB_URL=` (vide), `SESSION_DRIVER=array` → aucun test ne peut toucher MySQL.
- `tests/Feature/ExampleTest.php` adapté (`/` renvoie désormais 302 vers `/login`, pas 200).
- `php artisan test` → **2 passed (3 assertions)**.

## 4. Adaptations fonctionnelles

### 4.1 Logique partagée API / web
- `app/Services/LoginService.php` : verrou (`locked_until`), e-mail inconnu, mot de passe, compteur `failed_login_attempts`, verrou à `config('mytrash.login.max_attempts')` / `lock_minutes`, remise à zéro + `last_login_at` au succès, audits.
- `app/Services/LoginResult.php` + `app/Enums/LoginStatus.php` (`Success`, `Invalid`, `Locked`, `Disabled`, `Forbidden`).
- `app/Http/Controllers/Api/AuthController::login()` ne fait plus que mapper le résultat (JSON identique à avant).
- Paramètres : `$eventPrefix` (`auth` / `auth.web`), `$allowedRoles` (web = `['super_admin','sector_admin']`), `checkDisabledAfterPassword` (web = `true`).

### 4.2 Suppressions
Inscription, mot de passe oublié, réinitialisation, vérification d'e-mail, confirmation de mot de passe (contrôleurs, requêtes, vues, routes, liens) ; case « se souvenir de moi » (vue et logique) ; sections « modifier nom/e-mail » et « supprimer mon compte » ; `resources/views/welcome.blade.php` (référençait `route('register')`).

### 4.3 Middlewares web + API
| Middleware | API (JSON) | Web |
|---|---|---|
| `active` | 403 `account_disabled` + suppression des tokens | logout + session invalidée + redirect `/login` (« Votre compte a été désactivé. ») |
| `password.changed` | 403 `password_change_required` | redirect `/profile` + message |
| `role:x,y` | 403 `forbidden_role` | `abort(403)` page 403 |

### 4.4 Connexion web
- Session régénérée au succès, `redirect()->intended('/dashboard')`.
- `must_change_password` → redirect `/profile` + message ; `/dashboard` bloqué par `password.changed`.
- Rôles `collector`/`household` → « Accès réservé aux administrateurs. » sans session.
- Compte désactivé → message distinct uniquement si le mot de passe est correct.
- Limiteur : 10 tentatives/minute par e-mail + IP (clé `web-login:` + `LoginService::throttleKey`), remise à zéro au succès.
- Audits : `auth.web.login.success`, `auth.web.login.failed`, `auth.web.login.locked`, `auth.web.logout`.

### 4.5 Profil (mot de passe uniquement)
`GET /profile` + `PUT /password` (`ProfileController`), réutilise `App\Http\Requests\Auth\ChangePasswordRequest` (min 8, lettres + chiffres, confirmé, différent de l'ancien) ; `must_change_password = false`, autres sessions `sessions` supprimées, session régénérée, audit `auth.password.changed` (`channel: web`).

### 4.6 Tableau de bord
`/dashboard` (`auth`, `active`, `password.changed`, `role:super_admin,sector_admin`) affiche nom, libellé du rôle, secteur.

## 5. Routes web réelles (après adaptation)

```
ANY       /                    Illuminate\Routing\RedirectController (→ /login)
POST      api/auth/change-password / login / logout   (API inchangée)
GET|HEAD  api/auth/me
POST      api/auth/register
GET|HEAD  dashboard            dashboard › routes/web.php:9
GET|HEAD  login                login › Auth\AuthenticatedSessionController@create
POST      login                       Auth\AuthenticatedSessionController@store
POST      logout               logout › Auth\AuthenticatedSessionController@destroy
PUT       password             password.update › ProfileController@updatePassword
GET|HEAD  profile              profile.edit › ProfileController@edit
GET|HEAD  sanctum/csrf-cookie / storage/{path} (x2) / up
Showing [16] routes
```

## 6. Résultats des vérifications

### 1. Routes supprimées → 404
`/register` → 404, `/forgot-password` → 404, `/verify-email` → 404, `/reset-password/abc` → 404.
`/` → 302 `http://127.0.0.1:8124/login` ; `/dashboard` et `/profile` sans session → 302 `/login`.

### 2. admin.centre@example.test (`must_change_password = true`)
```
POST /login                       → 302 → /profile
GET  /dashboard                   → 302 → /profile      (bloqué)
GET  /profile                     → 200 (bandeau « Vous devez changer votre mot de passe… »)
PUT  /password (ChangeMe-123 → NewAdmin-456) → 302 → /dashboard
GET  /dashboard                   → 200 (Nom / Rôle: Administrateur de secteur / Secteur: Secteur Centre)
base : must_change_password = 0, failed_login_attempts = 0, last_login_at = 2026-12-16 23:30:01
```

### 3. Super admin (identifiants `.env`)
```
POST /login → 302 → /dashboard ; GET /dashboard → 200 (Super Admin / Super administrateur / Tous les secteurs)
```

### 4. Ménage et éboueur
```
POST /login menage1@example.test  → 302 → /login, message « Accès réservé aux administrateurs. »
POST /login eboueur1@example.test → 302 → /login (même refus)
sessions en base pour ces comptes : 0  → aucune session ouverte
```

### 5. Verrouillage / messages
```
#1..#4 mauvais mdp admin.centre → « Identifiants invalides. »
#5 mauvais mdp                  → « Compte temporairement verrouillé suite à plusieurs échecs de connexion. »
base : failed_login_attempts = 0, locked_until = 2026-12-16 23:46:24
bon mdp pendant le verrou       → même message de verrouillage
locked_until passé en base      → bon mdp → 302 → /dashboard ; failed=0, locked_until=NULL
e-mail inconnu                  → « Identifiants invalides. »
compte désactivé + mauvais mdp  → « Identifiants invalides. »      (générique)
compte désactivé + bon mdp      → « Ce compte est désactivé. »     (distinct)
```

### 6. Déconnexion / désactivation en session
```
POST /logout super admin        → 302 → /login
GET  /dashboard après logout    → 302 → /login
admin.centre : /dashboard 200 ; is_active=0 ; /dashboard → 302 /login + « Votre compte a été désactivé. »
puis /dashboard → 302 /login (session détruite)
```

### 7. Audit
18 lignes : `auth.web.login.success` (4), `auth.web.login.failed` (10), `auth.web.login.locked` (2), `auth.web.logout` (1), `auth.password.changed` (1, `channel: web`).
Contrôle de fuite `REGEXP 'password|token|secret'` sur `old_values`/`new_values` → **0**.
Exemples :
```
4  auth.web.login.failed  user 4 household  {"email":"menage1@example.test","reason":"role_not_allowed"}
12 auth.web.login.locked  user 2 sector_admin {"email":"admin.centre@example.test","locked_until":"2026-12-16T23:46:24+01:00"}
17 auth.web.logout        user 1 super_admin {"email":"superadmin@example.test"}
```
Aucune ligne d'audit n'est écrite pour un compte désactivé (branche `Disabled` silencieuse, comme côté API).

### 8. API non régressée
- `diff` de `route:list --path=api -v` avant/après → **aucune différence**.
- Smoke test : `POST /api/auth/login` → 200 (+token), `GET /api/auth/me` → 200, `POST /api/auth/logout` → 204, rejeu → 401.
- Compte désactivé → 403 `account_disabled` ; mauvais mot de passe → 401 « Identifiants invalides. » ; e-mail inconnu → 401.

### 9. Base finale
`php artisan migrate:fresh --seed` → `users=4, roles=4, secteurs=2, audit_logs=0, sessions=0, tokens=0, reports=0`.
`admin.centre` : `must_change_password=1`, `is_active=1`, `failed=0`, `locked_until=NULL`.
Serveur `php artisan serve --port=8124` arrêté (`taskkill`, puis `curl` → `000`).

## 7. Écarts et raisons

1. **Ordre du contrôle « compte désactivé »** : le service porte un paramètre `checkDisabledAfterPassword` — API = `false` (ordre historique : 403 avant vérification du mot de passe, comportement inchangé), web = `true` (exigence « message distinct uniquement si le mot de passe est correct »).
2. **Rôle refusé journalisé en `auth.web.login.failed`** avec `reason: role_not_allowed` (pas de nouvel événement, liste d'événements respectée) et **sans** ligne `success`.
3. **`app/Http/Requests/Auth/LoginRequest.php` restauré** après écrasement par Breeze (régression API évitée).
4. **`app/Providers/AppServiceProvider.php` modifié** : la clé du limiteur `login` passe par `LoginService::throttleKey()` (factorisation), comportement identique.
5. **Limiteur web séparé de l'API** (clé `web-login:`), même règle 10/min/e-mail+IP, mais rendu en erreur de formulaire plutôt qu'en 429 JSON.
6. **`resources/views/welcome.blade.php` supprimé** (route d'accueil remplacée par `Route::redirect('/', '/login')`, la vue Breeze référençait `route('register')` supprimée).
7. **`tests/Feature/ExampleTest.php` adapté** (302 au lieu de 200) : test scaffoldé du squelette, devenu faux après le changement d'accueil.
8. **`dashboard.blade.php` reçoit `$user` via la closure** de `routes/web.php`.
9. **Pas de `database/factories/UserFactory.php`** recréé par Breeze (dossier vide) et **pas de `HasFactory`** sur `User` : aucun test restant n'en a besoin.

## 8. Problèmes rencontrés

1. Breeze écrase `app/Http/Requests/Auth/LoginRequest.php` (même namespace que l'API) → détecté par le diff, fichier réécrit compatible avec les deux usages.
2. `npm install` lancé par `breeze:install` : ~13 min (réseau) ; `npm run build` relancé ensuite (2,4 s).
3. Tests curl sous Git Bash : `-o /dev/null` et les URL commençant par `/` sont réécrits par MSYS (`C:/Program Files/Git/...`) → contournés avec `-o NUL`/chemins de fichiers et `MSYS_NO_PATHCONV=1`.
4. `curl -X POST -L` rejoue le POST sur la redirection → 419 « Page Expired » : artefact de test, corrigé en séparant le POST du GET suivant.
5. `tests/Feature/ExampleTest` échouait (301/302 au lieu de 200) après le changement d'accueil → assertion mise à jour.

## 9. Points d'attention

1. **Aucun envoi d'e-mail** : mot de passe oublié/réinitialisation/vérification d'e-mail absents volontairement. Prévoir une procédure admin de réinitialisation.
2. **Anti-énumération** : côté web, le message « Ce compte est désactivé. » et le verrouillage distinguent des états de compte (exigé par la spécification) ; côté API le 403 `account_disabled` existe aussi. À arbitrer en production.
3. **`must_change_password`** bloque `/dashboard` en redirigeant vers `/profile` : toute future route métier doit inclure `password.changed` **et** `role:super_admin,sector_admin`.
4. **Sessions web vs tokens Sanctum** : changer son mot de passe côté web supprime les autres lignes `sessions` mais **ne révoque pas** les tokens API ; `/api/auth/change-password` fait l'inverse. Prévoir les deux pour une révocation complète.
5. **`remember_token`** absent de `users` : ne jamais réintroduire `Auth::attempt($credentials, true)` ni le champ `remember` (Breeze 2.4 n'exposait plus de `rememberToken()` dans `User`, mais la vue a été nettoyée).
6. **`config/auth.php`** pointe sur `App\Models\User` ; `AUTH_MODEL` dans `.env` pourrait le surcharger — à éviter.
7. **Tests** : plus aucun test Feature d'authentification. Les réécrire sous SQLite (`phpunit.xml` déjà forcé) en gardant `RefreshDatabase` **uniquement** en environnement `testing`.
8. **Assets** : `public/build/` est versionné par l'outil de build ; relancer `npm run build` après toute modification de `resources/`.

## 10. Liste exacte des fichiers

**Créés par moi** : `app/Enums/LoginStatus.php`, `app/Services/LoginService.php`, `app/Services/LoginResult.php`.

**Créés par Breeze (conservés)** : `app/Http/Controllers/Auth/AuthenticatedSessionController.php`, `app/Http/Controllers/ProfileController.php`, `app/View/Components/{AppLayout,GuestLayout}.php`, `resources/views/auth/login.blade.php`, `resources/views/components/*` (13 composants), `resources/views/layouts/{app,guest,navigation}.blade.php`, `resources/views/profile/{edit,partials/update-password-form}.blade.php`, `resources/views/dashboard.blade.php`, `resources/views/auth/*` (nettoyé), `routes/auth.php`, `tailwind.config.js`, `postcss.config.js`, `public/build/*`.

**Réécrits / adaptés** : `app/Http/Controllers/Api/AuthController.php`, `app/Http/Controllers/Auth/AuthenticatedSessionController.php`, `app/Http/Controllers/ProfileController.php`, `app/Http/Middleware/{EnsureUserIsActive,EnsurePasswordChanged,EnsureRole}.php`, `app/Http/Requests/Auth/LoginRequest.php`, `app/Providers/AppServiceProvider.php`, `routes/web.php`, `routes/auth.php`, `resources/views/auth/login.blade.php`, `resources/views/layouts/{app,guest,navigation}.blade.php`, `resources/views/dashboard.blade.php`, `resources/views/profile/edit.blade.php`, `resources/views/profile/partials/update-password-form.blade.php`, `tests/Feature/ExampleTest.php`, `resources/css/app.css`, `resources/js/app.js`, `package.json`, `package-lock.json`, `vite.config.js`, `composer.json`, `composer.lock`.

**Supprimés** :
- Contrôleurs : `Auth/RegisteredUserController`, `Auth/PasswordResetLinkController`, `Auth/NewPasswordController`, `Auth/EmailVerificationPromptController`, `Auth/VerifyEmailController`, `Auth/EmailVerificationNotificationController`, `Auth/ConfirmablePasswordController`, `Auth/PasswordController`.
- Requêtes : `app/Http/Requests/ProfileUpdateRequest.php`.
- Vues : `auth/register`, `auth/forgot-password`, `auth/reset-password`, `auth/verify-email`, `auth/confirm-password`, `profile/partials/update-profile-information-form`, `profile/partials/delete-user-form`, `welcome.blade.php`.
- Tests : `tests/Feature/Auth/` (6 fichiers), `tests/Feature/ProfileTest.php`.

**Non modifiés (vérifiés)** : `routes/api.php`, `app/Models/User.php`, `config/auth.php`, `bootstrap/app.php`, `phpunit.xml`, toutes les migrations, les services `SectorLocator`/`AuditLogger`, `config/mytrash.php`.
