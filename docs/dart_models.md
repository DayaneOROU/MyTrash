# Rapport — modèles Dart de l'application Flutter MyTrash

> Établi par lecture directe de `mobile/lib/models/` (36 fichiers), sans modification du code.
> Chemins relatifs à la racine du projet. Dart SDK `^3.14.2` (`mobile/pubspec.yaml`).

## Périmètre exact

`mobile/lib/models/` contient **36 fichiers** :

- **30 classes** de modèle (dont 2 exceptions utilitaires dans `json_utils.dart`) ;
- **5 enums** ;
- **1 fichier utilitaire** `mobile/lib/models/json_utils.dart` (aucun modèle métier) :
  `ModelFormatException`, `UnknownEnumValueException`, `asJsonObject()` et les 14 fonctions
  `readString`, `readStringOrNull`, `readDouble`, `readDoubleOrNull`, `readInt`, `readIntOrNull`,
  `readBool`, `readDateTime`, `readDateTimeOrNull`, `readObject`, `readObjectOrNull`, `readList`,
  `readListOrNull`, `readJsonMapOrNull` (+ internes `_toDouble`, `_toInt`).

Conventions générales constatées :

- Tous les champs sont `final` ; constructeurs `const` **nommés** (`{required …}`) sauf
  `GeoPosition.fromJson` qui prend `Object?` (position GeoJSON brute).
- **Aucun** `copyWith`, **aucun** `operator ==`, **aucun** `hashCode` (vérifié : 0 occurrence
  dans `mobile/lib/models/`).
- `toJson` présent **uniquement** dans `GeoPosition` (`List<double> toJson()`) et
  `SectorBoundary` (`Map<String, dynamic> toJson()`).
- Chaque modèle implémente `toString()` (sauf `ValidationError`… qui l'implémente aussi) ;
  aucun ne sérialise de secret (`TemporaryPasswordResponse.toString()` masque le mot de passe).
- Parsing défensif : toute clé manquante ou de mauvais type lève `ModelFormatException` ;
  toute valeur d'enum inconnue lève `UnknownEnumValueException`.

---

## 1. Tableau récapitulatif

| Classe | Fichier | Champs | Enums utilisés | Relations vers d'autres modèles |
|---|---|---|---|---|
| `AuthResponse` | `mobile/lib/models/auth_response.dart` | 4 | — | `User` (1..1) |
| `RegisterResponse` | `mobile/lib/models/register_response.dart` | 3 | — | `User` (1..1) |
| `User` | `mobile/lib/models/user.dart` | 12 | `UserRole` | `SectorRef` (0..1) |
| `UserRole` *(enum)* | `mobile/lib/models/user_role.dart` | 1 (`apiValue`) | — | — |
| `ValidationError` | `mobile/lib/models/validation_error.dart` | 2 | — | — |
| `SectorRef` | `mobile/lib/models/sector_ref.dart` | 3 | — | — |
| `CurrentSector` | `mobile/lib/models/current_sector.dart` | 4 | — | `SectorBoundary` (0..1) |
| `Sector` | `mobile/lib/models/sector.dart` | 8 | — | `SectorBoundary` (0..1) |
| `SectorBoundary` | `mobile/lib/models/sector_boundary.dart` | 2 | — | `GeoPosition` (1..n par anneau) |
| `GeoPosition` | `mobile/lib/models/geo_position.dart` | 2 | — | — |
| `Report` | `mobile/lib/models/report.dart` | 8 | `ReportStatus` | `SectorRef` (0..1), `CollectorRef` (0..1) |
| `ReportStatus` *(enum)* | `mobile/lib/models/report_status.dart` | 1 (`apiValue`) | — | — |
| `ReportCollectorView` | `mobile/lib/models/report_collector_view.dart` | 6 | — | `HouseholdContact` (0..1) |
| `ReportAdminView` | `mobile/lib/models/report_admin_view.dart` | 9 | `ReportStatus` | `HouseholdSummary` (0..1), `SectorRef` (0..1), `CollectorRef` (0..1) |
| `CollectResult` | `mobile/lib/models/collect_result.dart` | 4 | `ReportStatus` | — |
| `Household` | `mobile/lib/models/household.dart` | 13 | — | `SectorRef` (0..1) |
| `HouseholdContact` | `mobile/lib/models/household_contact.dart` | 2 | — | — |
| `HouseholdSummary` | `mobile/lib/models/household_summary.dart` | 4 | — | — |
| `HouseholdLocationResponse` | `mobile/lib/models/household_location_response.dart` | 3 | — | `SectorRef` (0..1) |
| `CollectorRef` | `mobile/lib/models/collector_ref.dart` | 2 | — | — |
| `RouteResponse` | `mobile/lib/models/route_response.dart` | 4 | — | `RouteStart` (1..1), `List<RouteStep>` (0..n) |
| `RouteStart` | `mobile/lib/models/route_start.dart` | 2 | — | — |
| `RouteStep` | `mobile/lib/models/route_step.dart` | 7 | — | `HouseholdContact` (0..1) |
| `CollectorLocationResponse` | `mobile/lib/models/collector_location_response.dart` | 3 | — | — |
| `MapMarker` | `mobile/lib/models/map_marker.dart` | 7 | `MapMarkerColor` | `SectorRef` (0..1) |
| `MapMarkerColor` *(enum)* | `mobile/lib/models/map_marker_color.dart` | 1 (`apiValue`) | — | — |
| `AdminUser` | `mobile/lib/models/admin_user.dart` | 11 | `UserRole` | `SectorRef` (0..1) |
| `AdminStats` | `mobile/lib/models/admin_stats.dart` | 4 | — | — |
| `DailyReportPoint` | `mobile/lib/models/daily_report_point.dart` | 5 | — | — |
| `SectorChangeRequest` | `mobile/lib/models/sector_change_request.dart` | 9 | `ChangeRequestStatus` | `SectorRef` (0..1 ×2), `CollectorRef` (0..1) |
| `ChangeRequestStatus` *(enum)* | `mobile/lib/models/change_request_status.dart` | 1 (`apiValue`) | — | — |
| `PageMeta` | `mobile/lib/models/page_meta.dart` | 4 | — | — |
| `DeviceToken` | `mobile/lib/models/device_token.dart` | 3 | `DevicePlatform` | — |
| `DevicePlatform` *(enum)* | `mobile/lib/models/device_platform.dart` | 1 (`apiValue`) | — | — |
| `TemporaryPasswordResponse` | `mobile/lib/models/temporary_password_response.dart` | 2 | — | `AdminUser` (1..1) |

Total : **30 classes + 5 enums = 35 types** (plus `json_utils.dart`, non métier).

---

## 2. Fiches détaillées par modèle

### 2.1 `AuthResponse` — `mobile/lib/models/auth_response.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `token` | `String` | non | aucun |
| `tokenType` | `String` | non | aucun |
| `user` | `User` | non | aucun |
| `mustChangePassword` | `bool` | non | aucun |

- Constructeur : `const AuthResponse({required this.token, required this.tokenType, required this.user, required this.mustChangePassword})` — **4 requis, 0 optionnel**.
- `factory AuthResponse.fromJson(Map<String, dynamic> json)` — pas de `toJson`.
  Clés JSON lues : `token`, `token_type`, `user` (objet), `must_change_password`.
- Relations : `User` (1..1, obligatoire). Enums : aucun.
- Notes : modelise **la racine** du corps de `POST /api/auth/login` (pas l'objet `data`).
  `toString()` omet volontairement le jeton.

### 2.2 `RegisterResponse` — `mobile/lib/models/register_response.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `token` | `String` | non | aucun |
| `tokenType` | `String` | non | aucun |
| `user` | `User` | non | aucun |

- Constructeur : `const RegisterResponse({required this.token, required this.tokenType, required this.user})` — **3 requis**.
- `factory RegisterResponse.fromJson(Map<String, dynamic> json)` — clés : `token`, `token_type`, `user`.
- Relations : `User` (1..1). Enums : aucun.
- Notes : pas de champ `mustChangePassword` ; commentaire du fichier :
  « Contrairement à login, l'inscription n'envoie pas must_change_password à la racine. »

### 2.3 `User` — `mobile/lib/models/user.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `name` | `String` | non | aucun |
| `email` | `String` | non | aucun |
| `phone` | `String?` | oui | `null` |
| `role` | `UserRole` | non | aucun |
| `sector` | `SectorRef?` | oui | `null` |
| `latitude` | `double?` | oui | `null` |
| `longitude` | `double?` | oui | `null` |
| `addressNote` | `String?` | oui | `null` |
| `isActive` | `bool` | non | aucun |
| `mustChangePassword` | `bool` | non | aucun |
| `lastLoginAt` | `DateTime?` | oui | `null` |

- Constructeur : requis `id`, `name`, `email`, `role`, `isActive`, `mustChangePassword` ;
  optionnels `phone`, `sector`, `latitude`, `longitude`, `addressNote`, `lastLoginAt`.
- `factory User.fromJson(Map<String, dynamic> json)` — clés : `id`, `name`, `email`, `phone`,
  `role` (chaîne → `UserRole.fromApi`), `sector` (objet ou `null`, via `asJsonObject`),
  `latitude`, `longitude`, `address_note`, `is_active`, `must_change_password`, `last_login_at`.
- Relations : `SectorRef` (0..1). Enums : `UserRole`.
- Notes : getter calculé `bool get isAdmin => role == UserRole.superAdmin || role == UserRole.sectorAdmin;`
  `toString()` affiche `role.apiValue`. Aucun `toJson`, aucune égalité structurelle.

### 2.4 `UserRole` *(enum)* — `mobile/lib/models/user_role.dart`

Voir section 3.1. Champs : `apiValue` (`String`), getter calculé `label` (`String`).

### 2.5 `ValidationError` — `mobile/lib/models/validation_error.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `message` | `String` | non | aucun |
| `errors` | `Map<String, List<String>>?` | oui | `null` |

- Constructeur : `const ValidationError({required this.message, this.errors})` — **1 requis, 1 optionnel**.
- `factory ValidationError.fromJson(Map<String, dynamic> json)` — clés : `message` (chaîne
  obligatoire) et `errors` (objet facultatif) ; chaque valeur de `errors` doit être une `List`,
  sinon `ModelFormatException`.
- Relations : aucune. Enums : aucun.
- Notes : getter calculé `List<String> get allMessages` → `errors` aplati, ou `[message]` si
  `errors == null` ; commentaire du fichier : « Absent sur certains 422 métier levés par
  invalid(msg, [], 422). »

### 2.6 `SectorRef` — `mobile/lib/models/sector_ref.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `name` | `String` | non | aucun |
| `code` | `String` | non | aucun |

- Constructeur : `const SectorRef({required this.id, required this.name, required this.code})` — 3 requis.
- `factory SectorRef.fromJson(Map<String, dynamic> json)` — clés : `id`, `name`, `code`.
- Relations : aucune (modèle « réf » réutilisé par 7 autres modèles). Enums : aucun.
- Notes : pas de `boundary`, pas de `description` — volontairement pauvre (secteur imbriqué).

### 2.7 `CurrentSector` — `mobile/lib/models/current_sector.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `name` | `String` | non | aucun |
| `code` | `String` | non | aucun |
| `boundary` | `SectorBoundary?` | oui | `null` |

- Constructeur : `const CurrentSector({required this.id, required this.name, required this.code, this.boundary})`.
- `factory CurrentSector.fromJson(Map<String, dynamic> json)` — clés : `id`, `name`, `code`,
  `boundary` (objet GeoJSON ou `null`).
- Relations : `SectorBoundary` (0..1). Enums : aucun.
- Notes : commentaire du fichier « /api/sector ne renvoie que ces 4 champs : plus pauvre que
  Sector (API.md §9.11) ». Utilisé pour `GET /api/sector`.

### 2.8 `Sector` — `mobile/lib/models/sector.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `name` | `String` | non | aucun |
| `code` | `String` | non | aucun |
| `description` | `String?` | oui | `null` |
| `boundary` | `SectorBoundary?` | oui | `null` |
| `usersCount` | `int` | non | aucun |
| `reportsCount` | `int` | non | aucun |
| `createdAt` | `DateTime?` | oui | `null` |

- Constructeur : requis `id`, `name`, `code`, `usersCount`, `reportsCount` ; optionnels
  `description`, `boundary`, `createdAt`.
- `factory Sector.fromJson(Map<String, dynamic> json)` — clés : `id`, `name`, `code`,
  `description`, `boundary`, `users_count`, `reports_count`, `created_at`.
- Relations : `SectorBoundary` (0..1). Enums : aucun.
- Notes : **pas de `toJson`** — impossible de construire un corps `POST/PUT /api/admin/sectors`
  avec ce modèle (`users_count`/`reports_count` sont obligatoires alors que la requête ne les
  envoie pas).

### 2.9 `SectorBoundary` — `mobile/lib/models/sector_boundary.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `type` | `String` | non | aucun |
| `rings` | `List<List<GeoPosition>>` | non | aucun |

- Constructeur : `const SectorBoundary({required this.type, required this.rings})`.
- `factory SectorBoundary.fromJson(Map<String, dynamic> json)` — clés : `type`, `coordinates`
  (liste de listes de positions). Lecture manuelle (pas `readList` sur chaque anneau) avec
  `ModelFormatException` si un anneau n'est pas une `List`.
- `Map<String, dynamic> toJson()` → `{'type': type, 'coordinates': [[ [lng, lat], … ]]}`
  (via `GeoPosition.toJson()`).
- Relations : `GeoPosition` (n par anneau). Enums : aucun.
- Notes : commentaire « Le serveur normalise toujours en Polygon réduit à l'anneau extérieur. »
  `toString()` affiche le nombre d'anneaux et de sommets du premier anneau.

### 2.10 `GeoPosition` — `mobile/lib/models/geo_position.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `longitude` | `double` | non | aucun |
| `latitude` | `double` | non | aucun |

- Constructeur : `const GeoPosition({required this.longitude, required this.latitude})`.
- `factory GeoPosition.fromJson(Object? value)` — **signature différente** : prend directement
  la position GeoJSON `[longitude, latitude]` (pas un objet JSON). Accepte `num` ou `String`
  numérique ; sinon `ModelFormatException`.
- `List<double> toJson() => <double>[longitude, latitude];`
- Relations : aucune. Enums : aucun.
- Notes : ordre **longitude puis latitude** (GeoJSON / contraire de Leaflet) — commentaire du
  fichier. Méthode privée `_readCoordinate`.

### 2.11 `Report` — `mobile/lib/models/report.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `status` | `ReportStatus` | non | aucun |
| `latitude` | `double` | non | aucun |
| `longitude` | `double` | non | aucun |
| `sector` | `SectorRef?` | oui | `null` |
| `reportedAt` | `DateTime?` | oui | `null` |
| `collectedAt` | `DateTime?` | oui | `null` |
| `collector` | `CollectorRef?` | oui | `null` |

- Constructeur : requis `id`, `status`, `latitude`, `longitude` ; optionnels `sector`,
  `reportedAt`, `collectedAt`, `collector`.
- `factory Report.fromJson(Map<String, dynamic> json)` — clés : `id`, `status` (→
  `ReportStatus.fromApi`), `latitude`, `longitude`, `sector`, `reported_at`, `collected_at`,
  `collector`.
- Relations : `SectorRef` (0..1), `CollectorRef` (0..1). Enums : `ReportStatus`.
- Notes : getter calculé `bool get isCancellable => status == ReportStatus.pending;`.
  Vue **ménage** (`/api/household/reports*`).

### 2.12 `ReportStatus` *(enum)* — `mobile/lib/models/report_status.dart`

Voir section 3.2. Champs : `apiValue` (`String`), getter `label`.

### 2.13 `ReportCollectorView` — `mobile/lib/models/report_collector_view.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `household` | `HouseholdContact?` | oui | `null` |
| `latitude` | `double` | non | aucun |
| `longitude` | `double` | non | aucun |
| `distanceM` | `int?` | oui | `null` |
| `createdAt` | `DateTime?` | oui | `null` |

- Constructeur : requis `id`, `latitude`, `longitude` ; optionnels `household`, `distanceM`, `createdAt`.
- `factory ReportCollectorView.fromJson(Map<String, dynamic> json)` — clés : `id`, `household`,
  `latitude`, `longitude`, `distance_m`, `created_at`.
- Relations : `HouseholdContact` (0..1). Enums : aucun.
- Notes : getter `bool get hasDistance => distanceM != null;` ; commentaire du fichier :
  « L'API nomme ici created_at ce que la base appelle reported_at. »
  **Aucun champ `status`** (la liste éboueur ne contient que des signalements `pending`).

### 2.14 `ReportAdminView` — `mobile/lib/models/report_admin_view.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `status` | `ReportStatus` | non | aucun |
| `latitude` | `double` | non | aucun |
| `longitude` | `double` | non | aucun |
| `reportedAt` | `DateTime?` | oui | `null` |
| `collectedAt` | `DateTime?` | oui | `null` |
| `household` | `HouseholdSummary?` | oui | `null` |
| `sector` | `SectorRef?` | oui | `null` |
| `collector` | `CollectorRef?` | oui | `null` |

- Constructeur : requis `id`, `status`, `latitude`, `longitude` ; optionnels `reportedAt`,
  `collectedAt`, `household`, `sector`, `collector`.
- `factory ReportAdminView.fromJson(Map<String, dynamic> json)` — clés : `id`, `status`,
  `latitude`, `longitude`, `reported_at`, `collected_at`, `household`, `sector`, `collector`.
- Relations : `HouseholdSummary` (0..1), `SectorRef` (0..1), `CollectorRef` (0..1).
  Enums : `ReportStatus`.
- Notes : getter `bool get isPending => status == ReportStatus.pending;`.

### 2.15 `CollectResult` — `mobile/lib/models/collect_result.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `status` | `ReportStatus` | non | aucun |
| `collectedAt` | `DateTime?` | oui | `null` |
| `collectedBy` | `int` | non | aucun |

- Constructeur : `const CollectResult({required this.id, required this.status, required this.collectedBy, this.collectedAt})`.
- `factory CollectResult.fromJson(Map<String, dynamic> json)` — clés : `id`, `status`,
  `collected_at`, `collected_by`.
- Relations : aucune. Enums : `ReportStatus`.
- Notes : `status` est typé `ReportStatus` alors que l'API n'y renvoie que `collected`.

### 2.16 `Household` — `mobile/lib/models/household.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `name` | `String` | non | aucun |
| `email` | `String` | non | aucun |
| `phone` | `String?` | oui | `null` |
| `addressNote` | `String?` | oui | `null` |
| `latitude` | `double?` | oui | `null` |
| `longitude` | `double?` | oui | `null` |
| `isActive` | `bool` | non | aucun |
| `sector` | `SectorRef?` | oui | `null` |
| `pendingReportsCount` | `int` | non | aucun |
| `createdAt` | `DateTime?` | oui | `null` |
| `reportsCount` | `int?` | oui | `null` |
| `lastLoginAt` | `DateTime?` | oui | `null` |

- Constructeur : requis `id`, `name`, `email`, `isActive`, `pendingReportsCount` ; optionnels
  `phone`, `addressNote`, `latitude`, `longitude`, `sector`, `createdAt`, `reportsCount`, `lastLoginAt`.
- `factory Household.fromJson(Map<String, dynamic> json)` — clés : `id`, `name`, `email`,
  `phone`, `address_note`, `latitude`, `longitude`, `is_active`, `sector`,
  `pending_reports_count`, `created_at`, `reports_count`, `last_login_at`.
- Relations : `SectorRef` (0..1). Enums : aucun.
- Notes : getter `bool get hasLocation => latitude != null && longitude != null;` ;
  `reportsCount`/`lastLoginAt` ne sont renseignés que par la vue détail (commentaire du fichier).

### 2.17 `HouseholdContact` — `mobile/lib/models/household_contact.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `name` | `String` | non | aucun |
| `phone` | `String?` | oui | `null` |

- Constructeur : `const HouseholdContact({required this.name, this.phone})`.
- `factory HouseholdContact.fromJson(Map<String, dynamic> json)` — clés : `name`, `phone`.
- Relations : aucune. Enums : aucun.
- Notes : **pas d'`id`** — c'est exactement la forme `household` des vues éboueur
  (`ReportCollectorView`, `RouteStep`).

### 2.18 `HouseholdSummary` — `mobile/lib/models/household_summary.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `name` | `String` | non | aucun |
| `email` | `String` | non | aucun |
| `phone` | `String?` | oui | `null` |

- Constructeur : `const HouseholdSummary({required this.id, required this.name, required this.email, this.phone})`.
- `factory HouseholdSummary.fromJson(Map<String, dynamic> json)` — clés : `id`, `name`, `email`, `phone`.
- Relations : aucune. Enums : aucun.
- Notes : forme `household` de la vue admin (`ReportAdminView`).
### 2.19 `HouseholdLocationResponse` — `mobile/lib/models/household_location_response.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `latitude` | `double` | non | aucun |
| `longitude` | `double` | non | aucun |
| `sector` | `SectorRef?` | oui | `null` |

- Constructeur : `const HouseholdLocationResponse({required this.latitude, required this.longitude, this.sector})`.
- `factory HouseholdLocationResponse.fromJson(Map<String, dynamic> json)` — clés : `latitude`,
  `longitude`, `sector`.
- Relations : `SectorRef` (0..1). Enums : aucun. Notes : réponse de `PATCH /api/household/location`.

### 2.20 `CollectorRef` — `mobile/lib/models/collector_ref.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `name` | `String` | non | aucun |

- Constructeur : `const CollectorRef({required this.id, required this.name})`.
- `factory CollectorRef.fromJson(Map<String, dynamic> json)` — clés : `id`, `name`.
- Relations : aucune. Enums : aucun.
- Notes : réutilisé pour deux sémantiques différentes — `Report.collector` / `ReportAdminView.collector`
  (éboueur) **et** `SectorChangeRequest.decidedBy` (administrateur décideur) : même forme
  `{id, name}`, noms de type différents côté API (`API.md` §9.12 parle de « `CollectorRef`-like »).

### 2.21 `RouteResponse` — `mobile/lib/models/route_response.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `start` | `RouteStart` | non | aucun |
| `steps` | `List<RouteStep>` | non | aucun |
| `count` | `int` | non | aucun |
| `totalM` | `int` | non | aucun |

- Constructeur : `const RouteResponse({required this.start, required this.steps, required this.count, required this.totalM})`.
- `factory RouteResponse.fromJson(Map<String, dynamic> json)` — clés : `start` (objet),
  `steps` (liste d'objets), `count`, `total_m`.
- Relations : `RouteStart` (1..1), `List<RouteStep>` (0..n). Enums : aucun.
- Notes : getter `double get totalKm => totalM / 1000;`.
  **Ne lit ni `geometry` ni `mode`**, désormais renvoyés par l'API (voir section 5.1).

### 2.22 `RouteStart` — `mobile/lib/models/route_start.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `latitude` | `double` | non | aucun |
| `longitude` | `double` | non | aucun |

- Constructeur : `const RouteStart({required this.latitude, required this.longitude})`.
- `factory RouteStart.fromJson(Map<String, dynamic> json)` — clés : `latitude`, `longitude`.
- Relations : aucune. Enums : aucun. Notes : point de départ de la tournée (repris de la query).

### 2.23 `RouteStep` — `mobile/lib/models/route_step.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `step` | `int` | non | aucun |
| `id` | `int` | non | aucun |
| `household` | `HouseholdContact?` | oui | `null` |
| `latitude` | `double` | non | aucun |
| `longitude` | `double` | non | aucun |
| `distanceFromPreviousM` | `int` | non | aucun |
| `createdAt` | `DateTime?` | oui | `null` |

- Constructeur : requis `step`, `id`, `latitude`, `longitude`, `distanceFromPreviousM` ;
  optionnels `household`, `createdAt`.
- `factory RouteStep.fromJson(Map<String, dynamic> json)` — clés : `step`, `id`, `household`,
  `latitude`, `longitude`, `distance_from_previous_m`, `created_at`.
- Relations : `HouseholdContact` (0..1). Enums : aucun.
- Notes : `distanceFromPreviousM` est **non nullable et requis** alors que la distance est
  toujours calculée côté serveur (`round()` PHP → int).

### 2.24 `CollectorLocationResponse` — `mobile/lib/models/collector_location_response.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `latitude` | `double` | non | aucun |
| `longitude` | `double` | non | aucun |
| `expiresInMinutes` | `int` | non | aucun |

- Constructeur : `const CollectorLocationResponse({required this.latitude, required this.longitude, required this.expiresInMinutes})`.
- `factory CollectorLocationResponse.fromJson(Map<String, dynamic> json)` — clés : `latitude`,
  `longitude`, `expires_in_minutes`.
- Relations : aucune. Enums : aucun. Notes : réponse de `POST /api/collector/location`.

### 2.25 `MapMarker` — `mobile/lib/models/map_marker.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `name` | `String` | non | aucun |
| `latitude` | `double` | non | aucun |
| `longitude` | `double` | non | aucun |
| `sector` | `SectorRef?` | oui | `null` |
| `color` | `MapMarkerColor` | non | aucun |
| `hasPendingReport` | `bool` | non | aucun |

- Constructeur : requis `id`, `name`, `latitude`, `longitude`, `color`, `hasPendingReport` ;
  optionnel `sector`.
- `factory MapMarker.fromJson(Map<String, dynamic> json)` — clés : `id`, `name`, `latitude`,
  `longitude`, `sector`, `color` (→ `MapMarkerColor.fromApi`), `has_pending_report`.
- Relations : `SectorRef` (0..1). Enums : `MapMarkerColor`.
- Notes : getter `List<double> get latLng => <double>[latitude, longitude];` (ordre Leaflet).
  Commentaire du fichier : « Miroir de hasPendingReport, jamais incohérent côté serveur. »

### 2.26 `MapMarkerColor` *(enum)* — `mobile/lib/models/map_marker_color.dart`

Voir section 3.3. Aucun getter `label`.

### 2.27 `AdminUser` — `mobile/lib/models/admin_user.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `name` | `String` | non | aucun |
| `email` | `String` | non | aucun |
| `phone` | `String?` | oui | `null` |
| `role` | `UserRole` | non | aucun |
| `sector` | `SectorRef?` | oui | `null` |
| `isActive` | `bool` | non | aucun |
| `mustChangePassword` | `bool` | non | aucun |
| `createdBy` | `String?` | oui | `null` |
| `lastLoginAt` | `DateTime?` | oui | `null` |
| `createdAt` | `DateTime?` | oui | `null` |

- Constructeur : requis `id`, `name`, `email`, `role`, `isActive`, `mustChangePassword` ;
  optionnels `phone`, `sector`, `createdBy`, `lastLoginAt`, `createdAt`.
- `factory AdminUser.fromJson(Map<String, dynamic> json)` — clés : `id`, `name`, `email`,
  `phone`, `role`, `sector`, `is_active`, `must_change_password`, `created_by`,
  `last_login_at`, `created_at`.
- Relations : `SectorRef` (0..1). Enums : `UserRole`.
- Notes : `createdBy` est un **nom** (chaîne), pas un id — conforme à `API.md` §9.10.
  Aucun getter calculé (contrairement à `User`).

### 2.28 `AdminStats` — `mobile/lib/models/admin_stats.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `households` | `int` | non | aucun |
| `collectors` | `int` | non | aucun |
| `pendingReports` | `int` | non | aucun |
| `collectedToday` | `int` | non | aucun |

- Constructeur : `const AdminStats({required this.households, required this.collectors, required this.pendingReports, required this.collectedToday})`.
- `factory AdminStats.fromJson(Map<String, dynamic> json)` — clés : `households`, `collectors`,
  `pending_reports`, `collected_today`.
- Relations : aucune. Enums : aucun.
- Notes : **`by_sector` n'est pas modélisé** (présent pour un `super_admin`, voir section 5.2).
  Aucun modèle `BySector` n'existe dans `mobile/lib/models/`.

### 2.29 `DailyReportPoint` — `mobile/lib/models/daily_report_point.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `date` | `DateTime` | non | aucun |
| `pending` | `int` | non | aucun |
| `collected` | `int` | non | aucun |
| `cancelled` | `int` | non | aucun |
| `total` | `int` | non | aucun |

- Constructeur : `const DailyReportPoint({required this.date, required this.pending, required this.collected, required this.cancelled, required this.total})`.
- `factory DailyReportPoint.fromJson(Map<String, dynamic> json)` — clés : `date` (chaîne
  `Y-m-d` **exactement 10 caractères**, sinon `ModelFormatException`), `pending`, `collected`,
  `cancelled`, `total`.
- Relations : aucune. Enums : aucun.
- Notes : `date` est une `DateTime` (parsée par `readDateTime`), pas une chaîne ; `total` est lu
  tel quel (non recalculé).

### 2.30 `SectorChangeRequest` — `mobile/lib/models/sector_change_request.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `status` | `ChangeRequestStatus` | non | aucun |
| `fromSector` | `SectorRef?` | oui | `null` |
| `toSector` | `SectorRef?` | oui | `null` |
| `reason` | `String?` | oui | `null` |
| `decisionNote` | `String?` | oui | `null` |
| `decidedAt` | `DateTime?` | oui | `null` |
| `decidedBy` | `CollectorRef?` | oui | `null` |
| `createdAt` | `DateTime?` | oui | `null` |

- Constructeur : requis `id`, `status` ; optionnels `fromSector`, `toSector`, `reason`,
  `decisionNote`, `decidedAt`, `decidedBy`, `createdAt`.
- `factory SectorChangeRequest.fromJson(Map<String, dynamic> json)` — clés : `id`, `status`,
  `from_sector`, `to_sector`, `reason`, `decision_note`, `decided_at`, `decided_by`, `created_at`.
- Relations : `SectorRef` (0..1 ×2), `CollectorRef` (0..1). Enums : `ChangeRequestStatus`.
- Notes : getter `bool get isPending => status == ChangeRequestStatus.pending;`.
  **Un seul modèle pour les deux vues** ; le champ `user` de la vue admin (`API.md` §9.13)
  n'est pas lu (voir section 5.3).

### 2.31 `ChangeRequestStatus` *(enum)* — `mobile/lib/models/change_request_status.dart`

Voir section 3.4. Champs : `apiValue`, getter `label`.

### 2.32 `PageMeta` — `mobile/lib/models/page_meta.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `currentPage` | `int` | non | aucun |
| `perPage` | `int` | non | aucun |
| `lastPage` | `int` | non | aucun |
| `total` | `int` | non | aucun |

- Constructeur : `const PageMeta({required this.currentPage, required this.perPage, required this.lastPage, required this.total})`.
- `factory PageMeta.fromJson(Map<String, dynamic> json)` — clés : `current_page`, `per_page`,
  `last_page`, `total` (objet à passer est le bloc `meta`).
- Relations : aucune. Enums : aucun.
- Notes : getter `bool get hasNextPage => currentPage < lastPage;`.
  Aucune classe générique `Paged<T>` n'existe dans `mobile/lib/models/` : chaque appelant doit
  extraire `data` et `meta` lui-même (« absent du code »).

### 2.33 `DeviceToken` — `mobile/lib/models/device_token.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `id` | `int` | non | aucun |
| `platform` | `DevicePlatform` | non | aucun |
| `lastUsedAt` | `DateTime?` | oui | `null` |

- Constructeur : `const DeviceToken({required this.id, required this.platform, this.lastUsedAt})`.
- `factory DeviceToken.fromJson(Map<String, dynamic> json)` — clés : `id`, `platform`
  (→ `DevicePlatform.fromApi`), `last_used_at`.
- Relations : aucune. Enums : `DevicePlatform`.
- Notes : le champ `token` n'est jamais lu — cohérent avec l'API qui ne le renvoie pas.

### 2.34 `DevicePlatform` *(enum)* — `mobile/lib/models/device_platform.dart`

Voir section 3.5.

### 2.35 `TemporaryPasswordResponse` — `mobile/lib/models/temporary_password_response.dart`

| Champ | Type Dart exact | Nullable | Défaut |
|---|---|---|---|
| `user` | `AdminUser` | non | aucun |
| `temporaryPassword` | `String` | non | aucun |

- Constructeur : `const TemporaryPasswordResponse({required this.user, required this.temporaryPassword})`.
- `factory TemporaryPasswordResponse.fromJson(Map<String, dynamic> json)` — clés : `user` (objet),
  `temporary_password` (chaîne) ; **attend l'objet `data`**, pas la racine
  (`{"message": …, "data": {"user": …, "temporary_password": …}}`).
- Relations : `AdminUser` (1..1). Enums : aucun.
- Notes : `toString()` masque la valeur (`temporaryPassword: ***`).

---

## 3. Section « Enums Dart »

Tous les enums sont « enhanced » (champ `apiValue` + constructeur `const`) et exposent un
`static … fromApi(String value)` qui **lève `UnknownEnumValueException(<NomEnum>, value)`** si la
valeur est inconnue (`mobile/lib/models/json_utils.dart:10-20`).

### 3.1 `UserRole` — `mobile/lib/models/user_role.dart`

| Valeur Dart | `apiValue` | Libellé (`label`) |
|---|---|---|
| `UserRole.superAdmin` | `super_admin` | `Super administrateur` |
| `UserRole.sectorAdmin` | `sector_admin` | `Administrateur de secteur` |
| `UserRole.collector` | `collector` | `Éboueur` |
| `UserRole.household` | `household` | `Ménage` |

Parsing : `static UserRole fromApi(String value)` (boucle sur `values`, comparaison `apiValue`).
Getter calculé : `String get label` (switch exhaustif).

### 3.2 `ReportStatus` — `mobile/lib/models/report_status.dart`

| Valeur Dart | `apiValue` | Libellé (`label`) |
|---|---|---|
| `ReportStatus.pending` | `pending` | `En attente` |
| `ReportStatus.collected` | `collected` | `Ramassé` |
| `ReportStatus.cancelled` | `cancelled` | `Annulé` |

Parsing : `static ReportStatus fromApi(String value)`.

### 3.3 `MapMarkerColor` — `mobile/lib/models/map_marker_color.dart`

| Valeur Dart | `apiValue` |
|---|---|
| `MapMarkerColor.green` | `green` |
| `MapMarkerColor.red` | `red` |

Parsing : `static MapMarkerColor fromApi(String value)`. **Pas de `label`**, aucun getter
(pas de conversion couleur → `Color` dans le modèle).

### 3.4 `ChangeRequestStatus` — `mobile/lib/models/change_request_status.dart`

| Valeur Dart | `apiValue` | Libellé (`label`) |
|---|---|---|
| `ChangeRequestStatus.pending` | `pending` | `En attente` |
| `ChangeRequestStatus.approved` | `approved` | `Approuvée` |
| `ChangeRequestStatus.rejected` | `rejected` | `Refusée` |

Parsing : `static ChangeRequestStatus fromApi(String value)`.

### 3.5 `DevicePlatform` — `mobile/lib/models/device_platform.dart`

| Valeur Dart | `apiValue` |
|---|---|
| `DevicePlatform.android` | `android` |
| `DevicePlatform.ios` | `ios` |

Parsing : `static DevicePlatform fromApi(String value)`. Aucun getter `label`.

> Aucun enum n'utilise les `byName`/`values.byName` de Dart : la correspondance passe
> exclusivement par `fromApi(String)` sur `apiValue`.
---

## 4. Section « Correspondance JSON → Dart »

### 4.1 Rappel de l'enveloppe réelle

`mobile/lib/core/network/api_client.dart:52-59` renvoie **le corps HTTP complet**
(`return response.data;`), pas la clé `data`. Conséquences, vérifiées dans
`mobile/lib/services/auth_service.dart` :

| Réponse API | Corps | Objet à passer à `fromJson` |
|---|---|---|
| `POST /api/auth/login` | `{token, token_type, user, must_change_password}` (pas d'enveloppe `data`) | **la racine** → `AuthResponse.fromJson(body)` |
| `POST /api/auth/register` | `{token, token_type, user}` | **la racine** → `RegisterResponse.fromJson(body)` |
| `GET /api/auth/me` | `{user: {...}}` | `readObject<User>(body, 'user', User.fromJson)` |
| `POST /api/auth/change-password` | `{message, user}` | `readObject<User>(body, 'user', User.fromJson)` |
| Réponse 422 | `{message, errors}` | **la racine** → `ValidationError.fromJson(body)` |
| Toute réponse `{message, data}` | `data` = objet **ou** liste | `body['data']` (cast manuel ; aucune classe d'enveloppe dans le code) |
| Toute réponse paginée | `{message, data, meta}` | `body['data']` (liste) + `PageMeta.fromJson(body['meta'])` |

### 4.2 Exemples JSON → modèle, modèle par modèle

| Modèle Dart | JSON source (tel que renvoyé par l'API) | Chemin dans la réponse |
|---|---|---|
| `AuthResponse` | `{"token":"5\|YHLCKgMmYe97cwJ6VmNlWJ5fErXyaK44q1bTm5Dq7eda1912","token_type":"Bearer","user":{…},"must_change_password":false}` | racine de `POST /api/auth/login` |
| `RegisterResponse` | `{"token":"6\|Rk3m…","token_type":"Bearer","user":{…}}` | racine de `POST /api/auth/register` |
| `User` | `{"id":3,"name":"Éboueur Centre 1","email":"eboueur1@example.test","phone":null,"role":"collector","sector":{"id":1,"name":"Secteur Centre","code":"CTR-01"},"latitude":null,"longitude":null,"address_note":null,"is_active":true,"must_change_password":false,"last_login_at":"2026-12-17T21:56:54+01:00"}` | `data.user` (login/me/change-password) ou `user` (register) |
| `UserRole` | `"collector"` | champ `role` (chaîne) |
| `ValidationError` | `{"message":"La latitude doit être comprise entre -90 et 90. (and 1 more error)","errors":{"latitude":["La latitude doit être comprise entre -90 et 90."],"longitude":["La longitude doit être comprise entre -180 et 180."]}}` | racine d'un 422 |
| `SectorRef` | `{"id":1,"name":"Secteur Centre","code":"CTR-01"}` | `sector`, `from_sector`, `to_sector` |
| `CurrentSector` | `{"id":1,"name":"Fidjrossè","code":"FDJ-01","boundary":{"type":"Polygon","coordinates":[[[2.3534,6.3612],[2.3621,6.3618],[2.3625,6.3692],[2.3534,6.3612]]]}}` | `data` de `GET /api/sector` |
| `Sector` | `{"id":1,"name":"Fidjrossè","code":"FDJ-01","description":"Secteur ouest","boundary":{…},"users_count":34,"reports_count":98,"created_at":"2026-12-16T21:00:00+01:00"}` | élément de `data` de `GET /api/admin/sectors` |
| `SectorBoundary` | `{"type":"Polygon","coordinates":[[[2.3534,6.3612],[2.3621,6.3618],[2.3625,6.3692],[2.3534,6.3612]]]}` | champ `boundary` |
| `GeoPosition` | `[2.3534,6.3612]` | chaque sommet de `coordinates[i]` (**`[longitude, latitude]`**) |
| `Report` | `{"id":1,"status":"pending","latitude":6.3703,"longitude":2.3912,"sector":{"id":1,"name":"Secteur Centre","code":"CTR-01"},"reported_at":"2026-12-17T21:57:09+01:00","collected_at":null,"collector":null}` | élément de `data` de `/api/household/reports*` |
| `ReportStatus` | `"pending"` | champ `status` |
| `ReportCollectorView` | `{"id":1,"household":{"name":"Ménage Test 1","phone":null},"latitude":6.3703,"longitude":2.3912,"distance_m":105,"created_at":"2026-12-17T21:57:09+01:00"}` | élément de `data` de `GET /api/collector/reports` |
| `ReportAdminView` | `{"id":1,"status":"pending","latitude":6.3703,"longitude":2.3912,"reported_at":"2026-12-17T21:57:09+01:00","collected_at":null,"household":{"id":5,"name":"Ménage Test 1","email":"menage1@example.test","phone":null},"sector":{…},"collector":null}` | élément de `data` de `GET /api/admin/reports` |
| `CollectResult` | `{"id":1,"status":"collected","collected_at":"2026-12-21T10:14:02+01:00","collected_by":11}` | `data` de `POST /api/collector/reports/{id}/collect` |
| `Household` | `{"id":5,"name":"Ménage Test 1","email":"menage1@example.test","phone":null,"address_note":null,"latitude":6.3703,"longitude":2.3912,"is_active":true,"sector":{…},"pending_reports_count":0,"created_at":"2026-12-17T21:57:09+01:00","reports_count":12,"last_login_at":"2026-12-20T08:12:00+01:00"}` | élément de `data` de `GET /api/admin/households`, `data` de `…/{id}` (2 derniers champs) |
| `HouseholdContact` | `{"name":"Ménage Test 1","phone":null}` | `household` de `ReportCollectorView` / `RouteStep` |
| `HouseholdSummary` | `{"id":5,"name":"Ménage Test 1","email":"menage1@example.test","phone":null}` | `household` de `ReportAdminView` |
| `HouseholdLocationResponse` | `{"latitude":6.3703,"longitude":2.3912,"sector":{"id":1,"name":"Secteur Centre","code":"CTR-01"}}` | `data` de `PATCH /api/household/location` |
| `CollectorRef` | `{"id":11,"name":"Noëlla SOHOU"}` | `collector` d'un signalement, `decided_by` d'une demande |
| `RouteResponse` | `{"start":{"latitude":6.3670493,"longitude":2.3579094},"steps":[{…}],"count":15,"total_m":13556,"geometry":[[6.367066,2.357721],…],"mode":"road"}` | `data` de `GET /api/collector/route` (**valeurs réelles mesurées**) |
| `RouteStart` | `{"latitude":6.3670493,"longitude":2.3579094}` | `start` |
| `RouteStep` | `{"step":1,"id":7,"household":{"name":"Ménage Test 1","phone":"+229 01 97 00 00 01"},"latitude":6.3638527,"longitude":2.3769768,"distance_from_previous_m":522,"created_at":"2026-12-17T21:57:09+01:00"}` | élément de `steps` |
| `CollectorLocationResponse` | `{"latitude":6.3670493,"longitude":2.3579094,"expires_in_minutes":10}` | `data` de `POST /api/collector/location` |
| `MapMarker` | `{"id":5,"name":"Ménage Test 1","latitude":6.3703,"longitude":2.3912,"sector":{…},"color":"red","has_pending_report":true}` | élément de `data` de `GET /api/collector/map` / `/api/admin/map` (`data` **non paginé**) |
| `MapMarkerColor` | `"red"` | champ `color` |
| `AdminUser` | `{"id":11,"name":"Noëlla SOHOU","email":"eboueur.fidjrosse.01@example.test","phone":"+229 01 77 17 53 54","role":"collector","sector":{…},"is_active":true,"must_change_password":false,"created_by":"Dayane","last_login_at":"2026-12-20T08:12:00+01:00","created_at":"2026-12-16T21:00:00+01:00"}` | élément de `data` de `GET /api/admin/users` |
| `AdminStats` | `{"households":197,"collectors":34,"pending_reports":55,"collected_today":8,"by_sector":[…]}` | `data` de `GET /api/admin/stats` (`by_sector` **ignoré**) |
| `DailyReportPoint` | `{"date":"2026-12-21","pending":3,"collected":12,"cancelled":1,"total":16}` | élément de `data` de `GET /api/admin/reports/series` |
| `SectorChangeRequest` | `{"id":1,"status":"pending","from_sector":{…},"to_sector":{…},"reason":"Plus proche de chez moi","decision_note":null,"decided_at":null,"decided_by":null,"created_at":"2026-12-20T09:00:00+01:00"}` | élément de `data` de `/api/collector/sector-change-requests` |
| `ChangeRequestStatus` | `"approved"` | champ `status` |
| `PageMeta` | `{"current_page":1,"per_page":15,"last_page":3,"total":42}` | bloc `meta` d'une réponse paginée |
| `DeviceToken` | `{"id":1,"platform":"android","last_used_at":"2026-12-21T10:00:00+01:00"}` | `data` de `POST /api/device-tokens` |
| `DevicePlatform` | `"ios"` | champ `platform` |
| `TemporaryPasswordResponse` | `{"user":{…AdminUser…},"temporary_password":"aB3xY9pQ2mLk"}` | `data` de `POST /api/admin/users` et `…/reset-password` |

Exemple complet, réponse réelle de `GET /api/collector/route` (éboueur de Fidjrossè, 21 déc. 2026) :

```json
{
    "message": "Tournée calculée.",
    "data": {
        "start": { "latitude": 6.3670493, "longitude": 2.3579094 },
        "steps": [
            {
                "step": 1,
                "id": 7,
                "household": { "name": "Ménage Test 1", "phone": "+229 01 97 00 00 01" },
                "latitude": 6.3638527,
                "longitude": 2.3769768,
                "distance_from_previous_m": 522,
                "created_at": "2026-12-17T21:57:09+01:00"
            }
        ],
        "count": 15,
        "total_m": 13556,
        "geometry": [[6.367066, 2.357721], … ],
        "mode": "road"
    }
}
```

> Valeurs mesurées lors d'un appel réel le 21 déc. 2026 (`count`, `total_m`, premier point de
> `geometry`, `mode`) ; les champs tronqués (`…`) le sont pour la lisibilité, les noms de ménage
> sont illustratifs.

→ `RouteResponse.fromJson(body['data'])` lit `start`, `steps`, `count`, `total_m` ;
**`geometry` et `mode` sont ignorés** (voir 5.1).

---

## 5. Section « Incohérences »

Comparaison entre les modèles Dart (`mobile/lib/models/`) et les réponses documentées dans
`backend/docs/API.md` (§9) + le code des contrôleurs.

### 5.1 Champs présents dans l'API, absents du modèle Dart

| Modèle | Champ API manquant | Preuve |
|---|---|---|
| `RouteResponse` | **`geometry`** (`[double, double][]`) et **`mode`** (`"road"` / `"approximate"`) — documentés `API.md` §9.16 et renvoyés par `RouteController` | `mobile/lib/models/route_response.dart` (4 champs seulement) ; `backend/app/Http/Controllers/Api/Collector/RouteController.php` |
| `AdminStats` | **`by_sector`** (`BySector[]`, présent pour un `super_admin`) — `API.md` §9.18 et §9.19 | `mobile/lib/models/admin_stats.dart` (4 champs) ; aucun fichier `by_sector.dart` / `BySector` dans `mobile/lib/models/` (« absent du code ») |
| `SectorChangeRequest` | **`user`** (`{id, name, email}`, vue admin `API.md` §9.13) | `mobile/lib/models/sector_change_request.dart` (pas de champ `user`) ; `backend/app/Http/Controllers/Api/Admin/SectorChangeRequestController.php` (`serialize()` admin) |
| *(aucun modèle)* | **`AuditLogEntry`** (`API.md` §9.20 : `event`, `actor`, `actor_role`, `auditable_type`, `auditable_id`, `old_values`, `new_values`, `ip_address`, `user_agent`, `created_at`) | `GET /api/admin/audit-logs` : **aucun modèle Dart** (« absent du code ») |

Conséquence pratique : le mobile ne peut pas tracer l'itinéraire routier (ni savoir si le tracé
est `road` ou `approximate`), ni afficher le détail par secteur, ni la liste des demandes avec
l'éboueur demandeur, ni le journal d'audit.

### 5.2 Enveloppe JSON incohérente entre modèles

| Constat | Preuve |
|---|---|
| `AuthResponse`, `RegisterResponse`, `ValidationError` attendent **la racine** du corps ; tous les autres modèles attendent **l'objet `data`** | `mobile/lib/models/auth_response.dart:20-27`, `register_response.dart:18-24`, `validation_error.dart:11-33` vs `temporary_password_response.dart:14-19` (`{user, temporary_password}` = contenu de `data`) |
| `ApiClient` renvoie le corps complet (`return response.data;`), donc l'extraction de `data`/`meta` est à la charge de chaque appelant ; **aucune** classe d'enveloppe (`ApiEnvelope`, `Paged<T>`) n'existe dans `mobile/lib/models/` | `mobile/lib/core/network/api_client.dart:52-59` ; `grep` : aucun fichier de ce type |

### 5.3 Modèle unique pour deux formes d'API

| Constat | Preuve |
|---|---|
| `SectorChangeRequest` ne couvre que la vue éboueur (`API.md` §9.12) ; la vue admin (§9.13) ajoute `user` et n'a pas de classe Dart dédiée, alors que `API.md` prévient explicitement : « Les 3 formes de `Report` et les 2 formes de `SectorChangeRequest` sont différentes : ne pas réutiliser une seule classe Dart sans mapper explicitement les champs » | `mobile/lib/models/sector_change_request.dart` ; `backend/docs/API.md` §9.12-9.13 et note de fin de §9.25 |
| À l'inverse, `Report` / `ReportCollectorView` / `ReportAdminView` respectent bien cette consigne (3 classes distinctes) | `report.dart`, `report_collector_view.dart`, `report_admin_view.dart` |

### 5.4 Sémantique de types perfectible

| Constat | Preuve |
|---|---|
| `CollectorRef` sert à la fois pour un **éboueur** (`Report.collector`) et pour un **administrateur décideur** (`SectorChangeRequest.decidedBy`) : la forme `{id, name}` est identique, le nom du type est trompeur | `mobile/lib/models/collector_ref.dart` ; `sector_change_request.dart:45-48` |
| `CollectResult.status` est typé `ReportStatus` (enum à 3 valeurs) alors que l'API n'y renvoie que `collected` : sur-typage sans risque mais sans garde-fou | `mobile/lib/models/collect_result.dart:7,23` |
| `RouteStep.distanceFromPreviousM` est **non nullable et requis** : si l'API renvoyait `null`, le parsing lèverait `ModelFormatException` (l'API calcule toujours `round()` → entier) | `mobile/lib/models/route_step.dart:15,40` |
| `Sector` exige `users_count` et `reports_count` : impossible de parser la réponse de `GET /api/sector` (4 champs) avec `Sector`, d'où la classe séparée `CurrentSector` — deux modèles pour le même objet métier | `mobile/lib/models/sector.dart:43-44` vs `current_sector.dart` |
| Aucun modèle ne permet de **construire** une requête : seul `SectorBoundary.toJson()` existe, pas de `Sector.toJson()`, donc pas de modèle de corps pour `POST/PUT /api/admin/sectors` | `mobile/lib/models/` (`toJson` uniquement dans `geo_position.dart` et `sector_boundary.dart`) |

### 5.5 Robustesse du parsing

| Constat | Preuve |
|---|---|
| Tout enum inconnu lève `UnknownEnumValueException` (aucune valeur de repli) : l'ajout d'un statut côté serveur (ex. `pending_review`) casserait le parsing de toute la liste | `mobile/lib/models/json_utils.dart:10-20` + les 5 `fromApi` |
| `ValidationError.errors` est nullable — cohérent avec l'API (`invalid(msg, [], 422)` n'envoie pas `errors`) | `mobile/lib/models/validation_error.dart:7` ; `backend/app/Http/Controllers/Api/Concerns/ApiResponse.php` |
| `DailyReportPoint` impose une date de **exactement 10 caractères** (`Y-m-d`) : plus strict que l'API, qui envoie bien `toDateString()` | `mobile/lib/models/daily_report_point.dart:24-28` |
| Helpers jamais utilisés dans les modèles : `readObjectOrNull`, `readListOrNull`, `readJsonMapOrNull` (0 occurrence hors `json_utils.dart`) | `mobile/lib/models/json_utils.dart:160-199` |

### 5.6 Points de conformité vérifiés (pas d'écart)

- Nullabilité : chaque champ nullable de `API.md` §9 correspond à un type `?` en Dart
  (`phone`, `sector`, `latitude`, `longitude`, `address_note`, `last_login_at`, `collected_at`,
  `reported_at`, `distance_m`, `boundary`, `description`, `created_at`, `decision_note`,
  `decided_at`, `decided_by`, `user`, `household`, `collector`) — vérifié champ par champ.
- Clés JSON : **toutes** les clés lues par les modèles existent dans les réponses du backend
  (aucune faute de frappe ; `total_m`, `distance_m`, `distance_from_previous_m`,
  `pending_reports_count`, `expires_in_minutes`, `has_pending_report`, `temporary_password`,
  `token_type`, `must_change_password` sont exacts).
- `AdminUser.createdBy` est bien un `String?` (nom du créateur) et non un `int`
  — conforme à `API.md` §9.10 et à `UserController::serialize()` (`'created_by' => $user->creator?->name`).
- `RegisterResponse` n'exige pas `must_change_password` — conforme à `API.md` §9.3 qui marque ce
  champ comme **non envoyé** à l'inscription.
- `DeviceToken` n'expose pas `token` — conforme à `API.md` §9.14 (« Le champ `token` n'est jamais
  renvoyé »).
- `Household.reportsCount` / `lastLoginAt` sont nullables parce qu'absents de la vue liste
  (`API.md` §9.9 « détail uniquement »).
