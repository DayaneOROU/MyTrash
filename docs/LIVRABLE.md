# MyTrash — Cahier des charges

## Membres du groupe

- AKPAMOLI Maribelle
- BALOGOUN Naïlath
- BOCO Giovania
- OROU SIME Dayane
- YAMADJAKO Maristelle

---

## 1. Introduction et contexte

### 1.1 Problème

Les éboueurs effectuent leurs tournées dans les quartiers sans savoir à l'avance quelles poubelles sont pleines. Ils passent par erreur devant certaines poubelles vides tout en manquant d'autres pleines, ce qui génère des trajets inutiles et un service irrégulier pour les ménages.

### 1.2 Solution proposée

MyTrash met en relation les ménages et les éboueurs d'un même secteur. Un ménage signale une poubelle pleine depuis son téléphone ; les éboueurs du secteur reçoivent la liste ordonnée par distance et un itinéraire optimisé jusqu'à chaque arrêt. Le résultat : moins de kilomètres parcourus, plus de collectes efficaces.

### 1.3 Objectifs

- Permettre au ménage de signaler rapidement une poubelle pleine et d'annuler le signal s'il a été fait par erreur.
- Donner aux éboueurs une vue claire des signalements actifs de leur secteur, triés par proximité, avec un tracé d'itinéraire.
- Fournir aux administrateurs de secteur un tableau de bord statistiques et une interface de gestion des éboueurs et des ménages.
- Garantir que chaque acteur ne voit que les données de son secteur via un mécanisme d'authentification fort et de cloisonnement côté serveur.

---

## 2. Étude des besoins

### 2.1 Acteurs et rôles

| Rôle | Système concerné | Périmètre de visibilité |
|---|---|---|
| Super admin | Web uniquement (Blade + Tabler) | Tous les secteurs, tous les comptes |
| Admin de secteur | Web + Mobile | Son seul secteur |
| Éboueur | Mobile uniquement | Ses seuls signalements et ménages du secteur |
| Ménage | Mobile uniquement | Ses propres signalements |

Quatre valeurs d'enum `App\Enums\Role` gèrent l'accès : `super_admin`, `sector_admin`, `collector`, `household`.

### 2.2 Besoins fonctionnels — Tableau MoSCoW

| ID | Besoin | Acteur | Priorité |
|---|---|---|---|
| BF-01 | S'inscrire (ménage), connexion (tous les rôles) | Ménage, Éboueur, Admin | Must |
| BF-02 | Changer son mot de passe quand `must_change_password = true` | Tous | Must |
| BF-03 | Mot de passe oublié avec code à 6 chiffres (15 min) | Ménage | Must |
| BF-04 | Modifier son profil (nom, téléphone, adresse) | Tous | Should |
| BF-05 | Signaler « poubelle pleine » (un seul pending par ménage) | Ménage | Must |
| BF-06 | Annuler son signalement en attente | Ménage | Must |
| BF-07 | Voir l'historique complet de ses signalements paginé | Ménage | Must |
| BF-08 | Mettre à jour sa position GPS → recalcul du secteur | Ménage | Must |
| BF-09 | Voir la liste des signalements en attente de son secteur | Éboueur | Must |
| BF-10 | Confirmer le ramassage (`collected`) | Éboueur | Must |
| BF-11 | Voir la tournée optimisée avec arrêts numérotés | Éboueur | Must |
| BF-12 | Voir la carte OpenStreetMap des ménages de son secteur | Éboueur | Should |
| BF-13 | Demander un changement de secteur | Éboueur | Should |
| BF-14 | Consulter ses demandes de changement de secteur | Éboueur | Should |
| BF-15 | Tableau de bord avec compteurs globaux + série 7/30 jours | Admin | Must |
| BF-16 | Rechercher et lister les ménages (search sur nom/tél/email) | Admin | Must |
| BF-17 | Voir le détail d'un ménage en lecture seule | Admin | Must |
| BF-18 | Filtrer les signalements par statut et période | Admin | Should |
| BF-19 | Créer, modifier, activer/désactiver, supprimer (soft delete) des éboueurs | Admin | Must |
| BF-20 | Réinitialiser le mot de passe d'un éboueur → temp password | Admin | Must |
| BF-21 | Gérer les secteurs (CRUD, boundary GeoJSON) | Super admin | Must |
| BF-22 | Approuver ou refuser une demande de changement de secteur | Super admin | Should |
| BF-23 | Consulter le journal d'audit complet avec filtres par événement | Super admin | Could |
| BF-24 | Notifications push (socle FCM stocke les tokens) | Tous | Won't |
| BF-25 | Photos/pièces jointes sur un signalement | Tous | Won't |
| BF-26 | Noter/commenter un ramassage | Ménage | Won't |

### 2.3 Besoins non fonctionnels

| Catégorie | Exigence |
|---|---|
| Performance | Pagination fixe à 15 éléments ; requêtes SQL groupées par secteur pour limiter les lectures. |
| Disponibilité | API REST stateless ; pas de WebSocket, tout est en polling côté mobile. |
| Portabilité | Backend multi-environnements (local, émulateur Android, réseau local). Mobile Android testé, Chrome utilisé par certains coéquipiers. |
| Maintenabilité | Conventions modèles Dart identiques (`fromJson`, champs `final`), contrôleur Laravel avec `FormRequest` et resource classes. |
| Accessibilité | Thème vert unifié, composants réutilisables (LoadingView, EmptyView, ErrorView). |

### 2.4 Contraintes et hypothèses

- Projet de cours : MVP produit en 4 à 5 jours.
- Budget zéro : services externes limités à OpenStreetMap (gratuit) et OpenRouteService (quota 2 000 req/jour).
- Les données sont seedées avec 7 secteurs de Cotonou et des données de démonstration.
- Aucun test automatisé n'est mentionné comme implémenté dans le code actuel (analyse statique `flutter analyze` seul vérifié).

---

## 3. Architecture et choix techniques

### 3.1 Architecture générale

```
┌─────────────┐    ┌──────────────────────────┐    ┌──────────┐
│   Mobile     │    │      Backend Laravel     │    │   MySQL   │
│   Flutter    │◄──►│  API REST + Sanctum      │◄──►│  8.4     │
│  (dio+provider)│   │  Controllers + Middleware│    │          │
│              │    │                          │    │          │
│  Leaflet/OSM │    │  Web admin Blade/Tabler  │    │          │
└─────────────┘    └──────────────────────────┘    └──────────┘
```

Le mobile communique exclusivement avec le backend via `https://api/*` en JSON. Le web admin s'exécute directement côté serveur via les vues Blade/Breeze.

### 3.2 Choix technologiques et justification

| Couche | Technologie | Justification |
|---|---|---|
| Framework backend | Laravel 13 | ORM Eloquent puissant, système de middlewares natif, Sanctum intégré pour les tokens API. |
| Auth | Sanctum 4 | Tokens plats, simple à mettre en oeuvre pour une app mobile, expiration configurable. |
| Base de données | MySQL 8.4 | Stockage JSON pour les boundaries GeoJSON, soft deletes natifs, trigger audit_logs. |
| Vue web admin | Blade + Breeze + Tabler | Rendu côté serveur rapide, composants Tailwind pré-faits, pas de complexité SPA. |
| Cartographie mobile | flutter_map + Leaflet côté web | OpenStreetMap gratuit, bibliothèque Flutter légère et bien maintenue. |
| Routing mobile | go_router | Navigation déclarative supportant deep links et state management intégré. |
| État mobile | Provider | Pattern ChangeNotifier simple et bien adapté aux apps petites/moyennes. |
| Géolocalisation | geolocator | Accède au GPS natif Android/iOS avec gestion fine des permissions. |
| Stockage local | flutter_secure_storage | Sauvegarde sécurisée du token Sanctum (keystore Android / Keychain iOS). |

### 3.3 Modèle de données — entités principales

Dix tables au total (migrations 2026_12_16_* + personal_access_tokens). Entités métier :

| Entité (Model) | Table | Clés étrangères | Relations |
|---|---|---|---|
| `Role` | `roles` | — | 1 vers N `User` |
| `Sector` | `sectors` | — | 1 vers N `User`, 1 vers N `Report` |
| `User` | `users` | `role_id` → roles, `sector_id` → sectors | N vers 1 Role, N vers 1 Sector. HasMany `Report` (via `household_id` ou `collected_by`). HasMany `DeviceToken`, HasMany `SectorChangeRequest`. SoftDeletes. |
| `Report` | `reports` | `household_id` → users, `sector_id` → sectors, `collected_by` → users | N vers 1 User (ménage), N vers 1 Sector, N vers 1 User (éboueur collecteur). Unique contrainte sur `pending_household_id`. SoftDeletes. |
| `SectorChangeRequest` | `sector_change_requests` | `user_id` → users, `from_sector_id` → sectors, `to_sector_id` → sectors, `decided_by` → users | N vers 1 User (éboueur demandeur), N vers 1 Sector (depuis), N vers 1 Sector (vers), N vers 1 User (décideur). Unique contrainte sur `pending_user_id`. |
| `DeviceToken` | `device_tokens` | `user_id` → users | N vers 1 User. Unique sur `token`. |
| `AuditLog` | `audit_logs` | `user_id` → users | N vers 1 User (actor). Ajout seul : triggers interdisent UPDATE/DELETE. |
| `PasswordResetCode` | `password_reset_codes` | — | Code hashé, limité à 5 essais, expirable. |

Relations clés :
- `User` ↔ `Sector` : chaque utilisateur appartient à un secteur (null pour super admin).
- `Report.household_id` : lien vers le ménage ayant créé le signalement.
- `Report.collected_by` : lien vers l'éboueur ayant confirmé le ramassage.
- `SectorChangeRequest.user_id` : éboueur demandeur.
- `SectorChangeRequest.decided_by` : super admin qui a tranché.

---

## 4. Diagrammes

### 4.1 Cas d'utilisation

```mermaid
flowchart LR
  A[Ménage] --> B[Se connecter / S'inscrire]
  A --> C[Signaler poubelle pleine]
  A --> D[Annuler un signalement]
  A --> E[Consulter historique]
  A --> F[Modifier sa position]
  A --> G[Modifier son profil]
  H[Éboueur] --> B
  H --> I[Consulter signalements secteur]
  H --> J[Confirmer ramassage]
  H --> K[Voir tournée optimisée]
  H --> L[Voir carte ménages secteur]
  H --> M[Demander changement secteur]
  N[Admin secteur] --> B
  N --> N1[Dashboard stats]
  N --> N2[Rechercher ménages]
  N --> N3[Gérer éboueurs]
  N --> N4[Filtrer signalements]
  N --> N5[Consulter carte]
  O[Super admin] --> B
  O --> O2[Gérer secteurs CRUD]
  O --> O3[Approuver/refuser changements]
  O --> O4[Consulter journal d'audit]
```

### 4.2 Classes (modèles Eloquent)

```mermaid
classDiagram
    class Role {
        +int id
        +string name
        +string label
    }

    class User {
        +int id
        +string name
        +string email
        +string phone
        +string password
        +foreignId role_id
        +foreignId sector_id
        +decimal latitude
        +decimal longitude
        +string address_note
        +boolean is_active
        +boolean must_change_password
        +unsignedSmallInteger failed_login_attempts
        +timestamp locked_until
        +timestamp last_login_at
        +SoftDeletes
        +hasRole(Role)
        +isLocked()
    }

    class Sector {
        +int id
        +string name
        +string code
        +string description
        +json boundary
        +SoftDeletes
    }

    class Report {
        +int id
        +foreignId household_id
        +foreignId sector_id
        +decimal latitude
        +decimal longitude
        +string status
        +timestamp reported_at
        +timestamp collected_at
        +foreignId collected_by
        +unsignedBigInteger pending_household_id
        +SoftDeletes
    }

    class SectorChangeRequest {
        +int id
        +foreignId user_id
        +foreignId from_sector_id
        +foreignId to_sector_id
        +string reason
        +string status
        +foreignId decided_by
        +timestamp decided_at
        +string decision_note
        +unsignedBigInteger pending_user_id
    }

    class DeviceToken {
        +int id
        +foreignId user_id
        +string token
        +string platform
        +timestamp last_used_at
    }

    class AuditLog {
        +int id
        +foreignId user_id
        +string actor_role
        +string event
        +string auditable_type
        +unsignedBigInteger auditable_id
        +json old_values
        +json new_values
        +string ip_address
        +string user_agent
    }

    Role "1" --> "*" User : role
    Sector "1" --> "*" User : sector
    User "1" --> "*" Report : reports
    User "1" --> "*" Report : collectedReports
    Sector "1" --> "*" Report : reports
    Report "1" --> "*" User : collector (collectedBy)
    User "1" --> "*" SectorChangeRequest : sectorChangeRequests
    SectorChangeRequest "1" --> "1" Sector : fromSector
    SectorChangeRequest "1" --> "1" Sector : toSector
    User "1" --> "*" DeviceToken : deviceTokens
    AuditLog "N" --> "1" User : user
```

### 4.3 Séquence — scénario principal (signalement → collecte)

```mermaid
sequenceDiagram
    participant M as Ménage
    participant API as API Laravel
    participant DB as MySQL
    participant E as Éboueur

    M->>API: POST /api/auth/login
    API->>DB: Vérifier credentials
    DB-->>API: User + token
    API-->>M: { token, user }

    M->>API: GET /api/household/status
    API->>DB: SELECT latest pending for household_id
    DB-->>API: null ou Report
    API-->>M: data

    M->>API: POST /api/household/reports
    API->>DB: CREATE report (status=pending)
    API->>DB: INSERT into audit_logs
    DB-->>API: OK
    API-->>M: 201 { message, data: Report }

    Note over E,API: L'éboueur consulte ses rapports
    E->>API: GET /api/collector/reports?lat=&lon=
    API->>DB: SELECT reports WHERE sector_id + ORDER BY distance
    DB-->>API: Liste paginée avec distance_m
    API-->>E: data [ ..., meta ]

    E->>API: POST /api/collector/reports/{id}/collect
    API->>DB: UPDATE reports SET status='collected'
    API->>DB: INSERT into audit_logs
    DB-->>API: OK
    API-->>E: { message, data: CollectResult }

    Note over M,API: Le ménage peut voir l'état mis à jour
    M->>API: GET /api/household/reports
    API->>DB: Historique avec status=collected
    DB-->>API: Data paginée
    API-->>M: Historique complet
```

### 4.4 Cycle de vie d'un signalement

```mermaid
stateDiagram-v2
    [*] --> pending: POST /household/reports
    pending --> collected: POST /collector/reports/{id}/collect
    pending --> cancelled: PATCH /household/reports/{id}/cancel
    collected --> [*]
    cancelled --> [*]

    note right of pending
        Un seul signalement
        pending autorisé
        par ménage.
    end note

    note right of collected
        Ramassage confirmé.
        Collected_at et
        collected_by renseignés.
    end note

    note right of cancelled
        Annulation volontaire
        par le ménage.
        Libère la contrainte.
    end note
```

---

## 5. Fonctionnement du système

### 5.1 Parcours ménage

1. **Inscription** : deux étapes obligatoires — saisie des infos (nom, e-mail, téléphone, mot de passe) puis sélection de la position GPS (par capteur ou carte interactive). Le secteur est déduit automatiquement. Si la position est hors des secteurs couverts, validation refusée.
2. **Connexion** : e-mail + mot de passe. Premier login si `must_change_password = true` → redirection forcée vers l'écran de modification. Sinon, accès direct au shell par rôle.
3. **Accueil** : affichage du secteur, état libre/en attente. Bouton central « Poubelle pleine ».
4. **Signalement** : confirmation → création d'un `Report pending`. Un seul signalement en attente par ménage possible (409 sinon). Affiche une `PendingCard` avec date et bouton annuler.
5. **Historique** : liste paginée de tous les signalements (pending, collected, cancelled), tri décroissant par date. Pull-to-refresh et bouton « Charger plus ».
6. **Modification de domicile** : `currentPosition()` ou sélecteur de carte. Envoi PATCH `/api/household/location`. Recalcul du secteur. Impossible pendant un signalement en attente (422).

### 5.2 Parcours éboueur

1. **Connexion** : e-mail + mot de passe (idem ménage/admin). Redirection vers `CollectorShell` selon onglets.
2. **Liste des signalements** : GET `/api/collector/reports` avec latitude + longitude → tri par distance croissante, champ `distance_m` renseigné. Sans position → tri chronologique inverse. Paginé.
3. **Ramassage** : bouton `CollectButton` dans chaque tuile. Confirmation → POST `/collector/reports/{id}/collect`. Passage à `collected`. Message snackbar. Tuile disparaît. Protection anti-double-envoi par flag `_busy`.
4. **Tournée** : GET `/api/collector/route` avec latitude + longitude obligatoires. Algorithme « plus proche voisin enchaîné ». Retourne étapes numérotées, `geometry` polyligne (OpenRouteService `road` ou approximation `approximate`), `mode`, distances cumulé `total_m`.
5. **Carte** : GET `/api/collector/map` → liste non paginée des ménages du secteur avec couleur (`red` si pending, `green` sinon).
6. **Changement de secteur** : dropdown secteurs disponibles (sauf le sien), motif optionnel (500 max). POST `/collector/sector-change-requests`. Une seule demande `pending` autorisée. Statut visible dans `ProfileSection`.

### 5.3 Parcours admin de secteur

1. **Tableau de bord** : compteurs globaux (`households`, `collectors`, `pending_reports`, `collected_today`). Switch 7/30 jours pour la série quotidienne.
2. **Signalements** : liste filtrable par statut (`pending`, `collected`, `cancelled`), période (`from`, `to`), page. Tri décroissant par `reported_at`.
3. **Ménages** : recherche debounce (400 ms) sur nom/telephone/email. Tuiles avec badge « X en attente ». Clic → fiche détaillée en lecture seule. Gestion des états : LoadingView, EmptyView, ErrorView, pagination infinie.
4. **Éboueurs** : création (nom, email, telephone, role=collector), activation/désactivation, suppression (soft delete), réinitialisation mot de passe (temporary_password affiché une fois). Recherche et filtre actif/inactif.
5. **Profil** : section commune à tous les rôles avec boutons modifier, changer mot de passe, déconnexion. Mode forcé bloqué par PopScope.

### 5.4 Parcours super admin

1. **Gestion des secteurs** : création (nom, code unique, description, boundary GeoJSON Polygon), modification, suppression. Lecture seule pour admin de secteur.
2. **Demandes de changement** : liste paginée de toutes les demandes (tous éboueurs). Actions approuver (change le `sector_id` de l'éboueur) ou refuser (avec `decision_note`).
3. **Journal d'audit** : lecture seule (triggers interdisent DELETE/UPDATE sur `audit_logs`). Filtre par `event` parmi les valeurs connues : `auth.register`, `auth.login.success`, `report.created`, `report.cancelled`, `report.collected`, `user.created`, etc.

### 5.5 Règles métier importantes

- **Un seul signalement `pending` par ménage** : unique index sur `pending_household_id`. 409 en cas de violation.
- **Un seul demande `pending` par éboueur** : unique index sur `pending_user_id`. 409 en cas de violation.
- **Cloisonnement par secteur** : middleware `role:<rôle>` → contrôleurs filtrent par `sector_id`. Un `sector_admin` ne voit jamais les données d'un autre secteur même si `sector_id` est passé en query param (ignoré).
- **Mot de passe provisoire bloquant** : toutes les routes sauf `change-password`, `me`, `logout` retournent 403 `password_change_required`.
- **Verrouillage compte** : après 5 échecs consécutifs de mot de passe, `locked_until` (15 min par défaut). Même bon mot de passe renvoie 423.
- **Limiteur réseau** : 10 tentatives/min/IP pour login/register, séparé du verrouillage compte.
- **Positions figées à la création** : `latitude`/`longitude` d'un `Report` ne changent jamais, même si le ménage déménage.
- **Position éboueur en cache** : POST `/collector/location` écrit dans Redis/cache 10 minutes, aucune colonne en base, aucune route de lecture.

---

## 6. Sécurité et gestion des rôles

### 6.1 Authentification et autorisation

Le backend utilise **Sanctum** (v4) avec un format de jeton `<id>|<48 caractères>`. Trois middlewares s'appliquent systématiquement dans cet ordre strict :

1. `auth:sanctum` → valide le jeton Bearer. Absent ou invalide → 401.
2. `active` (`EnsureUserIsActive`) → vérifie `is_active = true`. Compte désactivé → 403 `account_disabled`. Ce middleware supprime aussi les jetons de l'utilisateur au passage → le prochain appel retourne 401.
3. `password.changed` (`EnsurePasswordChanged`) → bloque si `must_change_password = true` → 403 `password_change_required`.
4. `role:<rôle>` → vérifie le rôle. Accès refusé → 403 `Accès refusé pour votre rôle.`.

Le jeton Sanctum n'a **pas d'expiration** (`'expiration' => null` dans config). Il ne meurt qu'à logout, changement/réinitialisation de mot de passe, désactivation ou suppression.

### 6.2 Journal d'audit

La table `audit_logs` est en **ajout seul** : deux triggers MySQL interdisent UPDATE et DELETE. Chaque insertion est effectuée par le service `AuditLogger` via des événements internes (`auth.register`, `auth.login.success`, `report.created`, `report.cancelled`, `report.collected`, `user.created`, `sector.created`, etc.). Le super admin seul y a accès (`GET /api/admin/audit-logs`).

### 6.3 Données personnelles et géolocalisation

- Les coordonnées GPS (`latitude`, `longitude`) sont stockées en `DECIMAL(10,7)` en base.
- Le token de notification FCM/APNs (**jeton d'appareil**) est sauvegardé dans `flutter_secure_storage` (Android Keystore / iOS Keychain) et supprimé avant `logout`. La valeur brute n'est **jamais** renvoyée par l'API (`DeviceToken.token` exclu des ressources).
- Les mots de passe sont hachés (bcrypt via `$hashed` cast Laravel). Le mot de passe temporaire envoyé lors d'une création d'éboueur par l'admin est affiché **une seule fois** en clair ; il n'existe aucun moyen de le récupérer ensuite.
- Les comptes utilisent le **soft delete** (`$table->softDeletes();`) sur `users` et `reports`, préservant ainsi l'historique en base.
- Aucune donnée personnellement identifiable (PII) n'est exposée dans les réponses publiques de l'API.

---

## 7. Aperçu de l'API

Vue synthétique des routes clés par rôle. Format général des réponses :
- Succès : `{ "message": "...", "data": {...} }` où `data` est objet, tableau ou `null`.
- Paginé : ajout de `"meta": { "current_page": N, "per_page": 15, "last_page": M, "total": T }`.
- Exceptions : `POST /auth/logout` → 204 vide ; `login`/`register` → sans enveloppe `data`/`message`.

Codes d'erreur principaux : 401, 403, 404, 409, 422, 423, 429.

### Authentification

| Méthode | Chemin | Description |
|---|---|---|
| `POST` | `/api/auth/register` | Inscription ménage (infos + position GPS obligatoire). |
| `POST` | `/api/auth/login` | Connexion, retourne token Bearer + user + `must_change_password`. |
| `POST` | `/api/auth/forgot-password` | Envoie code 6 chiffres (15 min). |
| `POST` | `/api/auth/reset-password` | Valide code + nouveau mot de passe. |
| `POST` | `/api/auth/change-password` | Change mot de passe existant. |
| `GET` | `/api/auth/me` | Profil de l'utilisateur connecté. |
| `PATCH` | `/api/auth/me` | Modifie nom, téléphone, adresse. |
| `POST` | `/api/auth/logout` | Déconnexion, 204 No Content. |

### Ménage

| Méthode | Chemin | Description |
|---|---|---|
| `GET` | `/api/household/status` | Signalement pending actuel ou null. |
| `POST` | `/api/household/reports` | Crée signalement poubelle pleine. |
| `PATCH` | `/api/household/reports/{id}/cancel` | Annule un signalement pending. |
| `PATCH` | `/api/household/location` | Met à jour position GPS + recalcul secteur. |

### Éboueur

| Méthode | Chemin | Description |
|---|---|---|
| `GET` | `/api/collector/reports` | Signalements pending secteur, tri distance. |
| `POST` | `/api/collector/reports/{id}/collect` | Confirme ramassage. |
| `GET` | `/api/collector/route` | Tournée optimisée avec geometry. |
| `GET` | `/api/collector/map` | Carte ménages secteur (couleurs). |
| `POST` | `/api/collector/sector-change-requests` | Demande changement secteur. |

### Admin

| Méthode | Chemin | Description |
|---|---|---|
| `GET` | `/api/admin/stats` | Compteurs dashboard + by_sector. |
| `GET` | `/api/admin/reports/series` | Série quotidienne signalements (7 ou 30 jours). |
| `GET` | `/api/admin/users` | Liste comptes (création éboueurs, activation/désactivation). |
| `POST` | `/api/admin/users/{id}/reset-password` | Réinitialise mot de passe, retourne temporary_password. |

### Super admin exclusif

| Méthode | Chemin | Description |
|---|---|---|
| `POST/PUT/DELETE` | `/api/admin/sectors[/id]` | CRUD secteurs avec boundary GeoJSON. |
| `PATCH` | `/api/admin/sector-change-requests/{id}/{approve,reject}` | Accepte ou refuse une demande. |
| `GET` | `/api/admin/audit-logs` | Journal d'audit avec filtres événement. |

La liste exhaustive est dans `backend/docs/API.md`.

---

## 8. Interface utilisateur

### 8.1 Écrans principaux — mobile

| Écran | Lot | Rôle | Description |
|---|---|---|---|
| `LoginScreen` | 1 | Tous | Titre, email, mot de passe (afficher/masquer), lien inscription, bouton chargement. |
| `RegisterScreen` | 1 | Ménage | Double étape : infos puis position GPS (capteur ou carte Interactive). |
| `ChangePasswordScreen` | 1 | Tous | Formulaire current/new/password_confirmation. Mode forcé (`PopScope` bloque retour). |
| `ForgotPasswordScreen` | 1 | Tous | Saisie email → code 6 chiffres → nouvelle mdp. |
| `HouseholdHomeScreen` | 2 | Ménage | Salutation, secteur, état (libre/en attente/sans pos.), bouton « Poubelle pleine », `PendingCard`. |
| `HouseholdHistoryScreen` | 2 | Ménage | Historique paginé, `RefreshIndicator`, « Charger plus ». |
| `CollectorReportsScreen` | 3 | Éboueur | Résumé `{meta.total} poubelles pleines – secteur`, liste paginée, `ReportTile`, `CollectButton`. |
| `CollectorProfileSection` | 3 | Éboueur | Secteur, dernière demande de changement. |
| `AdminDashboardScreen` | 4 | Admin | Grille 2x2 + statistiques 7/30 jours. |
| `AdminCollectorsScreen` | 4 | Admin | Recherche debounce, filtres actif/inactif, formulaire création éboueur. |
| `AdminHouseholdsScreen` | 5 | Admin | Recherche debounce, tuiles, badges « n en attente », pagination infinie. |
| `AdminReportsScreen` | 5 | Admin | Filtres status + période, tuiles statuts. |
| `ProfileScreen` | 5 | Tous | Sections additionnelles par rôle, modification profil, change password, déconnexion. |

Composants communs (`core/widgets/`) : `LoadingView`, `EmptyView(message)`, `ErrorView(message, onRetry)`, `StatusChip(status)`.

### 8.2 Écrans principaux — web admin

Le panneau web (Breeze + Tabler) couvre : connexion, dashboard statistiques global, gestion des secteurs (CRUD), liste des utilisateurs, journal d'audit, demandes de changement de secteur. Interface entièrement Blade, responsive, thème Tabler.

---

## 9. Limites et perspectives

### 9.1 Ce qui n'est pas couvert par le MVP

| Point | Détail |
|---|---|
| **SérieBars non empilées** | `/api/admin/reports/series` renvoie trois colonnes distinctes (`pending`, `collected`, `cancelled`) mais le frontend ne les affiche pas empilées en barres. |
| **Notifications push non branchées** | Socle technique présent (model `DeviceToken`, route `POST /api/device-tokens`, trigger FCM si variables d'environnement configurées), mais aucun projet Firebase activé ni envoi réel implémenté. |
| **Design non finalisé** | Couleurs uniformes (vert), pas d'animations de démarrage, pas de thème sombre, palette limitée. |
| **Carte des zones d'intervention** | Les frontières GeoJSON des secteurs existent en base (`boundary` JSON) mais ne sont pas affichées sur les cartes mobiles (seules les marqueurs de ménages apparaissent). |
| **iOS non testé** | Seul Android (émulateur API 34 + Chrome) a été utilisé pour les tests. Paquets Flutter compatibles mais non validés. |
| **Carte des secteurs** | Les périmètres sont seedés (`database/data/sectors.geojson`) mais non visualisés côté client. |
| **Rechargement silencieux** | Certains écrans passent par `LoadState.loading` plein écran au lieu d'un loading partiel (ex. `sector_change_provider.dart`). |
| **Itinéraire routier vs vol d'oiseau** | La tournée `route` utilise le tracé OpenRouteService quand disponible, mais les distances (`distance_from_previous_m`, `total_m`) restent orthodromiques (Haversine), pas routières. |
| **Pas de notifications in-app** | Aucun endpoint `/notifications`, le mobile doit recharger manuellement les statuts. |
| **Authentification sociale** | Pas de Google / Facebook Login (hors scope MVP). |

### 9.2 Améliorations envisagées

1. Configurer un projet Firebase et activer les notifications push (FCM HTTP v1 déjà codé dans le service).
2. Afficher les polygones GeoJSON des secteurs sur les cartes Leaflet.
3. Empiler les barres dans la série quotidienne (pending + collected + cancelled en stacked bars).
4. Tests manuels sur émulateur iOS ou appareil physique.
5. Animations de transitions entre écrans et feedback visuel lors de la soumission.
6. Rechargement silencieux des providers pour éviter les pages blanches plein écran.
7. Ajouter des commentaires/textes explicatifs aux arrêts de la tournée (numéros de maison).
