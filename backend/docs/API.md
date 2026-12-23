# Contrat d'API — MyTrash

> Document généré à partir du code réel (`routes/api.php`, contrôleurs, middlewares, enums)
> et de **réponses réellement observées** sur un serveur local (`php artisan serve`) avec la
> base remise à zéro par `php artisan migrate:fresh --seed`.
> Aucun code applicatif n'a été modifié pour produire ce document.
>
> - Backend : Laravel 13 + Sanctum 4 — `C:\Cour L3\Dev Mobile\MyTrash\backend`
> - Captures : `docs/_captures/*.body` (corps JSON), `*.http` (code HTTP), `*.headers`
> - Script de capture : `docs/capture.sh`
> - Les blocs « Réponse réelle » sont recopiés depuis les captures ; seule l'indentation JSON a
>   été ajoutée pour la lecture (nom et ordre des champs inchangés).

## Table des matières

- [1. Généralités](#1-généralités)
  - [1.1 URL de base](#11-url-de-base)
  - [1.2 En-têtes HTTP](#12-en-têtes-http)
  - [1.3 Format de succès](#13-format-de-succès)
  - [1.4 Pagination](#14-pagination)
  - [1.5 Format des erreurs](#15-format-des-erreurs)
  - [1.6 Dates, nombres, booléens](#16-dates-nombres-booléens)
- [2. Authentification (flux Flutter)](#2-authentification-flux-flutter)
- [3. Endpoints Auth](#3-endpoints-auth)
- [4. Endpoints Ménage (`household`)](#4-endpoints-ménage-household)
- [5. Endpoints Éboueur (`collector`)](#5-endpoints-éboueur-collector)
- [6. Endpoints Admin (`admin`)](#6-endpoints-admin-admin)
- [7. Endpoints communs (tous rôles)](#7-endpoints-communs-tous-rôles)
  - [7.0 `GET /api/sector` — secteur de l'utilisateur connecté](#70-get-apisector--secteur-de-lutilisateur-connecté)
- [8. Référentiels (enums et valeurs exactes)](#8-référentiels-enums-et-valeurs-exactes)
- [9. Modèles de données (pour les classes Dart)](#9-modèles-de-données-pour-les-classes-dart)
- [10. Particularités à connaître côté mobile](#10-particularités-à-connaître-côté-mobile)
- [11. Ce que l'API ne fait PAS encore](#11-ce-que-lapi-ne-fait-pas-encore)
- [12. Annexe : reproduction, non testé, incohérences](#12-annexe--reproduction-non-testé-incohérences)

---

## 1. Généralités

### 1.1 URL de base

| Environnement | URL de base |
|---|---|
| Serveur local (`php artisan serve`) | `http://127.0.0.1:8000` |
| Émulateur Android (même machine) | `http://10.0.2.2:8000` |
| Appareil physique sur le réseau local | `http://<IP-du-PC>:8000` |

Toutes les routes métier sont préfixées par **`/api`**. Il n'y a **pas de versionnement** d'URL
(`/api/v1` n'existe pas). Le domaine métier est `routes/api.php` ; les routes web de Breeze
(`/login`, `/dashboard`, `/profile`) ne concernent pas l'application Flutter.

### 1.2 En-têtes HTTP

| En-tête | Obligatoire | Valeur |
|---|---|---|
| `Accept` | Recommandé | `application/json` |
| `Content-Type` | Oui dès qu'il y a un corps | `application/json` |
| `Authorization` | Oui hors `register` / `login` | `Bearer <token>` |

Toutes les erreurs des chemins `/api/*` sont rendues en JSON **même sans en-tête `Accept`**
(vérifié : `Accept: text/html` renvoie quand même du JSON), grâce à
`$exceptions->shouldRenderJsonWhen(fn ($r) => $r->is('api/*') || $r->expectsJson())` dans
`bootstrap/app.php`. CORS : `Access-Control-Allow-Origin: *` (valeur Laravel par défaut).

### 1.3 Format de succès

Deux formes seulement :

```json
{ "message": "Texte en français", "data": {} }
```

- `data` peut être un objet, un tableau, ou `null` (ex. suppression).
- `message` est toujours une chaîne en français.
- **Exception** : `POST /api/auth/logout` répond `204 No Content`, **sans corps**.
- `POST /api/auth/login` et `POST /api/auth/register` renvoient un objet **sans** `message`/`data`
  (voir §2 et §3).

### 1.4 Pagination

Toutes les listes paginées utilisent **`per_page = 15`** (valeur fixe, non configurable par le
client) et acceptent uniquement le paramètre de requête **`page`** (1-based) :
`GET /api/admin/users?page=2`.

La réponse ajoute un bloc `meta` **avec exactement ces quatre champs** :

```json
"meta": { "current_page": 1, "per_page": 15, "last_page": 1, "total": 2 }
```

Il n'y a **ni `links`, ni `first_page_url`, ni `next_page_url`** : le client calcule ses URL.
Une page au-delà de `last_page` renvoie `data: []` (voir capture `col-02b-reports-page-2`).

Listes paginées : `household/reports`, `collector/reports`, `collector/sector-change-requests`,
`admin/reports`, `admin/households`, `admin/users`, `admin/sectors`,
`admin/sector-change-requests`, `admin/audit-logs`.

Listes **non** paginées : `collector/route` (objet), `collector/map` et `admin/map`
(tableau complet de tous les ménages du périmètre).

### 1.5 Format des erreurs

| Code | Quand | Corps |
|---|---|---|
| **401** | pas de jeton, jeton inconnu/révoqué, identifiants faux | `{"message":"Unauthenticated."}` ou `{"message":"Identifiants invalides."}` |
| **403** | rôle non autorisé, mot de passe provisoire non changé, compte désactivé, règle métier admin | `{"message":"..."}` (+ `"code"` dans 3 cas) |
| **404** | ressource inexistante/hors périmètre, route inconnue | `{"message":"..."}` (message technique Laravel pour les modèles) |
| **405** | verbe HTTP non supporté | `{"message":"The DELETE method is not supported…"}` + en-tête `Allow` |
| **409** | conflit métier (déjà en attente, déjà traité, déjà ramassé…) | `{"message":"..."}` |
| **422** | validation `FormRequest`/`validate()` ou règle métier de validation | `{"message":"...","errors":{champ:[messages]}}` |
| **423** | compte verrouillé temporairement | `{"message":"...","code":"account_locked","locked_until":"..."}` |
| **429** | trop de tentatives de connexion/inscription | `{"message":"...","code":"too_many_attempts"}` |
| **500** | erreur serveur | *non testé (aucun cas déclenché volontairement)* |

**Seuls quatre `code` existent** dans tout le contrat : `password_change_required`,
`account_disabled`, `account_locked`, `too_many_attempts`. Ailleurs, se fier au code HTTP
(et à `errors` pour les 422) plutôt qu'à `message`.

#### 401 — pas de jeton / jeton invalide

```bash
curl -i http://127.0.0.1:8000/api/auth/me -H "Accept: application/json"
```

HTTP 401

```
{
    "message": "Unauthenticated."
}
```


#### 401 — identifiants invalides (login)

HTTP 401

```
{
    "message": "Identifiants invalides."
}
```


#### 403 — rôle non autorisé (middleware `role`)

Un ménage qui appelle une route admin. Corps identique pour toutes les routes d'un autre rôle.

HTTP 403 — `GET /api/admin/stats` avec un jeton `household`

```
{
    "message": "Accès refusé pour votre rôle."
}
```


#### 403 — mot de passe provisoire non changé (middleware `password.changed`)

HTTP 403 — `GET /api/admin/stats` avec un jeton `sector_admin` et `must_change_password = true`

```
{
    "message": "Vous devez changer votre mot de passe avant de continuer.",
    "code": "password_change_required"
}
```


#### 403 — compte désactivé (middleware `active`)

HTTP 403 — jeton encore valide sur un compte passé à `is_active = false` hors API (ex. panneau web)

```
{
    "message": "Compte désactivé.",
    "code": "account_disabled"
}
```


> **Ce middleware supprime tous les jetons de l'utilisateur** au passage : l'appel suivant avec
> le même jeton renvoie `401 Unauthenticated` (observé : `err-12-business-route-on-disabled-account`
> → 401). Quand la désactivation passe par l'API admin
> (`PATCH /admin/users/{id}/deactivate`), les jetons sont déjà révoqués : le mobile voit
> directement **401**, pas 403.

#### 404 — ressource inexistante

Deux messages différents, tous deux en **anglais technique** (non traduits) :

HTTP 404 — `GET /api/admin/households/999999`

```
{
    "message": "No query results for model [App\\Models\\User] 999999"
}
```


HTTP 404 — route inconnue `GET /api/inexistant`

```
{
    "message": "The route api/inexistant could not be found."
}
```


> Un `404` **métier** peut aussi porter un `data: null` :
> `{"message":"Signalement introuvable dans votre secteur.","data":null}` (`col-08`).

#### 405 — verbe non supporté

HTTP 405 — `DELETE /api/auth/me`

```
{
    "message": "The DELETE method is not supported for route api/auth/me. Supported methods: GET, HEAD."
}
```


#### 409 — conflit métier

HTTP 409 — deuxième signalement alors qu'un signalement est déjà en attente

```
{
    "message": "Vous avez déjà un signalement en attente."
}
```


#### 422 — structure des erreurs de validation

`message` = **premier** message d'erreur, suffixé de ` (and N more error[s])` quand il y en a
plusieurs. `errors` = objet `champ → tableau de messages` (un champ peut porter plusieurs messages).

HTTP 422 — `POST /api/auth/register` avec plusieurs champs invalides

```
{
    "message": "Le nom est obligatoire. (and 6 more errors)",
    "errors": {
        "name": [
            "Le nom est obligatoire."
        ],
        "email": [
            "L'adresse e-mail n'est pas valide."
        ],
        "password": [
            "La confirmation du mot de passe ne correspond pas.",
            "Le mot de passe doit contenir au moins 8 caractères.",
            "Le mot de passe doit contenir au moins un chiffre."
        ],
        "latitude": [
            "La latitude doit être comprise entre -90 et 90."
        ],
        "longitude": [
            "La longitude doit être comprise entre -180 et 180."
        ]
    }
}
```


HTTP 422 — règle métier renvoyée sous forme de validation (`invalid(..., 422)`)

```
{
    "message": "Votre position est hors des secteurs couverts.",
    "errors": {
        "latitude": [
            "Votre position est hors des secteurs couverts."
        ]
    }
}
```


> Toutes les règles ne sont pas traduites : il n'y a **pas de dossier `lang/`**. Les messages
> levés par le code sont en français ; ceux de Laravel par défaut restent en anglais, ex.
> `"The selected status is invalid."`, `"The selected role is invalid."`,
> `"The to field must be a date after or equal to from."` (captures `adm-05`, `adm-12`, `adm-54`).

#### 423 — compte verrouillé

HTTP 423 — 5ᵉ échec de mot de passe consécutif

```
{
    "message": "Compte temporairement verrouillé.",
    "code": "account_locked",
    "locked_until": "2026-12-17T22:14:10+01:00"
}
```


#### 429 — trop de tentatives

HTTP 429 — 11ᵉ connexion en moins d'une minute sur le même couple e-mail + IP

```
{
    "message": "Trop de tentatives de connexion. Réessayez dans une minute.",
    "code": "too_many_attempts"
}
```


En-têtes réels de cette réponse :

```http
HTTP/1.1 429 Too Many Requests
X-RateLimit-Limit: 10
X-RateLimit-Remaining: 0
Retry-After: 51
X-RateLimit-Reset: 1797535462
```

### 1.6 Dates, nombres, booléens

- **Dates** : ISO 8601 avec décalage horaire, ex. `"2026-12-17T20:25:20+01:00"`
  (le décalage vient de `DB_TIMEZONE=+01:00`). `DateTime.parse()` de Dart fonctionne directement.
- **Champs nullables** : `null`, jamais absents — sauf `must_change_password` à l'inscription,
  et `meta` / `errors` qui n'apparaissent que dans leur cas.
- **Latitude / longitude** : toujours des `double` JSON (`6.3703`), jamais des chaînes, même si la
  base stocke des `DECIMAL(10,7)`.
- **Distances** : entiers en mètres (`distance_m`, `distance_from_previous_m`, `total_m`).
- **Booléens** : vrais booléens JSON (`true` / `false`).

### 1.7 Jeu de données de démonstration

`php artisan migrate:fresh --seed` recharge désormais un jeu de démonstration complet
(7 secteurs de Cotonou, 241 comptes, 250 signalements sur 30 jours, 8 demandes de secteur,
61 entrées d'audit). Détail des comptes et des volumes : [`docs/SEED.md`](SEED.md).

Ce jeu de données **ne modifie aucun endpoint ni aucun champ** : il ne fait que remplir les
tables existantes, y compris `sectors.boundary`, dont le format et l'ordre des coordonnées
restent ceux décrits plus bas (`Polygon` GeoJSON, `[longitude, latitude]`).

Les contours des 7 secteurs de démonstration sont livrés dans
`database/data/sectors.geojson`. Ils s'appuient sur les centroïdes de quartiers issus
d'OpenStreetMap — « © contributeurs OpenStreetMap (ODbL) »,
<https://www.openstreetmap.org/copyright> ; les tracés eux-mêmes sont dessinés pour la démo,
OpenStreetMap ne publiant pas de polygones pour ces quartiers.

---

## 2. Authentification (flux Flutter)

### 2.1 États et réactions attendues dans l'app

Trois middlewares s'empilent sur toutes les routes métier, dans cet ordre :
`auth:sanctum` → `active` → `password.changed` → `role:<rôles>`.

| Situation | HTTP | `code` | Réaction attendue |
|---|---|---|---|
| Pas de jeton / jeton révoqué | 401 | — | Purger le stockage, écran de connexion |
| `must_change_password = true` | 403 | `password_change_required` | Écran « changer le mot de passe » (ne pas déconnecter) |
| Compte désactivé | 403, ou 401 si jetons révoqués | `account_disabled` | Purger, message « compte désactivé » |
| Verrouillé | 423 | `account_locked` | Afficher un compte à rebours depuis `locked_until` |
| Trop d'essais | 429 | `too_many_attempts` | Respecter `Retry-After` (secondes) |
| Rôle insuffisant | 403 | — | Bug de navigation côté app, ne pas boucler |
| E-mail ou mot de passe faux | 401 | — | Message générique, ne pas préciser lequel |

```
 [aucun jeton] --register (ménage)--> [jeton + user]
       |
       +--login--> [jeton + user] --must_change_password=true--> change-password --> routes métier
                                    \-- must_change_password=false ------------------^
```

### 2.2 Étape 1 — `POST /api/auth/register` (ménage uniquement)

`role_id` / `sector_id` envoyés par le client sont **ignorés** : le rôle est forcé à `household`
et le secteur est déduit des coordonnées par `SectorLocator`. Limite : `throttle:10,1`
(10 appels/minute par IP).

| Champ | Type | Obligatoire | Règle |
|---|---|---|---|
| `name` | string | oui | ≤ 255 |
| `email` | string | oui | e-mail valide, unique dans `users` |
| `phone` | string | non | ≤ 30 |
| `password` | string | oui | ≥ 8, au moins une lettre et un chiffre |
| `password_confirmation` | string | oui | identique à `password` |
| `latitude` | number | oui | -90..90, **doit tomber dans un secteur** |
| `longitude` | number | oui | -180..180, **doit tomber dans un secteur** |
| `address_note` | string | non | ≤ 255 |
| `device_name` | string | non | ≤ 100, libellé du jeton (défaut `mobile`) |

```bash
curl -X POST http://127.0.0.1:8000/api/auth/register \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -d '{"name":"Ménage Inscription","email":"menage2@example.test","phone":"+237600000002",
       "password":"Inscription-1x","password_confirmation":"Inscription-1x",
       "latitude":6.3712,"longitude":2.3915,"address_note":"Près du marché",
       "device_name":"flutter-android"}'
```

HTTP 201 — **ni `message`, ni `data`, ni `must_change_password`** :

```
{
    "token": "7|yMVPSVDBsL2fWj1yGe0ZQ2dTNEY4LcAwab7Mgfy9e3a35fca",
    "token_type": "Bearer",
    "user": {
        "id": 5,
        "name": "Ménage Inscription",
        "email": "menage2@example.test",
        "phone": "+237600000002",
        "role": "household",
        "sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "latitude": 6.3712,
        "longitude": 2.3915,
        "address_note": "Près du marché",
        "is_active": true,
        "must_change_password": false,
        "last_login_at": null
    }
}
```


Erreurs :

| HTTP | Cas | `message` |
|---|---|---|
| 422 | position hors secteur | `Votre position est hors des secteurs couverts.` (`errors.latitude`) |
| 422 | e-mail déjà utilisé | `Cette adresse e-mail est déjà utilisée.` (`errors.email`) |
| 422 | validation | voir `errors.*` (nom, e-mail, mot de passe, coordonnées) |
| 429 | > 10 inscriptions/minute par IP | `{"message":"Trop de tentatives. Réessayez dans une minute.","code":"too_many_attempts"}` + `Retry-After` (harmonisé avec login, capture `cs-04-register-429`) |

Injection de rôle ignorée (le compte créé est un ménage) :

```
{
    "token": "8|T3xk6ZUt28QtzYfp2bH6CgzxbRh2zsIEDISt6J8Rd6a5a82c",
    "token_type": "Bearer",
    "user": {
        "id": 6,
        "name": "Menage Role Force",
        "email": "role.force@example.test",
        "phone": null,
        "role": "household",
        "sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "latitude": 6.3712,
        "longitude": 2.3915,
        "address_note": null,
        "is_active": true,
        "must_change_password": false,
        "last_login_at": null
    }
}
```


### 2.3 Étape 2 — `POST /api/auth/login`

Corps : `email` (obligatoire), `password` (obligatoire), `device_name` (optionnel, ≤ 100).
Limite : **10 tentatives/minute par couple e-mail + IP** (`throttle:login`).

```bash
curl -X POST http://127.0.0.1:8000/api/auth/login \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -d '{"email":"eboueur1@example.test","password":"Eboueur-2026x","device_name":"flutter-ios"}'
```

HTTP 200 — réponse exacte d'un succès :

```
{
    "token": "5|YHLCKgMmYe97cwJ6VmNlWJ5fErXyaK44q1bTm5Dq7eda1912",
    "token_type": "Bearer",
    "user": {
        "id": 3,
        "name": "Éboueur Centre 1",
        "email": "eboueur1@example.test",
        "phone": null,
        "role": "collector",
        "sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "latitude": null,
        "longitude": null,
        "address_note": null,
        "is_active": true,
        "must_change_password": false,
        "last_login_at": "2026-12-17T21:56:54+01:00"
    },
    "must_change_password": false
}
```


- `token` : à conserver tel quel (Secure Storage). Format **`<id>|<48 caractères`**
  (ex. `1|Rw56SddzhO…`), puis `Authorization: Bearer 1|Rw56…`.
- `token_type` : toujours `"Bearer"`.
- `user` : objet `User` complet (§9.1), `role` et `sector` inclus.
- `must_change_password` : présent **à la racine** et **dans `user`**, toujours identique.
- Le jeton Sanctum **n'expire pas** (`config/sanctum.php` : `'expiration' => null`). Il ne meurt
  qu'à `logout`, à un changement/réinitialisation de mot de passe, à une désactivation ou une
  suppression du compte.

Erreurs de `login` :

| HTTP | `code` | Corps |
|---|---|---|
| 401 | — | `{"message":"Identifiants invalides."}` (e-mail inconnu **ou** mot de passe faux) |
| 403 | `account_disabled` | `{"message":"Compte désactivé.","code":"account_disabled"}` |
| 423 | `account_locked` | `{"message":"Compte temporairement verrouillé.","code":"account_locked","locked_until":"…"}` |
| 422 | — | `email`/`password` manquant, e-mail mal formé |
| 429 | `too_many_attempts` | voir §1.5 |

> La branche `forbidden_role` (`Accès réservé aux administrateurs.`) existe dans le contrôleur mais
> n'est **jamais atteinte par l'API** : `LoginService::attempt()` est appelé sans restriction de
> rôle. Elle ne concerne que le panneau web.

Compte désactivé :

```
{
    "message": "Compte désactivé.",
    "code": "account_disabled"
}
```


### 2.4 Étape 3 — si `must_change_password = true`

1. `POST /api/auth/login` renvoie `200` **avec un jeton valide** et `must_change_password: true`.
   L'utilisateur est authentifié, mais bridé sur toutes les routes métier.
2. **Toute** route métier (ménage, éboueur, admin, `device-tokens`) répond alors :

   HTTP 403

   ```
{
    "message": "Vous devez changer votre mot de passe avant de continuer.",
    "code": "password_change_required"
}
```


   L'app doit brancher **directement** sur l'écran « définir un nouveau mot de passe » — sans
   proposer « se déconnecter / réessayer ». Seules ces routes restent utilisables dans cet état :
   `GET /api/auth/me`, `POST /api/auth/change-password`, `POST /api/auth/logout`.
3. Après `change-password` : le jeton courant **reste valide**, **tous les autres jetons de
   l'utilisateur sont révoqués**, et `must_change_password` passe à `false`.

Ce cas est produit par : la création d'un compte par un admin (§6, `POST /admin/users`), une
réinitialisation de mot de passe admin (`POST /admin/users/{id}/reset-password`), et les comptes
seedés `admin.centre@example.test` / `eboueur1@example.test` (mot de passe initial `ChangeMe-123`).

### 2.5 Étape 4 — `POST /api/auth/change-password`

Corps : `current_password` (obligatoire), `password` (obligatoire, ≥ 8, lettres + chiffres,
différent de l'actuel), `password_confirmation` (obligatoire).

```bash
curl -X POST http://127.0.0.1:8000/api/auth/change-password \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"current_password":"ChangeMe-123","password":"Nouveau-2026x",
       "password_confirmation":"Nouveau-2026x"}'
```

HTTP 200 :

```
{
    "message": "Mot de passe mis à jour.",
    "user": {
        "id": 2,
        "name": "Admin Centre",
        "email": "admin.centre@example.test",
        "phone": null,
        "role": "sector_admin",
        "sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "latitude": null,
        "longitude": null,
        "address_note": null,
        "is_active": true,
        "must_change_password": false,
        "last_login_at": "2026-12-17T21:56:40+01:00"
    }
}
```


Erreur — mot de passe actuel faux (422 sur `current_password`) :

```
{
    "message": "Le mot de passe actuel est incorrect.",
    "errors": {
        "current_password": [
            "Le mot de passe actuel est incorrect."
        ]
    }
}
```


> Cette route n'est **pas** protégée par `password.changed` (c'est elle qui lève le drapeau),
> mais elle l'est par `active`. Réponse : `message` + `user`, **pas** d'enveloppe `data`.

### 2.6 Étape 5 — `POST /api/auth/logout`

HTTP **204**, corps vide. Supprime **uniquement le jeton utilisé** (les autres appareils restent
connectés).

```bash
curl -i -X POST http://127.0.0.1:8000/api/auth/logout -H "Authorization: Bearer $TOKEN"
```

Après quoi le même jeton donne 401 : `auth-18-me-after-logout` → `{"message":"Unauthenticated."}`.

> Si le jeton est déjà mort, `logout` renvoie **401**. L'app doit donc traiter 204 **et** 401
> comme « déconnecté ».

### 2.7 Étape 6 — `GET /api/auth/me`

Renvoie l'utilisateur courant sous la clé `user` (même objet que `login.user`, sans `data`).

```
{
    "user": {
        "id": 4,
        "name": "Ménage Test 1",
        "email": "menage1@example.test",
        "phone": null,
        "role": "household",
        "sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "latitude": 6.3703,
        "longitude": 2.3912,
        "address_note": null,
        "is_active": true,
        "must_change_password": false,
        "last_login_at": "2026-12-17T21:56:34+01:00"
    }
}
```


### 2.8 Verrouillage après 5 essais

- `failed_login_attempts` s'incrémente à chaque mot de passe faux, et **repasse à 0 à chaque
  connexion réussie**.
- Au **5ᵉ** échec : `locked_until = maintenant + 15 min` (`config/mytrash.php`, réglable par
  `MYTRASH_LOGIN_MAX_ATTEMPTS` / `MYTRASH_LOGIN_LOCK_MINUTES`) ; le compteur est remis à 0.
- Pendant le verrouillage, **même le bon mot de passe** renvoie 423 : le verrou est testé avant
  le mot de passe.

HTTP 423 — 5ᵉ échec :

```
{
    "message": "Compte temporairement verrouillé.",
    "code": "account_locked",
    "locked_until": "2026-12-17T22:14:10+01:00"
}
```


HTTP 423 — bon mot de passe pendant le verrouillage :

```
{
    "message": "Compte temporairement verrouillé.",
    "code": "account_locked",
    "locked_until": "2026-12-17T22:14:10+01:00"
}
```


`locked_until` est un ISO 8601 avec offset : l'app peut afficher un compte à rebours. Durée par
défaut : **15 minutes**.

### 2.9 Limiteur réseau (429)

Limiteur **distinct** du verrouillage de compte, appliqué par IP + e-mail avant toute
vérification : 10 tentatives/minute, puis 429 + `Retry-After` en secondes (voir §1.5).

---

## 3. Endpoints Auth

| Méthode | URL | Rôles | Middlewares |
|---|---|---|---|
| POST | `/api/auth/register` | public | `throttle:register` (10/min par IP) |
| POST | `/api/auth/login` | public | `throttle:login` |
| POST | `/api/auth/logout` | authentifié | `auth:sanctum`, `active` |
| GET | `/api/auth/me` | authentifié | `auth:sanctum`, `active` |
| POST | `/api/auth/change-password` | authentifié | `auth:sanctum`, `active` |

Corps, réponses réelles et erreurs : voir §2 (non répétés ici).

---

## 4. Endpoints Ménage (`household`)

Préfixe `/api/household`, middleware `role:household`. Un jeton d'un autre rôle reçoit
`403 {"message":"Accès refusé pour votre rôle."}`.

| Méthode | URL | Rôle | Réponse |
|---|---|---|---|
| POST | `/api/household/reports` | household | 201 `data` = `Report` |
| GET | `/api/household/reports` | household | 200 paginé de `Report` |
| GET | `/api/household/reports/{report}` | household | 200 `data` = `Report` |
| PATCH | `/api/household/reports/{report}/cancel` | household | 200 `data` = `Report` |
| GET | `/api/household/status` | household | 200 `data` = `Report` ou `null` |
| PATCH | `/api/household/location` | household | 200 `data` = position + secteur |

### 4.1 `POST /api/household/reports` — créer un signalement

Aucun corps de requête. La position et le secteur sont ceux **enregistrés sur le compte** (pas
ceux envoyés ici). Un ménage ne peut avoir qu'**un seul** signalement `pending` à la fois
(index unique `pending_household_id`).

```bash
curl -X POST http://127.0.0.1:8000/api/household/reports \
  -H "Accept: application/json" -H "Authorization: Bearer $MENAGE_TOKEN"
```

HTTP 201 :

```
{
    "message": "Signalement enregistré.",
    "data": {
        "id": 1,
        "status": "pending",
        "latitude": 6.3703,
        "longitude": 2.3912,
        "sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "reported_at": "2026-12-17T21:57:09+01:00",
        "collected_at": null,
        "collector": null
    }
}
```


Erreurs :

| HTTP | `message` | Cause |
|---|---|---|
| 409 | `Vous avez déjà un signalement en attente.` | un signalement `pending` existe déjà |
| 409 | `Votre position n'est pas encore enregistrée dans un secteur.` | `latitude`/`longitude`/`sector_id` nuls en base |

```
{
    "message": "Vous avez déjà un signalement en attente."
}
```


### 4.2 `GET /api/household/reports` — historique

Query : `page` (facultatif, défaut 1). Tri : `reported_at` puis `id`, **décroissants**.
`per_page` = 15. Contient **tous** les statuts (pending, collected, cancelled).

```bash
curl "http://127.0.0.1:8000/api/household/reports?page=1" \
  -H "Accept: application/json" -H "Authorization: Bearer $MENAGE_TOKEN"
```

HTTP 200 :

```
{
    "message": "Historique des signalements.",
    "data": [
        {
            "id": 1,
            "status": "pending",
            "latitude": 6.3703,
            "longitude": 2.3912,
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "reported_at": "2026-12-17T21:57:09+01:00",
            "collected_at": null,
            "collector": null
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 1
    }
}
```


### 4.3 `GET /api/household/reports/{report}` — détail

`{report}` doit être numérique (`whereNumber`). Un signalement d'un autre ménage renvoie **404**,
pas 403.

```bash
curl http://127.0.0.1:8000/api/household/reports/1 \
  -H "Accept: application/json" -H "Authorization: Bearer $MENAGE_TOKEN"
```

HTTP 200 :

```
{
    "message": "Signalement récupéré.",
    "data": {
        "id": 1,
        "status": "pending",
        "latitude": 6.3703,
        "longitude": 2.3912,
        "sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "reported_at": "2026-12-17T21:57:09+01:00",
        "collected_at": null,
        "collector": null
    }
}
```


Erreurs : `404` si inconnu ou appartenant à un autre ménage, `404` de route si `{report}`
n'est pas numérique (`GET /api/household/reports/abc` → capture `err-07-id-non-numerique`).

```
{
    "message": "No query results for model [App\\Models\\Report] 999999"
}
```


### 4.4 `PATCH /api/household/reports/{report}/cancel` — annuler

Sans corps. Possible **uniquement** si `status = pending` ; libère la contrainte « un seul
signalement en attente ».

```bash
curl -X PATCH http://127.0.0.1:8000/api/household/reports/3/cancel \
  -H "Accept: application/json" -H "Authorization: Bearer $MENAGE_TOKEN"
```

HTTP 200 :

```
{
    "message": "Signalement annulé.",
    "data": {
        "id": 3,
        "status": "cancelled",
        "latitude": 6.3703,
        "longitude": 2.3912,
        "sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "reported_at": "2026-12-17T21:57:42+01:00",
        "collected_at": null,
        "collector": null
    }
}
```


Erreurs : `409` si le signalement n'est plus `pending`, `404` avec `data: null` s'il n'appartient
pas au ménage.

```
{
    "message": "Seul un signalement en attente peut être annulé."
}
```


```
{
    "message": "Signalement introuvable.",
    "data": null
}
```


### 4.5 `GET /api/household/status` — état de l'écran d'accueil

Renvoie le signalement `pending` courant, ou `data: null` s'il n'y en a aucun.

```bash
curl http://127.0.0.1:8000/api/household/status \
  -H "Accept: application/json" -H "Authorization: Bearer $MENAGE_TOKEN"
```

HTTP 200 — avec signalement en attente :

```
{
    "message": "Un signalement est en attente.",
    "data": {
        "id": 1,
        "status": "pending",
        "latitude": 6.3703,
        "longitude": 2.3912,
        "sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "reported_at": "2026-12-17T21:57:09+01:00",
        "collected_at": null,
        "collector": null
    }
}
```


HTTP 200 — sans signalement (`message` différent, `data: null`) :

```
{
    "message": "Aucun signalement en attente.",
    "data": null
}
```


### 4.6 `PATCH /api/household/location` — mettre à jour la position

| Champ | Type | Obligatoire | Règle |
|---|---|---|---|
| `latitude` | number | oui | -90..90, message FR |
| `longitude` | number | oui | -180..180, message FR |

La position doit tomber dans un secteur (tolérance de bordure : **50 m**,
`BOUNDARY_TOLERANCE_METERS`). Le secteur du ménage est **recalculé** : un ménage peut donc
changer de secteur lui-même.

```bash
curl -X PATCH http://127.0.0.1:8000/api/household/location \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -H "Authorization: Bearer $MENAGE_TOKEN" \
  -d '{"latitude":6.3750,"longitude":2.3950}'
```

HTTP 200 :

```
{
    "message": "Position mise à jour.",
    "data": {
        "latitude": 6.375,
        "longitude": 2.395,
        "sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        }
    }
}
```


Changement de secteur effectif (même endpoint, coordonnées du secteur Nord) :

```
{
    "message": "Position mise à jour.",
    "data": {
        "latitude": 6.385,
        "longitude": 2.395,
        "sector": {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01"
        }
    }
}
```


Erreurs :

| HTTP | `message` | Cause |
|---|---|---|
| 422 | `Impossible de changer de position : un signalement est en attente.` | `errors.latitude` |
| 422 | `Votre position est hors des secteurs couverts.` | `errors.latitude` |
| 422 | `La latitude doit être comprise entre -90 et 90. (and 1 more error)` | validation |

```
{
    "message": "Impossible de changer de position : un signalement est en attente.",
    "errors": {
        "latitude": [
            "Un signalement est en attente."
        ]
    }
}
```


```
{
    "message": "La latitude doit être comprise entre -90 et 90. (and 1 more error)",
    "errors": {
        "latitude": [
            "La latitude doit être comprise entre -90 et 90."
        ],
        "longitude": [
            "La longitude doit être comprise entre -180 et 180."
        ]
    }
}
```


---

## 5. Endpoints Éboueur (`collector`)

Préfixe `/api/collector`, middleware `role:collector`. Toutes les lectures sont **cloisonnées au
secteur de l'éboueur** (`sector_id`) : un signalement d'un autre secteur est introuvable (404).

| Méthode | URL | Réponse |
|---|---|---|
| GET | `/api/collector/reports` | 200 paginé, tri par distance |
| POST | `/api/collector/reports/{report}/collect` | 200 objet court |
| GET | `/api/collector/route` | 200 objet `RouteResponse` |
| POST | `/api/collector/location` | 200 objet court |
| GET | `/api/collector/sector-change-requests` | 200 paginé |
| POST | `/api/collector/sector-change-requests` | 201 `data` = `SectorChangeRequest` |
| GET | `/api/collector/sectors` | 200 tableau de secteurs disponibles |
| GET | `/api/collector/map` | 200 tableau `MapMarker` |

### 5.1 `GET /api/collector/reports` — signalements en attente du secteur

Query params :

| Paramètre | Obligatoire | Règle | Effet |
|---|---|---|---|
| `latitude` | non | -90..90 | si `latitude` **et** `longitude` sont fournis : ajout de `distance_m` et tri par distance croissante |
| `longitude` | non | -180..180 | idem |
| `page` | non | entier ≥ 1 | pagination |

Sans position, le tri est `reported_at` décroissant et `distance_m` vaut `null`.

```bash
curl "http://127.0.0.1:8000/api/collector/reports?latitude=6.3703&longitude=2.3912" \
  -H "Accept: application/json" -H "Authorization: Bearer $EBOUEUR_TOKEN"
```

HTTP 200 — avec position, **triée par distance** :

```
{
    "message": "Signalements en attente.",
    "data": [
        {
            "id": 1,
            "household": {
                "name": "Ménage Test 1",
                "phone": null
            },
            "latitude": 6.3703,
            "longitude": 2.3912,
            "distance_m": 0,
            "created_at": "2026-12-17T21:57:09+01:00"
        },
        {
            "id": 2,
            "household": {
                "name": "Ménage Inscription",
                "phone": "+237600000002"
            },
            "latitude": 6.3712,
            "longitude": 2.3915,
            "distance_m": 105,
            "created_at": "2026-12-17T21:57:23+01:00"
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 2
    }
}
```


HTTP 200 — sans position (`distance_m: null`) :

```
{
    "message": "Signalements en attente.",
    "data": [
        {
            "id": 2,
            "household": {
                "name": "Ménage Inscription",
                "phone": "+237600000002"
            },
            "latitude": 6.3712,
            "longitude": 2.3915,
            "distance_m": null,
            "created_at": "2026-12-17T21:57:23+01:00"
        },
        {
            "id": 1,
            "household": {
                "name": "Ménage Test 1",
                "phone": null
            },
            "latitude": 6.3703,
            "longitude": 2.3912,
            "distance_m": null,
            "created_at": "2026-12-17T21:57:09+01:00"
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 2
    }
}
```


Page au-delà de la dernière :

```
{
    "message": "Signalements en attente.",
    "data": [],
    "meta": {
        "current_page": 2,
        "per_page": 15,
        "last_page": 1,
        "total": 2
    }
}
```


Erreurs : `422 {"message":"Aucun secteur associé à votre compte."}` si l'éboueur n'a pas de
secteur (non testé : aucun éboueur sans secteur dans les données de test) ; `422` si
`latitude`/`longitude` sont hors bornes.

### 5.2 `POST /api/collector/reports/{report}/collect` — confirmer le ramassage

Sans corps. Passe le signalement à `collected`, renseigne `collected_at` / `collected_by` et
libère la contrainte « un seul signalement en attente par ménage ».

```bash
curl -X POST http://127.0.0.1:8000/api/collector/reports/1/collect \
  -H "Accept: application/json" -H "Authorization: Bearer $EBOUEUR_TOKEN"
```

HTTP 200 — attention, la forme diffère de celle de `household/reports` :

```
{
    "message": "Ramassage confirmé.",
    "data": {
        "id": 1,
        "status": "collected",
        "collected_at": "2026-12-17T21:57:31+01:00",
        "collected_by": 3
    }
}
```


Erreurs :
- `409 {"message":"Ce signalement n'est plus en attente."}` (déjà ramassé ou annulé)
- `404 {"message":"Signalement introuvable dans votre secteur.","data":null}` (inconnu **ou**
  autre secteur)

```
{
    "message": "Ce signalement n'est plus en attente."
}
```


```
{
    "message": "Signalement introuvable dans votre secteur.",
    "data": null
}
```


### 5.3 `GET /api/collector/route` — tournée optimisée

Query params : `latitude` et `longitude` **obligatoires** (point de départ). Algorithme « plus
proche voisin enchaîné » : à chaque étape, le signalement `pending` du secteur le plus proche du
point courant. Les distances (`distance_from_previous_m`, `total_m`) restent **à vol d'oiseau**
(Haversine) ; le **tracé routier** est fourni séparément dans `geometry` avec le champ `mode`.

Tracé : `POST https://api.heigit.org/openrouteservice/v2/directions/driving-car/geojson`
(HeiGIT / openrouteservice), clé `ORS_API_KEY` en en-tête `Authorization`, profil `driving-car`,
limite hébergée **50 points par requête** (découpage automatique au-delà), quota Standard
2 000 requêtes/jour et 40/minute. Budget total **10 s** ; en cas d'échec, de quota dépassé,
de clé absente ou de dépassement du délai, la réponse passe en `mode: "approximate"` avec des
segments droits (aucune erreur, jamais de 500). Sans étape : aucun appel externe, `geometry: []`.

```bash
curl "http://127.0.0.1:8000/api/collector/route?latitude=6.3703&longitude=2.3912" \
  -H "Accept: application/json" -H "Authorization: Bearer $EBOUEUR_TOKEN"
```

HTTP 200 :

```
{
    "message": "Tournée calculée.",
    "data": {
        "start": {
            "latitude": 6.3703,
            "longitude": 2.3912
        },
        "steps": [
            {
                "step": 1,
                "id": 1,
                "household": {
                    "name": "Ménage Test 1",
                    "phone": null
                },
                "latitude": 6.3703,
                "longitude": 2.3912,
                "distance_from_previous_m": 0,
                "created_at": "2026-12-17T21:57:09+01:00"
            },
            {
                "step": 2,
                "id": 2,
                "household": {
                    "name": "Ménage Inscription",
                    "phone": "+237600000002"
                },
                "latitude": 6.3712,
                "longitude": 2.3915,
                "distance_from_previous_m": 105,
                "created_at": "2026-12-17T21:57:23+01:00"
            }
        ],
        "count": 2,
        "total_m": 105,
        "geometry": [
            [6.3703, 2.3912],
            [6.37065, 2.39141],
            [6.3712, 2.3915]
        ],
        "mode": "road"
    }
}
```

`geometry` est la liste des points du tracé, en **`[latitude, longitude]`** (convention Leaflet /
mobile), du départ à la dernière étape. `mode` vaut `"road"` (tracé routier réel) ou
`"approximate"` (ligne droite, chemin dégradé).


Erreur `422` (messages FR dédiés) si la position manque :

```
{
    "message": "Votre position est nécessaire pour calculer la tournée. (and 1 more error)",
    "errors": {
        "latitude": [
            "Votre position est nécessaire pour calculer la tournée."
        ],
        "longitude": [
            "Votre position est nécessaire pour calculer la tournée."
        ]
    }
}
```


### 5.4 `POST /api/collector/location` — position en direct de l'éboueur

| Champ | Type | Obligatoire | Règle |
|---|---|---|---|
| `latitude` | number | oui | -90..90 |
| `longitude` | number | oui | -180..180 |

Stocée **en cache 10 minutes** (`Cache`, clé `collector_location:{userId}`), pas en base.
Aucune route ne permet de la relire (voir §11).

```bash
curl -X POST http://127.0.0.1:8000/api/collector/location \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -H "Authorization: Bearer $EBOUEUR_TOKEN" \
  -d '{"latitude":6.3705,"longitude":2.3910}'
```

HTTP 200 :

```
{
    "message": "Position enregistrée.",
    "data": {
        "latitude": 6.3705,
        "longitude": 2.391,
        "expires_in_minutes": 10
    }
}
```


Erreurs : `422` (validation FR dédiée, mêmes règles que le ménage).

### 5.5 `GET /api/collector/sector-change-requests` — mes demandes

Query : `page`. Tri `id` décroissant. `per_page` = 15.

```bash
curl http://127.0.0.1:8000/api/collector/sector-change-requests \
  -H "Accept: application/json" -H "Authorization: Bearer $EBOUEUR_TOKEN"
```

HTTP 200 (liste vide possible) :

```
{
    "message": "Demandes de changement de secteur.",
    "data": [],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 0
    }
}
```


### 5.6 `POST /api/collector/sector-change-requests` — demander un changement de secteur

| Champ | Type | Obligatoire | Règle |
|---|---|---|---|
| `to_sector_id` | integer | oui | doit exister dans `sectors` |
| `reason` | string | non | ≤ 500 |

Une seule demande `pending` par éboueur. L'id du secteur cible n'est pas exposé par une route
« ménage/éboueur » : l'app doit le connaître autrement (pas d'endpoint de listing des secteurs
pour un éboueur — voir §11).

```bash
curl -X POST http://127.0.0.1:8000/api/collector/sector-change-requests \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -H "Authorization: Bearer $EBOUEUR_TOKEN" \
  -d '{"to_sector_id":2,"reason":"Je suis muté au nord de la ville."}'
```

HTTP 201 :

```
{
    "message": "Demande envoyée.",
    "data": {
        "id": 1,
        "status": "pending",
        "from_sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "to_sector": {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01"
        },
        "reason": "Je suis muté au nord de la ville.",
        "decision_note": null,
        "decided_at": null,
        "decided_by": null,
        "created_at": "2026-12-17T21:57:36+01:00"
    }
}
```


Erreurs :

| HTTP | `message` |
|---|---|
| 409 | `Vous avez déjà une demande en attente.` |
| 422 | `Le secteur cible doit être différent de votre secteur actuel.` (sans `errors`) |
| 422 | `Le secteur cible est introuvable.` (`errors.to_sector_id`) |
| 422 | `Aucun secteur associé à votre compte.` (non testé) |

```
{
    "message": "Vous avez déjà une demande en attente."
}
```


```
{
    "message": "Le secteur cible doit être différent de votre secteur actuel."
}
```


```
{
    "message": "Le secteur cible est introuvable.",
    "errors": {
        "to_sector_id": [
            "Le secteur cible est introuvable."
        ]
    }
}
```


### 5.7 `GET /api/collector/map` — carte des ménages du secteur

Même contrôleur que `GET /api/admin/map` (§6.5). Renvoie **tous** les ménages géolocalisés du
secteur, sans pagination. `color` : `red` si le ménage a un signalement en attente, sinon `green`.

```bash
curl http://127.0.0.1:8000/api/collector/map \
  -H "Accept: application/json" -H "Authorization: Bearer $EBOUEUR_TOKEN"
```

HTTP 200 — un ménage en attente (rouge) et un autre non (vert) :

```
{
    "message": "Carte des ménages.",
    "data": [
        {
            "id": 4,
            "name": "Ménage Test 1",
            "latitude": 6.3703,
            "longitude": 2.3912,
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "color": "red",
            "has_pending_report": true
        },
        {
            "id": 5,
            "name": "Ménage Inscription",
            "latitude": 6.3712,
            "longitude": 2.3915,
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "color": "green",
            "has_pending_report": false
        },
        {
            "id": 6,
            "name": "Menage Role Force",
            "latitude": 6.3712,
            "longitude": 2.3915,
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "color": "green",
            "has_pending_report": false
        }
    ]
}
```


### 5.8 `GET /api/collector/sectors` — secteurs disponibles pour un changement

Renvoie **tous les secteurs sauf celui de l'éboueur connecté**, triés par nom. Sert à alimenter
le choix de destination d'une demande de changement de secteur (§5.6) : le serveur refuse de
toute façon une demande vers le secteur courant (`422`), cette liste évite l'appel inutile.

Un éboueur **sans** secteur (`sector_id = null`) verrait **tous** les secteurs (cas non testé :
aucun éboueur sans secteur dans les données seedées).

Pas de pagination : la liste est volontairement courte.

```bash
curl http://127.0.0.1:8000/api/collector/sectors \
  -H "Accept: application/json" -H "Authorization: Bearer $EBOUEUR_TOKEN"
```

HTTP 200 — l'éboueur du Secteur Centre ne voit que le Secteur Nord :

```
{
    "message": "Secteurs disponibles.",
    "data": [
        {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01"
        }
    ]
}
```


| Champ | Type | Description |
|---|---|---|
| `data[].id` | int | identifiant du secteur (à passer en `to_sector_id`) |
| `data[].name` | string | nom lisible |
| `data[].code` | string | code court |

Erreurs :

| HTTP | Cas | `message` |
|---|---|---|
| 401 | jeton absent/invalide | `Unauthenticated.` |
| 403 | jeton d'un autre rôle (ménage, admin…) | `Accès refusé pour votre rôle.` |
| 403 | `must_change_password = true` | `code: password_change_required` (§2.4) |

Captures : `cs-01-success`, `cs-02-household-403`, `cs-03-no-token` (`docs/_captures/`).

---

## 6. Endpoints Admin (`admin`)

Préfixe `/api/admin`. Deux rôles : `sector_admin` et `super_admin`
(`middleware role:super_admin,sector_admin`). Cloisonnement ensuite assuré dans les contrôleurs :

| Rôle | Périmètre |
|---|---|
| `super_admin` | tout, tous les secteurs (`sector_id = null`) |
| `sector_admin` | **uniquement son `sector_id`**, quoi qu'il demande. Un `sector_id` passé en query est ignoré (capture `adm-56-reports-scoped-sector` : `?sector_id=2` renvoie quand même le secteur 1) |

Un compte hors périmètre est soit **404** (collections : `findOrFail` filtré), soit **403
`Compte hors de votre périmètre.`** (comptes d'un autre secteur).

| Méthode | URL | Rôles |
|---|---|---|
| GET | `/api/admin/stats` | les deux |
| GET | `/api/admin/reports` | les deux |
| GET | `/api/admin/households` | les deux |
| GET | `/api/admin/households/{household}` | les deux |
| GET | `/api/admin/map` | les deux (voir §5.7) |
| GET | `/api/admin/users` | les deux |
| POST | `/api/admin/users` | les deux (champs différents) |
| GET | `/api/admin/users/{user}` | les deux |
| PUT | `/api/admin/users/{user}` | les deux (`sector_id` : super_admin seulement) |
| PATCH | `/api/admin/users/{user}/activate` | les deux |
| PATCH | `/api/admin/users/{user}/deactivate` | les deux |
| DELETE | `/api/admin/users/{user}` | les deux |
| POST | `/api/admin/users/{user}/reset-password` | les deux |
| GET | `/api/admin/sectors` | les deux |
| GET | `/api/admin/sectors/{sector}` | les deux |
| POST | `/api/admin/sectors` | **super_admin** |
| PUT | `/api/admin/sectors/{sector}` | **super_admin** |
| DELETE | `/api/admin/sectors/{sector}` | **super_admin** |
| GET | `/api/admin/sector-change-requests` | **super_admin** |
| PATCH | `/api/admin/sector-change-requests/{id}/approve` | **super_admin** |
| PATCH | `/api/admin/sector-change-requests/{id}/reject` | **super_admin** |
| GET | `/api/admin/audit-logs` | **super_admin** |

Accès `sector_admin` à une route réservée au `super_admin` :

```
{
    "message": "Accès refusé pour votre rôle."
}
```


### 6.1 `GET /api/admin/stats` — tableau de bord

Aucun paramètre.

```bash
curl http://127.0.0.1:8000/api/admin/stats \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 — `super_admin` (`by_sector` en plus) :

```
{
    "message": "Statistiques.",
    "data": {
        "households": 3,
        "collectors": 1,
        "pending_reports": 1,
        "collected_today": 1,
        "by_sector": [
            {
                "sector_id": 1,
                "sector_name": "Secteur Centre",
                "sector_code": "CTR-01",
                "households": 2,
                "collectors": 1,
                "pending_reports": 1,
                "collected_today": 1
            },
            {
                "sector_id": 2,
                "sector_name": "Secteur Nord",
                "sector_code": "NRD-01",
                "households": 1,
                "collectors": 0,
                "pending_reports": 0,
                "collected_today": 0
            }
        ]
    }
}
```


HTTP 200 — `sector_admin` (compteurs de son secteur, **pas** de `by_sector`) :

```
{
    "message": "Statistiques.",
    "data": {
        "households": 2,
        "collectors": 1,
        "pending_reports": 1,
        "collected_today": 1
    }
}
```


### 6.2 `GET /api/admin/reports` — signalements

| Query | Obligatoire | Règle |
|---|---|---|
| `status` | non | `pending` \| `collected` \| `cancelled` (enum strict) |
| `sector_id` | non | doit exister ; **ignoré** pour un `sector_admin` |
| `from` | non | date (`Y-m-d` accepté), filtre `reported_at >= from` |
| `to` | non | date, `>= from`, filtre `reported_at <= to` |
| `page` | non | entier |

Tri `reported_at` puis `id` décroissants, `per_page` = 15, tous statuts confondus.

```bash
curl "http://127.0.0.1:8000/api/admin/reports?status=collected&sector_id=1&from=2026-12-01&to=2026-12-31" \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 :

```
{
    "message": "Signalements.",
    "data": [
        {
            "id": 1,
            "status": "collected",
            "latitude": 6.3703,
            "longitude": 2.3912,
            "reported_at": "2026-12-17T21:57:09+01:00",
            "collected_at": "2026-12-17T21:57:31+01:00",
            "household": {
                "id": 4,
                "name": "Ménage Test 1",
                "email": "menage1@example.test",
                "phone": null
            },
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "collector": {
                "id": 3,
                "name": "Éboueur Centre 1"
            }
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 1
    }
}
```


Sans filtre :

```
{
    "message": "Signalements.",
    "data": [
        {
            "id": 3,
            "status": "cancelled",
            "latitude": 6.3703,
            "longitude": 2.3912,
            "reported_at": "2026-12-17T21:57:42+01:00",
            "collected_at": null,
            "household": {
                "id": 4,
                "name": "Ménage Test 1",
                "email": "menage1@example.test",
                "phone": null
            },
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "collector": null
        },
        {
            "id": 2,
            "status": "pending",
            "latitude": 6.3712,
            "longitude": 2.3915,
            "reported_at": "2026-12-17T21:57:23+01:00",
            "collected_at": null,
            "household": {
                "id": 5,
                "name": "Ménage Inscription",
                "email": "menage2@example.test",
                "phone": "+237600000002"
            },
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "collector": null
        },
        {
            "id": 1,
            "status": "collected",
            "latitude": 6.3703,
            "longitude": 2.3912,
            "reported_at": "2026-12-17T21:57:09+01:00",
            "collected_at": "2026-12-17T21:57:31+01:00",
            "household": {
                "id": 4,
                "name": "Ménage Test 1",
                "email": "menage1@example.test",
                "phone": null
            },
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "collector": {
                "id": 3,
                "name": "Éboueur Centre 1"
            }
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 3
    }
}
```


Erreurs : `422` statut inconnu (message anglais), `422` `sector_id` inexistant, `422` `from` > `to`.

```
{
    "message": "The selected status is invalid.",
    "errors": {
        "status": [
            "The selected status is invalid."
        ]
    }
}
```


#### `GET /api/admin/reports/series` — série quotidienne *(endpoint ajouté)*

Série continue du nombre de signalements par jour, sur une fenêtre glissante. Middleware et rôles
identiques à `GET /api/admin/reports` (`role:super_admin,sector_admin`), et **route déclarée avant
toute route paramétrée** `reports/{...}`.

| Query | Obligatoire | Règle |
|---|---|---|
| `days` | non | entier, **7** (défaut) ou **30** ; toute autre valeur → `422` |
| `sector_id` | non | doit exister ; **ignoré** pour un `sector_admin` |

- **Date de rattachement** : `reported_at` (date de création du signalement), groupée par
  `DATE(reported_at)` dans le fuseau `DB_TIMEZONE` (`+01:00`, Africa/Porto-Novo) — même base de date
  que `collected_today` dans `/api/admin/stats`.
- **Série continue** : une ligne par jour, du plus ancien au plus récent, **dernier jour =
  aujourd'hui** ; les jours sans signalement valent `0`.
- Les trois statuts sont fournis ; `total` = `pending + collected + cancelled`.
- Une seule requête SQL groupée (`jour` + `statut`), quel que soit `days`.

```bash
curl "http://127.0.0.1:8000/api/admin/reports/series?days=7" \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 :

```
{
    "message": "Série quotidienne des signalements.",
    "data": [
        { "date": "2026-12-13", "pending": 1, "collected": 8, "cancelled": 3, "total": 12 },
        { "date": "2026-12-14", "pending": 4, "collected": 10, "cancelled": 1, "total": 15 },
        { "date": "2026-12-15", "pending": 4, "collected": 6, "cancelled": 0, "total": 10 },
        { "date": "2026-12-16", "pending": 3, "collected": 6, "cancelled": 5, "total": 14 },
        { "date": "2026-12-17", "pending": 7, "collected": 8, "cancelled": 1, "total": 16 },
        { "date": "2026-12-18", "pending": 4, "collected": 6, "cancelled": 4, "total": 14 },
        { "date": "2026-12-19", "pending": 8, "collected": 8, "cancelled": 0, "total": 16 }
    ]
}
```

Erreurs : `422` si `days` n'est pas 7 ou 30 (`"The selected days is invalid."`), `422` si
`sector_id` n'existe pas.


### 6.3 Ménages (lecture seule)

#### `GET /api/admin/households`

| Query | Obligatoire | Règle |
|---|---|---|
| `sector_id` | non | doit exister (ignoré pour `sector_admin`) |
| `search` | non | ≤ 100, `LIKE %…%` sur `name`, `email`, `phone` |
| `page` | non | entier |

Tri par `name` croissant, `per_page` = 15. Seuls les comptes de rôle `household`.

```bash
curl "http://127.0.0.1:8000/api/admin/households?search=Menage" \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 (`sector_admin`, donc un seul ménage de son secteur) :

```
{
    "message": "Ménages.",
    "data": [
        {
            "id": 5,
            "name": "Ménage Inscription",
            "email": "menage2@example.test",
            "phone": "+237600000002",
            "address_note": "Près du marché",
            "latitude": 6.3712,
            "longitude": 2.3915,
            "is_active": true,
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "pending_reports_count": 1,
            "created_at": "2026-12-17T21:57:01+01:00"
        },
        {
            "id": 6,
            "name": "Menage Role Force",
            "email": "role.force@example.test",
            "phone": null,
            "address_note": null,
            "latitude": 6.3712,
            "longitude": 2.3915,
            "is_active": true,
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "pending_reports_count": 0,
            "created_at": "2026-12-17T21:57:06+01:00"
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 2
    }
}
```


HTTP 200 — recherche (`super_admin`) :

```
{
    "message": "Ménages.",
    "data": [
        {
            "id": 5,
            "name": "Ménage Inscription",
            "email": "menage2@example.test",
            "phone": "+237600000002",
            "address_note": "Près du marché",
            "latitude": 6.3712,
            "longitude": 2.3915,
            "is_active": true,
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "pending_reports_count": 1,
            "created_at": "2026-12-17T21:57:01+01:00"
        },
        {
            "id": 6,
            "name": "Menage Role Force",
            "email": "role.force@example.test",
            "phone": null,
            "address_note": null,
            "latitude": 6.3712,
            "longitude": 2.3915,
            "is_active": true,
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "pending_reports_count": 0,
            "created_at": "2026-12-17T21:57:06+01:00"
        },
        {
            "id": 4,
            "name": "Ménage Test 1",
            "email": "menage1@example.test",
            "phone": null,
            "address_note": null,
            "latitude": 6.385,
            "longitude": 2.395,
            "is_active": true,
            "sector": {
                "id": 2,
                "name": "Secteur Nord",
                "code": "NRD-01"
            },
            "pending_reports_count": 0,
            "created_at": "2026-12-17T21:56:23+01:00"
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 3
    }
}
```


#### `GET /api/admin/households/{household}`

Ajoute `reports_count` et `last_login_at` (version « détaillée »).

```bash
curl http://127.0.0.1:8000/api/admin/households/4 \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 :

```
{
    "message": "Ménage.",
    "data": {
        "id": 4,
        "name": "Ménage Test 1",
        "email": "menage1@example.test",
        "phone": null,
        "address_note": null,
        "latitude": 6.385,
        "longitude": 2.395,
        "is_active": true,
        "sector": {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01"
        },
        "pending_reports_count": 0,
        "created_at": "2026-12-17T21:56:23+01:00",
        "reports_count": 2,
        "last_login_at": "2026-12-17T21:56:34+01:00"
    }
}
```


Erreurs : `404` si inexistant **ou** hors secteur (§1.5 pour le message exact).

### 6.4 Comptes (`users`)

Règles communes :
- `sector_admin` ne voit et ne gère **que les `collector` de son secteur** ; tout autre compte →
  `403 {"message":"Compte hors de votre périmètre."}`.
- `super_admin` gère tout le monde.
- On ne peut ni se désactiver, ni se supprimer soi-même → `403`.

#### `GET /api/admin/users`

| Query | Obligatoire | Règle |
|---|---|---|
| `role` | non | `super_admin` \| `sector_admin` \| `collector` \| `household` |
| `sector_id` | non | doit exister (ignoré pour `sector_admin`) |
| `is_active` | non | booléen (`1`, `0`, `true`, `false`) |
| `search` | non | ≤ 100 sur `name`, `email`, `phone` |
| `page` | non | entier |

Tri par `name` croissant, `per_page` = 15.

```bash
curl "http://127.0.0.1:8000/api/admin/users?role=collector&is_active=1" \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 :

```
{
    "message": "Comptes.",
    "data": [
        {
            "id": 3,
            "name": "Éboueur Centre 1",
            "email": "eboueur1@example.test",
            "phone": null,
            "role": "collector",
            "sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "is_active": true,
            "must_change_password": false,
            "created_by": null,
            "last_login_at": "2026-12-17T21:56:54+01:00",
            "created_at": "2026-12-17T21:56:22+01:00"
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 1
    }
}
```


Erreur de filtre : `422 The selected role is invalid.`

```
{
    "message": "The selected role is invalid.",
    "errors": {
        "role": [
            "The selected role is invalid."
        ]
    }
}
```


#### `POST /api/admin/users` — créer un compte

| Champ | Type | Obligatoire | Règle |
|---|---|---|---|
| `name` | string | oui | ≤ 255 |
| `email` | string | oui | e-mail valide, unique |
| `phone` | string | non | ≤ 30 |
| `role` | string | oui | **`sector_admin` ou `collector` uniquement** (`household` et `super_admin` refusés) |
| `sector_id` | integer | conditionnel | doit exister. **Obligatoire pour le `super_admin`**, forcé au secteur du `sector_admin` sinon |

Le mot de passe est généré par le serveur (12 caractères, au moins une lettre et un chiffre),
`must_change_password = true`, et **le mot de passe en clair n'est renvoyé qu'une seule fois** :
il n'y a aucun e-mail d'envoi, l'admin doit le transmettre à la main.

```bash
curl -X POST http://127.0.0.1:8000/api/admin/users \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -H "Authorization: Bearer $SUPER_ADMIN_TOKEN" \
  -d '{"name":"Éboueur Nord 1","email":"eboueur.nord@example.test",
       "phone":"+237600000009","role":"collector","sector_id":2}'
```

HTTP 201 :

```
{
    "message": "Compte créé.",
    "data": {
        "user": {
            "id": 7,
            "name": "Éboueur Nord 1",
            "email": "eboueur.nord@example.test",
            "phone": "+237600000009",
            "role": "collector",
            "sector": {
                "id": 2,
                "name": "Secteur Nord",
                "code": "NRD-01"
            },
            "is_active": true,
            "must_change_password": true,
            "created_by": "Super Admin",
            "last_login_at": null,
            "created_at": "2026-12-17T21:58:02+01:00"
        },
        "temporary_password": "uAGgyhLyXW3T"
    }
}
```


Erreurs :

| HTTP | `message` | Cause |
|---|---|---|
| 403 | `Vous ne pouvez créer que des éboueurs.` | `sector_admin` qui demande `sector_admin` |
| 422 | `Le secteur est obligatoire pour ce rôle.` | `super_admin` sans `sector_id` |
| 422 | `Cette adresse e-mail est déjà utilisée.` | e-mail existant |
| 422 | `Rôle non autorisé à la création.` | rôle hors `sector_admin`/`collector` (non capturé) |

```
{
    "message": "Vous ne pouvez créer que des éboueurs."
}
```


```
{
    "message": "Le secteur est obligatoire pour ce rôle.",
    "errors": {
        "sector_id": [
            "Le secteur est obligatoire pour ce rôle."
        ]
    }
}
```


```
{
    "message": "Cette adresse e-mail est déjà utilisée.",
    "errors": {
        "email": [
            "Cette adresse e-mail est déjà utilisée."
        ]
    }
}
```


#### `GET /api/admin/users/{user}`

```bash
curl http://127.0.0.1:8000/api/admin/users/6 \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 :

```
{
    "message": "Compte.",
    "data": {
        "id": 7,
        "name": "Éboueur Nord 1",
        "email": "eboueur.nord@example.test",
        "phone": "+237600000009",
        "role": "collector",
        "sector": {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01"
        },
        "is_active": true,
        "must_change_password": true,
        "created_by": "Super Admin",
        "last_login_at": null,
        "created_at": "2026-12-17T21:58:02+01:00"
    }
}
```


Erreurs : `403 Compte hors de votre périmètre.` (compte d'un autre secteur / autre rôle, pour un
`sector_admin`), `404` si l'id n'existe pas du tout.

```
{
    "message": "Compte hors de votre périmètre."
}
```


#### `PUT /api/admin/users/{user}` — modifier nom / téléphone / secteur

| Champ | Type | Obligatoire | Règle |
|---|---|---|---|
| `name` | string | non (`sometimes`) | ≤ 255 |
| `phone` | string | non (`sometimes`) | ≤ 30 |
| `sector_id` | integer | non | **super_admin uniquement** ; ignoré (non validé) pour un `sector_admin` |

`email`, `role`, `password` ne sont **pas** modifiables par cette route.

```bash
curl -X PUT http://127.0.0.1:8000/api/admin/users/6 \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -H "Authorization: Bearer $SUPER_ADMIN_TOKEN" \
  -d '{"name":"Éboueur Nord 1 bis","phone":"+237600000010","sector_id":2}'
```

HTTP 200 :

```
{
    "message": "Compte mis à jour.",
    "data": {
        "id": 7,
        "name": "Éboueur Nord 1 bis",
        "email": "eboueur.nord@example.test",
        "phone": "+237600000010",
        "role": "collector",
        "sector": {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01"
        },
        "is_active": true,
        "must_change_password": true,
        "created_by": "Super Admin",
        "last_login_at": null,
        "created_at": "2026-12-17T21:58:02+01:00"
    }
}
```


Erreur : `403 Compte hors de votre périmètre.`

```
{
    "message": "Compte hors de votre périmètre."
}
```


#### `PATCH /api/admin/users/{user}/activate` et `/deactivate`

Sans corps.

- `deactivate` met `is_active = false` **et révoque immédiatement tous les jetons Sanctum** :
  l'utilisateur est déconnecté au prochain appel (401).
- `activate` remet `is_active = true` (ne recrée pas de jeton : il faut se reconnecter).
- On ne peut pas désactiver son propre compte → `403 Vous ne pouvez pas désactiver votre propre compte.`

```bash
curl -X PATCH http://127.0.0.1:8000/api/admin/users/6/deactivate \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 — `deactivate` (`data` = compte, `is_active: false`) :

```
{
    "message": "Compte désactivé.",
    "data": {
        "id": 7,
        "name": "Éboueur Nord 1 bis",
        "email": "eboueur.nord@example.test",
        "phone": "+237600000010",
        "role": "collector",
        "sector": {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01"
        },
        "is_active": false,
        "must_change_password": true,
        "created_by": "Super Admin",
        "last_login_at": "2026-12-17T21:58:12+01:00",
        "created_at": "2026-12-17T21:58:02+01:00"
    }
}
```


Après désactivation, l'ancien jeton ne fonctionne plus :

```
{
    "message": "Unauthenticated."
}
```


et la connexion est refusée :

```
{
    "message": "Compte désactivé.",
    "code": "account_disabled"
}
```


HTTP 200 — `activate` :

```
{
    "message": "Compte activé.",
    "data": {
        "id": 7,
        "name": "Éboueur Nord 1 bis",
        "email": "eboueur.nord@example.test",
        "phone": "+237600000010",
        "role": "collector",
        "sector": {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01"
        },
        "is_active": true,
        "must_change_password": true,
        "created_by": "Super Admin",
        "last_login_at": "2026-12-17T21:58:12+01:00",
        "created_at": "2026-12-17T21:58:02+01:00"
    }
}
```


#### `POST /api/admin/users/{user}/reset-password`

Sans corps. Génère un nouveau mot de passe provisoire, remet `must_change_password = true`,
remet à zéro `failed_login_attempts` / `locked_until`, **révoque tous les jetons** et renvoie le
mot de passe en clair (une seule fois).

```bash
curl -X POST http://127.0.0.1:8000/api/admin/users/6/reset-password \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 :

```
{
    "message": "Mot de passe réinitialisé.",
    "data": {
        "user": {
            "id": 7,
            "name": "Éboueur Nord 1 bis",
            "email": "eboueur.nord@example.test",
            "phone": "+237600000010",
            "role": "collector",
            "sector": {
                "id": 2,
                "name": "Secteur Nord",
                "code": "NRD-01"
            },
            "is_active": true,
            "must_change_password": true,
            "created_by": "Super Admin",
            "last_login_at": "2026-12-17T21:58:12+01:00",
            "created_at": "2026-12-17T21:58:02+01:00"
        },
        "temporary_password": "bGkH7B4u3sBl"
    }
}
```


Conséquences vérifiées : l'ancien jeton est mort (401) et la connexion avec le mot de passe
provisoire renvoie `must_change_password: true` :

```
{
    "message": "Unauthenticated."
}
```


```
{
    "token": "11|xfObfznKwSU6QxmunGqt4qEWIwiwSxEWVY1KpkrA9f7f800c",
    "token_type": "Bearer",
    "user": {
        "id": 7,
        "name": "Éboueur Nord 1 bis",
        "email": "eboueur.nord@example.test",
        "phone": "+237600000010",
        "role": "collector",
        "sector": {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01"
        },
        "latitude": null,
        "longitude": null,
        "address_note": null,
        "is_active": true,
        "must_change_password": true,
        "last_login_at": "2026-12-17T21:58:21+01:00"
    },
    "must_change_password": true
}
```


#### `DELETE /api/admin/users/{user}` — suppression logique

Révoque les jetons puis fait un `soft delete` (`deleted_at`). Le compte disparaît des listes et
`GET /api/admin/users/{id}` renvoie 404.

```bash
curl -X DELETE http://127.0.0.1:8000/api/admin/users/6 \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 :

```
{
    "message": "Compte supprimé.",
    "data": null
}
```


```
{
    "message": "No query results for model [App\\Models\\User] 7"
}
```


Erreur — suppression de soi-même (`403`) :

```
{
    "message": "Vous ne pouvez pas supprimer votre propre compte."
}
```


### 6.5 `GET /api/admin/map`

Identique à `GET /api/collector/map` (§5.7), mais le `super_admin` voit **tous** les secteurs et
peut filtrer avec le query param `sector_id` (doit exister). Le `sector_admin` est borné à son
secteur. Réponse : tableau `MapMarker` (non paginé).

### 6.6 Secteurs

#### `GET /api/admin/sectors`

Query : `page`. Tri par `name`, `per_page` = 15, avec `users_count` et `reports_count`
(**tous rôles confondus**, ménages compris). `sector_admin` ne voit que le sien.

```bash
curl http://127.0.0.1:8000/api/admin/sectors \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 — `super_admin` :

```
{
    "message": "Secteurs.",
    "data": [
        {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01",
            "description": null,
            "boundary": {
                "type": "Polygon",
                "coordinates": [
                    [
                        [
                            2.38,
                            6.36
                        ],
                        [
                            2.4,
                            6.36
                        ],
                        [
                            2.4,
                            6.38
                        ],
                        [
                            2.38,
                            6.38
                        ],
                        [
                            2.38,
                            6.36
                        ]
                    ]
                ]
            },
            "users_count": 4,
            "reports_count": 3,
            "created_at": "2026-12-17T21:56:20+01:00"
        },
        {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01",
            "description": null,
            "boundary": {
                "type": "Polygon",
                "coordinates": [
                    [
                        [
                            2.38,
                            6.38
                        ],
                        [
                            2.4,
                            6.38
                        ],
                        [
                            2.4,
                            6.4
                        ],
                        [
                            2.38,
                            6.4
                        ],
                        [
                            2.38,
                            6.38
                        ]
                    ]
                ]
            },
            "users_count": 1,
            "reports_count": 0,
            "created_at": "2026-12-17T21:56:20+01:00"
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 2
    }
}
```


HTTP 200 — `sector_admin` (un seul secteur) :

```
{
    "message": "Secteurs.",
    "data": [
        {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01",
            "description": null,
            "boundary": {
                "type": "Polygon",
                "coordinates": [
                    [
                        [
                            2.38,
                            6.36
                        ],
                        [
                            2.4,
                            6.36
                        ],
                        [
                            2.4,
                            6.38
                        ],
                        [
                            2.38,
                            6.38
                        ],
                        [
                            2.38,
                            6.36
                        ]
                    ]
                ]
            },
            "users_count": 4,
            "reports_count": 3,
            "created_at": "2026-12-17T21:56:20+01:00"
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 1
    }
}
```


#### `GET /api/admin/sectors/{sector}`

```bash
curl http://127.0.0.1:8000/api/admin/sectors/1 \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 :

```
{
    "message": "Secteur.",
    "data": {
        "id": 1,
        "name": "Secteur Centre",
        "code": "CTR-01",
        "description": null,
        "boundary": {
            "type": "Polygon",
            "coordinates": [
                [
                    [
                        2.38,
                        6.36
                    ],
                    [
                        2.4,
                        6.36
                    ],
                    [
                        2.4,
                        6.38
                    ],
                    [
                        2.38,
                        6.38
                    ],
                    [
                        2.38,
                        6.36
                    ]
                ]
            ]
        },
        "users_count": 4,
        "reports_count": 3,
        "created_at": "2026-12-17T21:56:20+01:00"
    }
}
```


#### `POST /api/admin/sectors` — super_admin

| Champ | Type | Obligatoire | Règle |
|---|---|---|---|
| `name` | string | oui | ≤ 100, unique |
| `code` | string | oui | ≤ 20, unique |
| `description` | string | non | ≤ 255 |
| `boundary` | objet GeoJSON | non | `Polygon` (ou `Feature` contenant un `Polygon`) avec **au moins 3 points**, coordonnées `[longitude, latitude]` dans -180..180 / -90..90 (ordre GeoJSON, longitude en premier) |

> Les 7 secteurs de démonstration illustrent ce format : anneau fermé de 16 à 24 sommets,
> rapport aire / aire du rectangle englobant inférieur à 0,85 (aucun secteur rectangulaire).
> Ordre à conserver côté mobile : GeoJSON = `[longitude, latitude]`, Leaflet = `[latitude, longitude]`.

Le périmètre est **normalisé** en `{"type":"Polygon","coordinates":[ring]}` (une seule bague).
Sans `boundary`, le secteur existe mais aucun ménage ne peut y être rattaché automatiquement.

```bash
curl -X POST http://127.0.0.1:8000/api/admin/sectors \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -H "Authorization: Bearer $SUPER_ADMIN_TOKEN" \
  -d '{"name":"Secteur Est","code":"EST-01","description":"Zone industrielle",
       "boundary":{"type":"Polygon","coordinates":[[[2.400,6.360],[2.420,6.360],
                    [2.420,6.380],[2.400,6.380],[2.400,6.360]]]}}'
```

HTTP 201 :

```
{
    "message": "Secteur créé.",
    "data": {
        "id": 3,
        "name": "Secteur Est",
        "code": "EST-01",
        "description": "Zone industrielle",
        "boundary": {
            "type": "Polygon",
            "coordinates": [
                [
                    [
                        2.4,
                        6.36
                    ],
                    [
                        2.42,
                        6.36
                    ],
                    [
                        2.42,
                        6.38
                    ],
                    [
                        2.4,
                        6.38
                    ],
                    [
                        2.4,
                        6.36
                    ]
                ]
            ]
        },
        "users_count": 0,
        "reports_count": 0,
        "created_at": "2026-12-17T21:58:29+01:00"
    }
}
```


Erreurs :
- `422` nom/code en doublon (messages FR)
- `422` périmètre invalide (Type autre que Polygon, moins de 3 points, coordonnées hors bornes)

```
{
    "message": "Ce nom de secteur existe déjà. (and 1 more error)",
    "errors": {
        "name": [
            "Ce nom de secteur existe déjà."
        ],
        "code": [
            "Ce code de secteur existe déjà."
        ]
    }
}
```


```
{
    "message": "Le périmètre doit être un GeoJSON Polygon valide (coordonnées [longitude, latitude]).",
    "errors": {
        "boundary": [
            "Le périmètre doit être un GeoJSON Polygon valide (coordonnées [longitude, latitude])."
        ]
    }
}
```


#### `PUT /api/admin/sectors/{sector}` — super_admin

Tous les champs sont `sometimes` (`name`, `code`, `description`, `boundary`). Envoyer
`"boundary": null` supprime le périmètre.

```bash
curl -X PUT http://127.0.0.1:8000/api/admin/sectors/3 \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -H "Authorization: Bearer $SUPER_ADMIN_TOKEN" \
  -d '{"description":"Zone industrielle est"}'
```

HTTP 200 :

```
{
    "message": "Secteur mis à jour.",
    "data": {
        "id": 3,
        "name": "Secteur Est",
        "code": "EST-01",
        "description": "Zone industrielle est",
        "boundary": {
            "type": "Polygon",
            "coordinates": [
                [
                    [
                        2.4,
                        6.36
                    ],
                    [
                        2.42,
                        6.36
                    ],
                    [
                        2.42,
                        6.38
                    ],
                    [
                        2.4,
                        6.38
                    ],
                    [
                        2.4,
                        6.36
                    ]
                ]
            ]
        },
        "users_count": 0,
        "reports_count": 0,
        "created_at": "2026-12-17T21:58:29+01:00"
    }
}
```


Erreur `422` — coordonnées hors limites :

```
{
    "message": "Coordonnées hors limites : longitude -180..180, latitude -90..90.",
    "errors": {
        "boundary": [
            "Coordonnées hors limites : longitude -180..180, latitude -90..90."
        ]
    }
}
```


#### `DELETE /api/admin/sectors/{sector}` — super_admin

Suppression **logique**, refusée s'il reste au moins un compte **actif** rattaché.

```bash
curl -X DELETE http://127.0.0.1:8000/api/admin/sectors/3 \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 422 — secteur encore peuplé (pas de clé `errors`) :

```
{
    "message": "Impossible de supprimer ce secteur : 4 compte(s) actif(s) y sont rattachés."
}
```


HTTP 200 — secteur vide :

```
{
    "message": "Secteur supprimé.",
    "data": null
}
```


### 6.7 Demandes de changement de secteur — super_admin

#### `GET /api/admin/sector-change-requests`

Query : `status` (`pending` \| `approved` \| `rejected`), `page`. Tri `id` décroissant,
`per_page` = 15. Toutes les demandes, tous secteurs.

```bash
curl "http://127.0.0.1:8000/api/admin/sector-change-requests?status=pending" \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 :

```
{
    "message": "Demandes de changement de secteur.",
    "data": [
        {
            "id": 1,
            "status": "pending",
            "user": {
                "id": 3,
                "name": "Éboueur Centre 1",
                "email": "eboueur1@example.test"
            },
            "from_sector": {
                "id": 1,
                "name": "Secteur Centre",
                "code": "CTR-01"
            },
            "to_sector": {
                "id": 2,
                "name": "Secteur Nord",
                "code": "NRD-01"
            },
            "reason": "Je suis muté au nord de la ville.",
            "decision_note": null,
            "decided_by": null,
            "decided_at": null,
            "created_at": "2026-12-17T21:57:36+01:00"
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 1
    }
}
```


#### `PATCH /api/admin/sector-change-requests/{id}/approve`

Sans corps. Change réellement le `sector_id` de l'éboueur et passe la demande à `approved`.

```bash
curl -X PATCH http://127.0.0.1:8000/api/admin/sector-change-requests/1/approve \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 :

```
{
    "message": "Demande approuvée.",
    "data": {
        "id": 1,
        "status": "approved",
        "user": {
            "id": 3,
            "name": "Éboueur Centre 1",
            "email": "eboueur1@example.test"
        },
        "from_sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "to_sector": {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01"
        },
        "reason": "Je suis muté au nord de la ville.",
        "decision_note": null,
        "decided_by": {
            "id": 1,
            "name": "Super Admin"
        },
        "decided_at": "2026-12-17T21:58:42+01:00",
        "created_at": "2026-12-17T21:57:36+01:00"
    }
}
```


Erreurs : `409 Cette demande a déjà été traitée.` (déjà approuvée/refusée),
`404 {"message":"Demande introuvable.","data":null}`.

```
{
    "message": "Cette demande a déjà été traitée."
}
```


Effet vérifié côté éboueur : sa carte ne montre plus que les ménages du nouveau secteur :

```
{
    "message": "Carte des ménages.",
    "data": [
        {
            "id": 4,
            "name": "Ménage Test 1",
            "latitude": 6.385,
            "longitude": 2.395,
            "sector": {
                "id": 2,
                "name": "Secteur Nord",
                "code": "NRD-01"
            },
            "color": "green",
            "has_pending_report": false
        }
    ]
}
```


#### `PATCH /api/admin/sector-change-requests/{id}/reject`

| Champ | Type | Obligatoire | Règle |
|---|---|---|---|
| `decision_note` | string | non | ≤ 500 |
| `reason` | string | non | ≤ 500, **alias** de `decision_note` (utilisé si `decision_note` absent) |

```bash
curl -X PATCH http://127.0.0.1:8000/api/admin/sector-change-requests/2/reject \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -H "Authorization: Bearer $SUPER_ADMIN_TOKEN" \
  -d '{"decision_note":"Effectif suffisant au centre."}'
```

HTTP 200 :

```
{
    "message": "Demande refusée.",
    "data": {
        "id": 2,
        "status": "rejected",
        "user": {
            "id": 3,
            "name": "Éboueur Centre 1",
            "email": "eboueur1@example.test"
        },
        "from_sector": {
            "id": 2,
            "name": "Secteur Nord",
            "code": "NRD-01"
        },
        "to_sector": {
            "id": 1,
            "name": "Secteur Centre",
            "code": "CTR-01"
        },
        "reason": "Retour au centre.",
        "decision_note": "Effectif suffisant au centre.",
        "decided_by": {
            "id": 1,
            "name": "Super Admin"
        },
        "decided_at": "2026-12-17T21:58:47+01:00",
        "created_at": "2026-12-17T21:58:45+01:00"
    }
}
```


Erreur `409` si déjà traitée :

```
{
    "message": "Cette demande a déjà été traitée."
}
```


### 6.8 `GET /api/admin/audit-logs` — journal d'audit

> Ajout additif : chaque entrée expose désormais `user_agent` (voir §9.20) en plus de `ip_address`.

| Query | Obligatoire | Règle |
|---|---|---|
| `user_id` | non | doit exister dans `users` |
| `action` | non | ≤ 60, `LIKE %…%` sur `event` (ex. `report.collected`) |
| `from` | non | date, `created_at >= from` |
| `to` | non | date, `>= from`, `created_at <= to` |
| `page` | non | entier |

Tri `id` décroissant, `per_page` = 15. Table en **ajout seul** côté MySQL (triggers).

```bash
curl "http://127.0.0.1:8000/api/admin/audit-logs?action=report.collected&user_id=3" \
  -H "Accept: application/json" -H "Authorization: Bearer $SUPER_ADMIN_TOKEN"
```

HTTP 200 :

```
{
    "message": "Journal d'audit.",
    "data": [
        {
            "id": 15,
            "event": "report.collected",
            "actor": {
                "id": 3,
                "name": "Éboueur Centre 1",
                "email": "eboueur1@example.test"
            },
            "actor_role": "collector",
            "auditable_type": "App\\Models\\Report",
            "auditable_id": 1,
            "old_values": {
                "status": "pending"
            },
            "new_values": {
                "status": "collected",
                "sector_id": 1,
                "household_id": 4
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:57:31+01:00"
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 1,
        "total": 1
    }
}
```


Sans filtre (`super_admin` voit tout) :

```
{
    "message": "Journal d'audit.",
    "data": [
        {
            "id": 34,
            "event": "sector_change_request.rejected",
            "actor": {
                "id": 1,
                "name": "Super Admin",
                "email": "superadmin@example.test"
            },
            "actor_role": "super_admin",
            "auditable_type": "App\\Models\\SectorChangeRequest",
            "auditable_id": 2,
            "old_values": {
                "status": "pending"
            },
            "new_values": {
                "status": "rejected",
                "decision_note": "Effectif suffisant au centre."
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:47+01:00"
        },
        {
            "id": 33,
            "event": "sector_change_request.created",
            "actor": {
                "id": 3,
                "name": "Éboueur Centre 1",
                "email": "eboueur1@example.test"
            },
            "actor_role": "collector",
            "auditable_type": "App\\Models\\SectorChangeRequest",
            "auditable_id": 2,
            "old_values": null,
            "new_values": {
                "to_sector_id": 1,
                "from_sector_id": 2
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:45+01:00"
        },
        {
            "id": 32,
            "event": "sector_change_request.approved",
            "actor": {
                "id": 1,
                "name": "Super Admin",
                "email": "superadmin@example.test"
            },
            "actor_role": "super_admin",
            "auditable_type": "App\\Models\\SectorChangeRequest",
            "auditable_id": 1,
            "old_values": {
                "status": "pending",
                "sector_id": 1
            },
            "new_values": {
                "status": "approved",
                "sector_id": 2
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:42+01:00"
        },
        {
            "id": 31,
            "event": "sector.deleted",
            "actor": {
                "id": 1,
                "name": "Super Admin",
                "email": "superadmin@example.test"
            },
            "actor_role": "super_admin",
            "auditable_type": "App\\Models\\Sector",
            "auditable_id": 3,
            "old_values": {
                "code": "EST-01",
                "name": "Secteur Est"
            },
            "new_values": null,
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:37+01:00"
        },
        {
            "id": 30,
            "event": "sector.updated",
            "actor": {
                "id": 1,
                "name": "Super Admin",
                "email": "superadmin@example.test"
            },
            "actor_role": "super_admin",
            "auditable_type": "App\\Models\\Sector",
            "auditable_id": 3,
            "old_values": {
                "code": "EST-01",
                "name": "Secteur Est",
                "description": "Zone industrielle"
            },
            "new_values": {
                "code": "EST-01",
                "name": "Secteur Est"
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:33+01:00"
        },
        {
            "id": 29,
            "event": "sector.created",
            "actor": {
                "id": 1,
                "name": "Super Admin",
                "email": "superadmin@example.test"
            },
            "actor_role": "super_admin",
            "auditable_type": "App\\Models\\Sector",
            "auditable_id": 3,
            "old_values": null,
            "new_values": {
                "code": "EST-01",
                "name": "Secteur Est"
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:29+01:00"
        },
        {
            "id": 28,
            "event": "user.deleted",
            "actor": {
                "id": 1,
                "name": "Super Admin",
                "email": "superadmin@example.test"
            },
            "actor_role": "super_admin",
            "auditable_type": "App\\Models\\User",
            "auditable_id": 7,
            "old_values": {
                "email": "eboueur.nord@example.test"
            },
            "new_values": null,
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:22+01:00"
        },
        {
            "id": 27,
            "event": "auth.login.success",
            "actor": null,
            "actor_role": "collector",
            "auditable_type": "App\\Models\\User",
            "auditable_id": 7,
            "old_values": null,
            "new_values": {
                "email": "eboueur.nord@example.test"
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:21+01:00"
        },
        {
            "id": 26,
            "event": "user.password.reset",
            "actor": {
                "id": 1,
                "name": "Super Admin",
                "email": "superadmin@example.test"
            },
            "actor_role": "super_admin",
            "auditable_type": "App\\Models\\User",
            "auditable_id": 7,
            "old_values": null,
            "new_values": {
                "email": "eboueur.nord@example.test"
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:18+01:00"
        },
        {
            "id": 25,
            "event": "user.activated",
            "actor": {
                "id": 1,
                "name": "Super Admin",
                "email": "superadmin@example.test"
            },
            "actor_role": "super_admin",
            "auditable_type": "App\\Models\\User",
            "auditable_id": 7,
            "old_values": {
                "is_active": false
            },
            "new_values": {
                "is_active": true
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:17+01:00"
        },
        {
            "id": 24,
            "event": "user.deactivated",
            "actor": {
                "id": 1,
                "name": "Super Admin",
                "email": "superadmin@example.test"
            },
            "actor_role": "super_admin",
            "auditable_type": "App\\Models\\User",
            "auditable_id": 7,
            "old_values": {
                "is_active": true
            },
            "new_values": {
                "is_active": false
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:14+01:00"
        },
        {
            "id": 23,
            "event": "auth.login.success",
            "actor": null,
            "actor_role": "collector",
            "auditable_type": "App\\Models\\User",
            "auditable_id": 7,
            "old_values": null,
            "new_values": {
                "email": "eboueur.nord@example.test"
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:12+01:00"
        },
        {
            "id": 22,
            "event": "user.updated",
            "actor": {
                "id": 1,
                "name": "Super Admin",
                "email": "superadmin@example.test"
            },
            "actor_role": "super_admin",
            "auditable_type": "App\\Models\\User",
            "auditable_id": 7,
            "old_values": {
                "name": "Éboueur Nord 1",
                "phone": "+237600000009",
                "sector_id": 2
            },
            "new_values": {
                "name": "Éboueur Nord 1 bis",
                "phone": "+237600000010",
                "sector_id": 2
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:09+01:00"
        },
        {
            "id": 21,
            "event": "user.created",
            "actor": {
                "id": 1,
                "name": "Super Admin",
                "email": "superadmin@example.test"
            },
            "actor_role": "super_admin",
            "auditable_type": "App\\Models\\User",
            "auditable_id": 7,
            "old_values": null,
            "new_values": {
                "role": "collector",
                "email": "eboueur.nord@example.test",
                "sector_id": 2
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:58:02+01:00"
        },
        {
            "id": 20,
            "event": "household.location.updated",
            "actor": {
                "id": 4,
                "name": "Ménage Test 1",
                "email": "menage1@example.test"
            },
            "actor_role": "household",
            "auditable_type": "App\\Models\\User",
            "auditable_id": 4,
            "old_values": {
                "latitude": 6.375,
                "longitude": 2.395,
                "sector_id": 1
            },
            "new_values": {
                "latitude": 6.385,
                "longitude": 2.395,
                "sector_id": 2
            },
            "ip_address": "127.0.0.1",
            "created_at": "2026-12-17T21:57:48+01:00"
        }
    ],
    "meta": {
        "current_page": 1,
        "per_page": 15,
        "last_page": 3,
        "total": 34
    }
}
```


Erreur `422` période incohérente (message anglais) :

```
{
    "message": "The to field must be a date after or equal to from.",
    "errors": {
        "to": [
            "The to field must be a date after or equal to from."
        ]
    }
}
```


---

## 7. Endpoints communs (tous rôles)

Hors groupes de rôle, sous `auth:sanctum` + `active` + `password.changed` (donc **indisponibles**
tant que `must_change_password = true`).

| Méthode | URL | Rôles |
|---|---|---|
| GET | `/api/sector` | tous |
| POST | `/api/device-tokens` | tous |
| DELETE | `/api/device-tokens/{token}` | tous |
| GET | `/api/collector/sectors` | collector (§5.8) |
| GET | `/api/collector/map` | collector |
| GET | `/api/admin/map` | sector_admin, super_admin |

(Les deux routes `map` sont documentées au §5.7 et §6.5 : même contrôleur, même format.)

### 7.0 `GET /api/sector` — secteur de l'utilisateur connecté

Aucun paramètre requis. Le serveur renvoie automatiquement le secteur lié à l'utilisateur
authentifié.

```bash
curl -X GET http://127.0.0.1:8000/api/sector \
  -H "Accept: application/json" \
  -H "Authorization: Bearer $TOKEN"
```

**Ménage** — `HTTP 200`, le secteur avec boundary GeoJSON normalisé :

```
{
    "message": "Secteur.",
    "data": {
        "id": 1,
        "name": "Secteur Centre",
        "code": "CTR-01",
        "boundary": {
            "type": "Polygon",
            "coordinates": [
                [
                    [
                        2.38,
                        6.36
                    ],
                    [
                        2.4,
                        6.36
                    ],
                    [
                        2.4,
                        6.38
                    ],
                    [
                        2.38,
                        6.38
                    ],
                    [
                        2.38,
                        6.36
                    ]
                ]
            ]
        }
    }
}
```


**Éboueur** — même structure que le ménage (`HTTP 200`) :

```
{
    "message": "Secteur.",
    "data": {
        "id": 1,
        "name": "Secteur Centre",
        "code": "CTR-01",
        "boundary": {
            "type": "Polygon",
            "coordinates": [
                [
                    [
                        2.38,
                        6.36
                    ],
                    [
                        2.4,
                        6.36
                    ],
                    [
                        2.4,
                        6.38
                    ],
                    [
                        2.38,
                        6.38
                    ],
                    [
                        2.38,
                        6.36
                    ]
                ]
            ]
        }
    }
}
```


**Admin de secteur** — même structure (`HTTP 200`) :

```
{
    "message": "Secteur.",
    "data": {
        "id": 1,
        "name": "Secteur Centre",
        "code": "CTR-01",
        "boundary": {
            "type": "Polygon",
            "coordinates": [
                [
                    [
                        2.38,
                        6.36
                    ],
                    [
                        2.4,
                        6.36
                    ],
                    [
                        2.4,
                        6.38
                    ],
                    [
                        2.38,
                        6.38
                    ],
                    [
                        2.38,
                        6.36
                    ]
                ]
            ]
        }
    }
}
```


**Super admin** — `HTTP 200`, data = null car le super admin n'a pas de secteur associé :

```
{
    "message": "Aucun secteur associé à ce compte.",
    "data": null
}
```


| Champ | Type | Description |
|---|---|---|
| `data.id` | int \| null | identifiant du secteur (`null` si aucun) |
| `data.name` | string \| null | nom lisible (ex. « Secteur Centre ») |
| `data.code` | string \| null | code court (ex. « CTR-01 ») |
| `data.boundary` | object \| null | GeoJSON Polygon `coordinates` ou `null` |
| `data.boundary.type` | string \| null | toujours `"Polygon"` quand présent |
| `data.boundary.coordinates` | array \| null | tableau d'anneaux `[ [lng, lat], … ]` (fermé) |

Si `boundary` est `null` sur un secteur (secteur créé sans périmètre), les 3 champs `id`, `name`,
`code` sont bien présents mais `boundary` vaut `null`. Les utilisateurs seedés ont toujours un
périmètre non null.

### 7.1 `POST /api/device-tokens` — enregistrer un jeton d'appareil

| Champ | Type | Obligatoire | Règle |
|---|---|---|---|
| `token` | string | oui | ≤ 255 (jeton FCM/APNs) |
| `platform` | string | oui | `android` ou `ios` **exactement** |

Comportement **upsert** sur `token` : si le même jeton existe déjà (appareil partagé, ou
déconnexion/reconnexion), il est **réassigné** à l'utilisateur courant et `last_used_at` est
mis à jour. Le `id` renvoyé est donc stable.

```bash
curl -X POST http://127.0.0.1:8000/api/device-tokens \
  -H "Accept: application/json" -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"token":"fcm-token-menage-1","platform":"android"}'
```

HTTP 201 — le jeton lui-même n'est **pas** renvoyé :

```
{
    "message": "Jeton enregistré.",
    "data": {
        "id": 1,
        "platform": "android",
        "last_used_at": "2026-12-17T21:58:53+01:00"
    }
}
```


Réassignation par un autre utilisateur (même jeton, plateforme changée) : `id` inchangé,

```
{
    "message": "Jeton enregistré.",
    "data": {
        "id": 1,
        "platform": "ios",
        "last_used_at": "2026-12-17T21:58:57+01:00"
    }
}
```


Erreurs `422` :

```
{
    "message": "Plateforme inconnue (android ou ios).",
    "errors": {
        "platform": [
            "Plateforme inconnue (android ou ios)."
        ]
    }
}
```


```
{
    "message": "Le jeton de l'appareil est obligatoire.",
    "errors": {
        "token": [
            "Le jeton de l'appareil est obligatoire."
        ]
    }
}
```


### 7.2 `DELETE /api/device-tokens/{token}` — supprimer un jeton d'appareil

Le jeton passe dans l'**URL** (et non dans le corps) : il faut donc l'encoder
(`Uri.encodeComponent`). La suppression n'est possible que pour un jeton appartenant à
l'utilisateur courant.

```bash
curl -X DELETE "http://127.0.0.1:8000/api/device-tokens/fcm-token-menage-1" \
  -H "Accept: application/json" -H "Authorization: Bearer $TOKEN"
```

HTTP 200 :

```
{
    "message": "Jeton supprimé.",
    "data": null
}
```


Jeton déjà absent : `404` avec `data: null` (idempotence à gérer côté app) :

```
{
    "message": "Jeton introuvable.",
    "data": null
}
```


---

## 8. Référentiels (enums et valeurs exactes)

### 8.1 Rôles (`user.role`) — enum `App\Enums\Role`

| Valeur JSON | Sens | Périmètre |
|---|---|---|
| `super_admin` | Super administrateur | tout, tous secteurs (`sector = null`) |
| `sector_admin` | Administrateur de secteur | son `sector_id` uniquement |
| `collector` | Éboueur | son `sector_id` |
| `household` | Ménage | ses propres signalements |

En base, `roles.label` contient aussi `Super administrateur`, `Administrateur de secteur`,
`Éboueur`, `Ménage` — mais **ce libellé n'est jamais exposé par l'API** : seule la valeur
technique (`household`, etc.) est renvoyée. L'app doit fournir ses propres traductions.

### 8.2 Statuts de signalement (`report.status`) — enum `App\Enums\ReportStatus`

| Valeur JSON | Sens |
|---|---|
| `pending` | en attente de ramassage |
| `collected` | ramassé (`collected_at` et `collected_by` renseignés) |
| `cancelled` | annulé par le ménage |

### 8.3 Statuts de demande de changement de secteur — enum `App\Enums\ChangeRequestStatus`

| Valeur JSON | Sens |
|---|---|
| `pending` | en attente de décision admin |
| `approved` | approuvée (le `sector_id` de l'éboueur a été changé) |
| `rejected` | refusée (motif éventuel dans `decision_note`) |

### 8.4 Plateformes de jeton d'appareil — enum `App\Enums\Platform`

| Valeur JSON | Sens |
|---|---|
| `android` | Android (FCM) |
| `ios` | iOS (APNs) |

Toute autre valeur → `422 "Plateforme inconnue (android ou ios)."`

### 8.5 Couleurs de carte (`MapMarker.color`)

| Valeur | Sens |
|---|---|
| `green` | le ménage n'a **aucun** signalement en attente |
| `red` | le ménage a **au moins un** signalement `pending` (miroir de `has_pending_report`) |

Ces deux valeurs sont les seules produites par `MapController`.

### 8.6 `code` d'erreur applicatif (chaîne stable, à utiliser dans le code Dart)

| `code` | HTTP | Signification |
|---|---|---|
| `password_change_required` | 403 | mot de passe provisoire à changer |
| `account_disabled` | 403 | compte désactivé |
| `account_locked` | 423 | verrouillage temporaire (`locked_until`) |
| `too_many_attempts` | 429 | limiteur de débit (login/inscription) |

`App\Enums\LoginStatus` (`success`, `invalid`, `locked`, `disabled`, `forbidden`) est un enum
**interne** au service de connexion : il n'apparaît jamais tel quel dans le JSON.

### 8.7 Événements du journal d'audit (`audit_logs.event`)

Valeurs réellement écrites par le code (à utiliser pour le filtre `?action=`) :

`auth.register`, `auth.login.success`, `auth.login.failed`, `auth.login.locked`,
`auth.password.changed`, `auth.web.logout`, `household.location.updated`,
`report.created`, `report.cancelled`, `report.collected`,
`sector.created`, `sector.updated`, `sector.deleted`,
`sector_change_request.created`, `sector_change_request.approved`,
`sector_change_request.rejected`,
`user.created`, `user.updated`, `user.activated`, `user.deactivated`, `user.deleted`,
`user.password.reset`.

`auditable_type` vaut le nom complet de la classe, avec `\` échappé en JSON :
`"App\Models\Report"`, `"App\Models\User"`, `"App\Models\Sector"`,
`"App\Models\SectorChangeRequest"`.
`actor_role` reprend une valeur de rôle (§8.1) ou `null` (échec de connexion sur e-mail inconnu).

---

## 9. Modèles de données (pour les classes Dart)

Conventions de lecture :
- **Type** = type JSON observé. `double` correspond au `num`/`double` Dart, `int` à `int`.
- **Nullable** : `oui` ⇒ `null` possible, `non` ⇒ toujours présent et non nul.
- Les objets imbriqués (`sector`, `household`, `collector`, `user`, `actor`, `decided_by`) sont
  parfois `null` **en entier** — toujours tester `if (json['x'] != null)`.
- Les champs absents signalés « (absent) » ne sont pas envoyés du tout (pas de `null`) : utiliser
  une valeur par défaut à la désérialisation.

### 9.1 `User` — ressource renvoyée par `login`, `register`, `me`, `change-password`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant |
| `name` | string | non | nom complet |
| `email` | string | non | e-mail (login) |
| `phone` | string | oui | téléphone |
| `role` | string | non | `super_admin` / `sector_admin` / `collector` / `household` |
| `sector` | `SectorRef` | oui | `null` pour un `super_admin` |
| `latitude` | double | oui | position du compte (ménage surtout) |
| `longitude` | double | oui | idem |
| `address_note` | string | oui | note d'adresse saisie à l'inscription |
| `is_active` | bool | non | compte actif |
| `must_change_password` | bool | non | mot de passe provisoire à changer |
| `last_login_at` | string (ISO 8601) | oui | dernier login réussi ; `null` au premier |

Note : `UserResource` n'expose **pas** `created_at`, `created_by`, `failed_login_attempts`,
`locked_until`.

### 9.2 `AuthResponse` — `POST /api/auth/login`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `token` | string | non | `"<id>|<48 caractères"` ; à stocker tel quel |
| `token_type` | string | non | toujours `"Bearer"` |
| `user` | `User` | non | profil complet |
| `must_change_password` | bool | non | duplicata de `user.must_change_password` |

### 9.3 `RegisterResponse` — `POST /api/auth/register`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `token` | string | non | idem login |
| `token_type` | string | non | `"Bearer"` |
| `user` | `User` | non | profil du ménage créé |
| `must_change_password` | *(absent)* | — | **non envoyé** (toujours `false` à l'inscription, cf. `user.must_change_password`) |

### 9.4 `SectorRef` — secteur imbriqué

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant |
| `name` | string | non | ex. `Secteur Centre` |
| `code` | string | non | ex. `CTR-01` |

### 9.5 `Report` — vue **ménage** (`/api/household/reports*`)

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant |
| `status` | string | non | `pending` / `collected` / `cancelled` |
| `latitude` | double | non | figée à la création du signalement |
| `longitude` | double | non | idem |
| `sector` | `SectorRef` | oui | secteur au moment du signalement |
| `reported_at` | string | oui | date de création |
| `collected_at` | string | oui | `null` tant que non ramassé |
| `collector` | `CollectorRef` | oui | éboueur ayant ramassé |

### 9.6 `CollectorRef`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant |
| `name` | string | non | nom |

### 9.7 `ReportCollectorView` — vue **éboueur** (`/api/collector/reports`)

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant (à réutiliser pour `collect`) |
| `household` | objet `{name, phone}` | oui | **sans `id`** — attention |
| `household.name` | string | non | nom du ménage |
| `household.phone` | string | oui | téléphone du ménage |
| `latitude` | double | non | position du signalement |
| `longitude` | double | non | idem |
| `distance_m` | int | oui | distance en mètres depuis la position passée en query ; **`null`** si `latitude`/`longitude` absents |
| `created_at` | string | oui | = `reported_at` (nom différent de la vue ménage !) |

### 9.8 `ReportAdminView` — vue **admin** (`/api/admin/reports`)

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant |
| `status` | string | non | `pending` / `collected` / `cancelled` |
| `latitude` | double | non | coordonnées du signalement |
| `longitude` | double | non | idem |
| `reported_at` | string | oui | date de création |
| `collected_at` | string | oui | date de ramassage |
| `household` | objet `{id, name, email, phone}` | oui | ménage émetteur |
| `sector` | `SectorRef` | oui | secteur |
| `collector` | `CollectorRef` | oui | éboueur |

### 9.9 `Household` — `/api/admin/households[/{id}]`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant |
| `name` | string | non | nom |
| `email` | string | non | e-mail |
| `phone` | string | oui | téléphone |
| `address_note` | string | oui | note d'adresse |
| `latitude` | double | oui | position |
| `longitude` | double | oui | position |
| `is_active` | bool | non | compte actif |
| `sector` | `SectorRef` | oui | secteur |
| `pending_reports_count` | int | non | signalements en attente (`0` si aucun) |
| `created_at` | string | oui | création du compte |
| `reports_count` | int | non | **détail uniquement**, total des signalements |
| `last_login_at` | string | oui | **détail uniquement** |

### 9.10 `AdminUser` — `/api/admin/users*`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant |
| `name` | string | non | nom |
| `email` | string | non | e-mail |
| `phone` | string | oui | téléphone |
| `role` | string | non | valeur de rôle (§8.1) — **chaîne ici, pas d'objet** |
| `sector` | `SectorRef` | oui | `null` pour un `super_admin` |
| `is_active` | bool | non | actif |
| `must_change_password` | bool | non | mot de passe provisoire |
| `created_by` | string | oui | **nom** du créateur (pas l'id), `null` pour les comptes seedés |
| `last_login_at` | string | oui | dernier login |
| `created_at` | string | oui | création |

Enveloppes : `POST /api/admin/users` renvoie `data: { user: AdminUser, temporary_password: string }` ;
`POST /api/admin/users/{id}/reset-password` renvoie `data: { user: AdminUser, temporary_password: string }`.

### 9.11 `Sector` — `/api/admin/sectors*`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant |
| `name` | string | non | nom unique |
| `code` | string | non | code unique court |
| `description` | string | oui | description libre |
| `boundary` | objet GeoJSON `Polygon` | oui | `{"type":"Polygon","coordinates":[[[lng,lat],…]]}` ; `null` = pas de périmètre |
| `users_count` | int | non | nombre de comptes rattachés (tous rôles) |
| `reports_count` | int | non | nombre de signalements du secteur |
| `created_at` | string | oui | création |

### 9.12 `SectorChangeRequest` — vue **éboueur** (`/api/collector/sector-change-requests`)

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant |
| `status` | string | non | `pending` / `approved` / `rejected` |
| `from_sector` | `SectorRef` | oui | secteur au moment de la demande |
| `to_sector` | `SectorRef` | oui | secteur demandé |
| `reason` | string | oui | motif saisi (≤ 500) |
| `decision_note` | string | oui | motif du refus (rempli par l'admin) |
| `decided_at` | string | oui | date de décision |
| `decided_by` | `CollectorRef`-like `{id, name}` | oui | admin décideur |
| `created_at` | string | oui | date de la demande |

### 9.13 `SectorChangeRequestAdminView` — vue **admin**

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant |
| `status` | string | non | `pending` / `approved` / `rejected` |
| `user` | objet `{id, name, email}` | oui | éboueur demandeur (**absent de la vue éboueur**) |
| `from_sector` | `SectorRef` | oui | secteur d'origine |
| `to_sector` | `SectorRef` | oui | secteur demandé |
| `reason` | string | oui | motif |
| `decision_note` | string | oui | motif de refus |
| `decided_by` | `{id, name}` | oui | admin décideur |
| `decided_at` | string | oui | date de décision |
| `created_at` | string | oui | date de demande |

### 9.14 `DeviceToken`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant interne |
| `platform` | string | non | `android` / `ios` |
| `last_used_at` | string | oui | date du dernier enregistrement |

Le champ `token` (valeur FCM/APNs) **n'est jamais renvoyé** : l'app doit le conserver de son côté.

### 9.15 `MapMarker` — `/api/collector/map`, `/api/admin/map`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | id du **ménage** (pas d'un signalement) |
| `name` | string | non | nom du ménage |
| `latitude` | double | non | position |
| `longitude` | double | non | position |
| `sector` | `SectorRef` | oui | secteur du ménage |
| `color` | string | non | `green` / `red` (§8.5) |
| `has_pending_report` | bool | non | `true` si au moins un signalement `pending` |

Les ménages **sans coordonnées** (`latitude` ou `longitude` nulles) sont **exclus** de la carte.

### 9.16 `RouteResponse` — `GET /api/collector/route`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `start` | `{latitude, longitude}` | non | point de départ (repris de la query) |
| `steps` | `RouteStep[]` | non | étapes ordonnées ; `[]` si aucun signalement |
| `count` | int | non | `steps.length` |
| `total_m` | int | non | distance cumulée en mètres (à vol d'oiseau) |
| `geometry` | `[double, double][]` | non | points `[latitude, longitude]` du tracé, du départ à la dernière étape ; `[]` sans étape |
| `mode` | string | non | `road` (tracé routier openrouteservice) ou `approximate` (segments droits) |

### 9.17 `RouteStep`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `step` | int | non | rang, commence à 1 |
| `id` | int | non | id du signalement (pour `collect`) |
| `household` | objet `{name, phone}` | oui | ménage à visiter |
| `latitude` | double | non | position |
| `longitude` | double | non | position |
| `distance_from_previous_m` | int | non | distance depuis l'étape précédente (ou depuis `start`) |
| `created_at` | string | oui | date du signalement (= `reported_at`) |

### 9.18 `Stats` — `GET /api/admin/stats`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `households` | int | non | nombre de ménages du périmètre |
| `collectors` | int | non | nombre d'éboueurs du périmètre |
| `pending_reports` | int | non | signalements en attente |
| `collected_today` | int | non | signalements ramassés aujourd'hui |
| `by_sector` | `BySector[]` | *(absent)* | **présent uniquement pour un `super_admin`** |

### 9.19 `BySector`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `sector_id` | int | non | id du secteur |
| `sector_name` | string | non | nom |
| `sector_code` | string | non | code |
| `households` | int | non | ménages |
| `collectors` | int | non | éboueurs |
| `pending_reports` | int | non | signalements en attente |
| `collected_today` | int | non | ramassés aujourd'hui |

### 9.20 `AuditLogEntry` — `GET /api/admin/audit-logs`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | identifiant (croissant) |
| `event` | string | non | voir §8.7 |
| `actor` | objet `{id, name, email}` | oui | auteur ; `null` pour un login sur e-mail inconnu |
| `actor_role` | string | oui | rôle de l'auteur |
| `auditable_type` | string | oui | ex. `App\Models\Report` |
| `auditable_id` | int | oui | id de la ressource concernée |
| `old_values` | objet | oui | valeurs avant, **déjà expurgées** des clés sensibles (`password`, `token`…) |
| `new_values` | objet | oui | valeurs après |
| `ip_address` | string | oui | IP de la requête |
| `user_agent` | string | oui | agent HTTP de la requête (**champ ajouté** pour le panneau web ; il est stocké en base et était jusqu'ici non exposé — ajout additif, les clients existants peuvent l'ignorer) |
| `created_at` | string | oui | horodatage |

### 9.21 `PageMeta` — bloc `meta` de toute réponse paginée

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `current_page` | int | non | page courante (1-based) |
| `per_page` | int | non | toujours `15` |
| `last_page` | int | non | nombre de pages |
| `total` | int | non | nombre total d'éléments |

### 9.22 `ValidationError` — corps de toute réponse 422

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `message` | string | non | premier message, suffixé ` (and N more error[s])` si plusieurs |
| `errors` | `Map<String, List<String>>` | oui | absent quand l'erreur vient de `invalid(..., 422)` sans `$errors` |

### 9.23 `HouseholdLocationResponse` — `PATCH /api/household/location`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `latitude` | double | non | nouvelle latitude enregistrée |
| `longitude` | double | non | nouvelle longitude |
| `sector` | `SectorRef` | oui | secteur recalculé |

### 9.24 `CollectorLocationResponse` — `POST /api/collector/location`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `latitude` | double | non | latitude enregistrée |
| `longitude` | double | non | longitude enregistrée |
| `expires_in_minutes` | int | non | durée de vie du cache (`10`) |

### 9.25 `CollectResult` — `POST /api/collector/reports/{id}/collect`

| Champ | Type | Nullable | Description |
|---|---|---|---|
| `id` | int | non | id du signalement |
| `status` | string | non | `collected` |
| `collected_at` | string | oui | horodatage du ramassage |
| `collected_by` | int | non | id de l'éboueur |

> Les 3 formes de `Report` (9.5, 9.7, 9.8) et les 2 formes de `SectorChangeRequest`
> (9.12, 9.13) sont **différentes** : ne pas réutiliser une seule classe Dart sans mapper
> explicitement les champs.

---

## 10. Particularités à connaître côté mobile

### 10.1 Tri par distance (éboueur)

`GET /api/collector/reports` change de comportement selon la query :

```dart
// avec position → distance_m renseignée + tri croissant par distance
GET /api/collector/reports?latitude=6.3703&longitude=2.3912
// sans position → distance_m = null + tri reported_at décroissant
GET /api/collector/reports
```

- **Il faut envoyer les deux** (`latitude` **et** `longitude`) pour obtenir `distance_m` :
  avec seulement `latitude`, `distance_m` reste `null` et l'ordre redevient chronologique
  (capture `col-15-partial-geo`).
- La position envoyée ici n'est **pas** mémorisée : c'est un simple paramètre de calcul.
  Pour publier sa position, l'éboueur doit appeler `POST /api/collector/location`.
- `GET /api/collector/route` exige **toujours** `latitude` + `longitude` (422 sinon) : la tournée
  dépend du point de départ.

### 10.2 Pagination

- Paramètre unique : `?page=N` (1-based). `per_page` = 15, non modifiable.
- Utiliser `meta.last_page` / `meta.total` pour l'infini scroll ; `data: []` = fin de liste.
- Les listes `map` et `route` ne sont **pas** paginées : elles peuvent être volumineuses
  (`map` = tous les ménages du secteur ; `route` = tous les signalements en attente).

### 10.3 Position live de l'éboueur

- `POST /api/collector/location` écrit dans le **cache pendant 10 minutes** (`expires_in_minutes`
  dans la réponse). Il n'y a **aucune colonne en base** et **aucun endpoint de lecture**.
- Conséquence : la position n'est jamais « historique », elle expire toute seule. Rien ne sert de
  l'envoyer plus souvent que nécessaire ; un envoi **toutes les 2 à 5 minutes** et à chaque
  changement significatif est un bon compromis (recommandation, non imposée par le serveur : le
  code n'applique aucune fréquence). La seule contrainte réelle : au-delà de 10 min sans envoi,
  l'information est perdue.
- L'API n'expose **pas** la position des éboueurs aux ménages (voir §11).

### 10.4 Mot de passe provisoire renvoyé une seule fois

`POST /api/admin/users` et `POST /api/admin/users/{id}/reset-password` renvoient
`temporary_password` en clair. Il n'est **jamais** renvoyé une seconde fois (aucun stockage en
clair) et **aucun e-mail** n'est envoyé. L'écran admin doit permettre de copier cette valeur
immédiatement.

### 10.5 Jetons d'appareil (notifications)

- **Enregistrer** : après chaque `login` réussi **et** après chaque changement de mot de passe,
  appeler `POST /api/device-tokens` avec le jeton FCM/APNs courant. L'opération est un *upsert*
  (le même jeton est réassigné à l'utilisateur courant) → l'appeler plusieurs fois est sans danger.
- **Supprimer** : avant `POST /api/auth/logout` (l'ordre n'est pas imposé, mais `device-tokens`
  exige un jeton valide), avec `DELETE /api/device-tokens/{token}`. Un `404` signifie simplement
  que le jeton n'existait plus : à ignorer.
- Attention : `{token}` est dans l'URL, il faut l'encoder.
- Attention : ces routes sont bloquées par `password.changed` (403) tant que le mot de passe
  provisoire n'est pas changé, et par `active` (403/401) sur un compte désactivé.

### 10.6 Autres pièges

- **`must_change_password` est dupliqué** (racine + `user`). Utiliser la racine pour la navigation.
- **Un seul signalement en attente par ménage** (`409`) et **une seule demande de secteur**
  (`409`) : refléter ces contraintes dans l'UI plutôt que de laisser l'utilisateur réessayer.
- **`PATCH /api/household/location` est refusé (422) tant qu'un signalement est en attente**.
- **Le ménage peut changer de secteur lui-même** en déplaçant sa position : ses signalements
  passés restent dans l'ancien secteur, mais il disparaît des listes de l'ancien `sector_admin`.
- **Les coordonnées d'un signalement sont figées** à sa création (celles du ménage à cet instant).
- **`last_login_at` renvoyé par `login` est déjà mis à jour** : c'est l'heure de la connexion en
  cours, pas la précédente.
- **`403` avec `code=password_change_required`** doit être traité **avant** le traitement générique
  des 403 (rôle), sinon l'utilisateur sera déconnecté à tort.
- **`401` peut signifier « jeton révoqué »** (déconnexion ailleurs, changement de mot de passe sur
  un autre appareil, désactivation par un admin) : purger et renvoyer à l'écran de connexion.
- **Les messages d'erreur ne sont pas tous en français** (pas de dossier `lang/`) : ne jamais
  les afficher comme source de vérité pour un traitement automatique.

---

## 11. Ce que l'API ne fait PAS encore

| Sujet | État |
|---|---|
| **Lecture de la position live des éboueurs** | *Absent*. `POST /api/collector/location` écrit uniquement en cache 10 min ; **aucune route de lecture** pour les ménages ni pour les admins. La position d'un éboueur n'est pas affichable sur la carte. |
| **Envoi des notifications push** | *Absent*. Les jetons d'appareil (`device_tokens`) sont stockés/mis à jour/supprimés, mais **aucun code d'envoi** (FCM/APNs) n'existe : le mobile ne recevra aucune push pour l'instant. |
| **Mot de passe oublié / reset en autonomie** | *Absent*. Pas de `POST /api/auth/forgot-password` ni de `reset-password` public (la table `password_reset_tokens` existe, les routes web non). Seule une réinitialisation par un admin (`POST /api/admin/users/{id}/reset-password`) est possible. |
| **Expiration / rafraîchissement du jeton** | *Absent*. `config/sanctum.php` : `'expiration' => null`, pas de refresh token, pas de `expires_at`. Le jeton vit jusqu'à déconnexion/révocation. |
| **Temps réel** | *Absent*. Aucun WebSocket, aucun événement poussé : tout est en polling (le mobile doit recharger `status`, `reports`, `route`, `map` lui-même). |
| **Photos / pièces jointes de signalement** | *Absent*. Un signalement ne porte ni photo, ni commentaire, ni type de déchet. |
| **Écriture sur les ménages** | *Absent*. `/api/admin/households` est en lecture seule : pas de création/modification/suppression d'un ménage par l'admin (uniquement via `register` par le ménage). |
| **Modification d'un signalement** | *Absent*. Seuls `POST` (créer), `PATCH .../cancel` (annuler) et `POST .../collect` (ramasser) existent. Pas de réouverture, pas de suppression. |
| **Annulation d'une demande de changement de secteur par l'éboueur** | *Absent*. Une demande `pending` ne peut être ni annulée ni modifiée ; elle bloque toute nouvelle demande (`409`). |
| **Liste des secteurs pour un ménage** | *Partiel*. `GET /api/collector/sectors` existe pour l'éboueur (§5.8), mais le ménage n'a pas d'équivalent : son changement de secteur passe uniquement par `PATCH /api/household/location` (re-détection automatique). |
| **Géocodage inverse / adresse** | *Absent*. `address_note` est une saisie libre ; aucune conversion coordonnées → adresse. |
| **Itinéraire routier** | *Absent*. Les distances de la tournée sont orthodromiques (Haversine, à vol d'oiseau), pas des distances routières. |
| **Historique d'activité côté ménage/éboueur** | *Absent*. `audit-logs` est réservé au `super_admin`. |
| **Retour d'information vers le ménage** | *Absent*. Aucune route ne permet au ménage de noter, commenter ou signaler un problème sur un ramassage. |
| **Suppression d'un signalement / purge RGPD** | *Absent*. Pas de `DELETE` sur les signalements, pas d'endpoint de suppression de compte côté utilisateur. |
| **Recherche / tri configurables** | *Partiel*. Tri et `per_page` fixes (15) ; seul `search` existe, sur les ménages, les comptes et (via `action`) le journal. |
| **Notifications in-app** | *Absent*. Aucune route `notifications`. |

---

---

## 12. Annexe

### 12.1 Comment reproduire les captures

```bash
# 1) Installer les dépendances (déjà faites si vendor/ existe)
composer install --quiet && npm install --silent

# 2) Configurer le .env (DB + ADMIN) — les secrets sont dans .env.example

# 3) Remettre la base proprement et lancer le serveur
php artisan migrate:fresh --seed
# Modifier temporairement APP_DEBUG=false pour des réponses d'erreur propres :
sed -i 's/^APP_DEBUG=true/APP_DEBUG=false/' .env
php artisan serve --host=127.0.0.1 --port=8000 &

# 4) Exécuter le script de capture (réutilise tous les tokens capturés séquentiellement)
bash docs/capture.sh

# 5) Arrêter le serveur, restaurer .env, remettre la DB
kill %1   # ou tuer php -S manuellement
cp .env.bak .env
rm -f .env.bak
php artisan migrate:fresh --seed
```

Les corps de réponse réels sont dans `docs/_captures/<nom>.body`, les codes HTTP dans
`<nom>.http` et les en-têtes complets dans `<nom>.headers`.

### 12.2 État du serveur au moment des captures

- Laravel 13.17 / Sanctum 4.0 / PHP 8.3.30 / MySQL sur Laragon
- `.env` avec **`APP_DEBUG = false`** (corps d'erreur épurés ; voir §1.5 « Différence APP_DEBUG »)
- `DB_CONNECTION=mysql`, `DB_TIMEZONE=+01:00` (dates avec offset `+01:00`)
- Cache/session sur `database` → limiter de débit redémarrable par `migrate:fresh`

Comptes seedés initiaux :

| E-mail | Mot de passe initial | Rôle | Secteur | must_change |
|---|---|---|---|---|
| `superadmin@example.test` | `$SUPER_ADMIN_PASSWORD` (.env) | super_admin | aucun | non |
| `admin.centre@example.test` | `ChangeMe-123` | sector_admin | CTR-01 | oui |
| `eboueur1@example.test` | `ChangeMe-123` | collector | CTR-01 | oui |
| `menage1@example.test` | `ChangeMe-123` | household | CTR-01 | non |

*(L'éboueur Centre 1 est muté au Nord pendant les tests puis retourne au Centre.)*

### 12.3 Endpoints documentés

| Groupe | Nombre | URL de base |
|---|---|---|
| Auth | 5 | `/api/auth/register/login/logout/me/change-password` |
| Ménage | 6 | `/api/household/reports` (+ `{id}` × 2), `status`, `location` |
| Éboueur | 8 | `/api/collector/reports` (+ `{id}/collect`), `route`, `location`, `sector-change-requests` (+ `{id}` × 2), `sectors`, `map` |
| Admin | 22 | `stats`, `reports`, `households` (+ `{id}` × 2), `map`, `users` (+ `{id}` × 5), `sectors` (+ `{id}` × 3), `sector-change-requests` (+ `{id}` × 2), `audit-logs` |
| Commun | 3 | `/api/sector`, `device-tokens` (+ `{token}`) |
| **Total** | **44** | — |

Toutes les routes de `routes/api.php` sont couvertes.

### 12.4 « Non testé »

Les lignes suivantes n'ont **pas été capturées** (comportement déduit du code mais pas vérifié
par curl lors de cette session) :

| Endpoint / scénario | Raison |
|---|---|
| **429 register** (`throttle:register`, 10/min par IP) | Testé : oui, capture `cs-04-register-429` → `{"message":"Trop de tentatives. Réessayez dans une minute.","code":"too_many_attempts"}` avec `Retry-After` (harmonisé avec login). |
| **422 « Aucun secteur associé à votre compte »** sur `collector/reports`, `collector/route` | Aucun éboueur sans secteur dans les données test (aucun moyen d'en créer via l'API admin avec ce rôle) |
| **422 « Votre position n'est pas encore enregistrée dans un secteur »** | Le ménage seedé a toujours une position; on ne teste qu'avec une position valide |
| **500 error body** | Aucune erreur serveur déclenchée volontairement |
| **`GET /api/admin/users/{id}`** pour un id appartenant à un rôle `household` (non accessible via `findOrFail` car filtré par rôle) | `404` attendu mais pas capturé explicitement |
| **`POST /api/admin/users` role=`household`** → `422` | Testé et capturé (`adm-59`) |

*Note :* Les deux premières entrées ci-dessus montrent qu'un certain nombre de cas « non testé »
préalablement identifiés ont finalement été couverts. Seules les trois lignes restantes
(422 « Aucun secteur… », 422 « Votre position… », 500) restent véritablement non testées.

### 12.5 Incohérences observées entre le code et le comportement (ou entre endpoints)

| # | Incohérence | Impact pour Flutter |
|---|---|---|
| 1 | **`GET /api/auth/me`** répond `{"user": …}` **sans** enveloppe `data/message`. Tous les autres succès utilisent `{"message":"…","data":…}`. `login`/`register` ne contiennent ni `message` ni `data`. | Le parser Dart doit distinguer `me` de tout le reste. |
| 2 | **`Report` en vue éboueur** utilise `created_at` à la place de `reported_at`. Pas la même valeur chronologique (les timestamps SQL `reported_at` et `created_at` peuvent différer). La clé `household` n'a pas d'`id`. | Ne pas utiliser la même classe modèle pour les 3 vues de `Report` (ménage / éboueur / admin). Mapper `created_at → reported_at`. |
| 3 | **`EnsureUserIsActive` supprime les jetons au passage.** Si un admin désactive un compte via le panneau web (qui passe par la même logique), le prochain appel de l'app renvoie `401 Unauthenticated` au lieu de `403 account_disabled`. Via l'API admin (`deactivate`), les jetons sont aussi supprimés immédiatement → `401`. | Il est quasi impossible de recevoir le `403 account_disabled` avec un jeton toujours valide depuis l'API. Le client peut traiter `401` comme « potentiellement désactivé ». |
| 4 | **Certains 422 métier n'ont pas de clé `errors`** (ex. `hh-02-report-store-conflict`, `hh-10-cancel-collected-409`, `col-13-sector-same-sector-422`, `adm-41-sector-delete-with-users`). Ils utilisent `invalid(msg, [], 422)` qui écrit `errors` vide → absent. | Le parser ne peut pas toujours s'attendre à `response["errors"]`. Tester `response.containsKey("errors")`. |
| 5 | **Messages d'erreur mélangés FR / EN** — il n'y a pas de dossier `lang/fr/`. Les validations explicites du code sont en français, mais celles de Laravel par défaut (`Rule::enum`, `after_or_equal`, etc.) restent en anglais : `"The selected status is invalid."`, `"The selected role is invalid."`, `"The to field must be a date after or equal to from."`. | Ne jamais hardcoder de messages d'erreur côté Flutter. Toujours afficher `error.value.first` (liste) si possible, sinon accepter du FR partiel + quelques fragments EN. |
| 6 | **Code d'erreur `forbidden_role`** dans `AuthController::login()` : jamais atteint par l'API (`LoginService::attempt()` est appelé sans restriction de rôle). Unique au canal web. | Ignorer dans le client mobile. |
| 7 | **`must_change_password` absente de `register`** — contrairement à `login`. La racine contient toujours `must_change_password`; seul `register` omet cette clé. | La valeur implicite est `false` (création avec mot de passe définitif). Documenter ce cas. |
| 8 | **`DELETE /api/device-tokens/{token}` renvoie 200** même quand le jeton n'existait plus (404 avec message friendly + `data:null`). Ce n'est pas une vraie erreur HTTP — c'est intentionnel (« jeton introuvable » ok). | L'app ne doit pas considérer ce résultat comme une erreur. |
| 9 | **`GET /api/admin/map?sector_id=abc`** : pas de validation sur le query param `sector_id` dans MapController. La valeur est castée `(int)` → `0`, filtre vide → liste vide. Contrairement aux autres endpoints admin où `exists:sectors,id` lève un 422. | Envoyer un paramètre invalide retourne `[]`, pas d'erreur. Vérifier côté app que le secteur sélectionné existe avant d'envoyer. |
| 10 | ~~**`429 register` vs `429 login`** : corps différents~~ **Corrigé** : le limiteur `register` utilise désormais le même format que `login` (`code: "too_many_attempts"`, message FR, `Retry-After` conservé — capture `cs-04-register-429`). Un seul format de `429` à gérer côté client. |
| 11 | **Le ménage peut changer de secteur seul** (`PATCH /api/household/location`) : l'ancien `sector_admin` voit soudain disparaître ce ménage de ses listes (`households`, `map`, `stats`, `reports`), sans notification. | Prévoir côté admin une alerte sur les ménages « perdus » de secteur. |

#### Différence importante : corps d'erreur selon `APP_DEBUG`

Avec **`APP_DEBUG = true`** (valeur du `.env` du projet), Laravel enrichit les `404` et `405`
d'un gros bloc contenant `exception`, `file`, `line` et `trace`. Toutes les captures de ce
document ont été réalisées avec **`APP_DEBUG = false`** (comme en production). Pour rappel, voici
à quoi ressemble un `404` modèle avec debug
active (voir ci-dessus pour un exemple). En production (`APP_DEBUG = false`), le même appel ne
retourne que `{"message":"No query results for model [...]"} `, nettement moins bavard.

**Recommandation** : ne pas activer `APP_DEBUG=true` côté API en production. Même avec
`APP_DEBUG=false`, les messages « No query results for model » restent verbeux et peu UX-friendly.
Pour améliorer, un handler 404 custom serait nécessaire.

### 12.6 Scripts produits

Fichier | Description
---|---
`docs/capture.sh` | Script bash complet reproduisant toutes les captures. Utilise `printf piped to stdin` pour contourner le problème d'UTF-8 sur Git Bash Windows. Sert de preuve reproductible.
`docs/_captures/*.body` | Réponses brutes (JSON).
`docs/_captures/*.http` | Codes HTTP extraits.
`docs/_captures/*.headers` | En-têtes HTTP bruts de chaque réponse.

Tous ces fichiers sont générés exclusivement par le script ; ils ne contiennent aucune donnée
inventée.


---

## Ajouts post-livraison

### `PATCH /api/auth/me` — modifier son propre profil

Authentifié (`auth:sanctum`, `active`, `password.changed`). Tous rôles.
Champs acceptés (tous optionnels, les autres clés sont ignorées) :
- `name` : chaîne non vide, 255 car. max
- `phone` : chaîne nullable, 30 car. max
- `address_note` : chaîne nullable, 255 car. max

Réponse `200 OK` :
```json
{
  "message": "Profil mis à jour.",
  "user": { "...": "UserResource" }
}
```
(Branchement du bouton « Enregistrer » en attente du lot du membre 5.)

### `POST /api/auth/forgot-password` et `POST /api/auth/reset-password`

Routes publiques (limitées par `throttle:password-forgot` et `throttle:password-reset`).
- `POST /api/auth/forgot-password` (`{ "email": "..." }`) : envoie un code à 6 chiffres valable 15 minutes (haché en base dans `password_reset_codes`). Renvoie toujours `200` avec le même message générique, que le compte existe ou non.
- `POST /api/auth/reset-password` (`{ "email": "...", "code": "123456", "password": "...", "password_confirmation": "..." }`) : code à usage unique, invalidé après 5 essais erronés. Réinitialise le mot de passe, lève le verrou éventuel et révoque tous les jetons Sanctum.

### Notifications push (FCM HTTP v1)

Utilise les routes existantes `POST /api/device-tokens` et `DELETE /api/device-tokens/{token}`.
Un `ReportObserver` (enregistré dans `AppServiceProvider`) déclenche l'envoi via `FcmPushService` après validation des transactions (`DB::afterCommit`) :
- Création d'un signalement `pending` → éboueurs actifs du secteur (`data.type = "report_created"`).
- Passage d'un signalement à `collected` → ménage concerné (`data.type = "report_collected"`).

Sans `FIREBASE_PROJECT_ID` ni `FIREBASE_CREDENTIALS`, aucun envoi n'est tenté et l'API continue de fonctionner normalement.
Les jetons retournant `404` / `UNREGISTERED` sont supprimés automatiquement de `device_tokens`.
