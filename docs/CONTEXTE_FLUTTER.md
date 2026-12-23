# Contexte technique Flutter — MyTrash

> Document de référence pour les IA de l'équipe. À donner **en entier** avant chaque demande, avec le document du membre (`docs/equipe/membre-N-*.md`) et, si possible, une capture d'écran de référence.

---

## 1. Règles absolues

| Règle | Détail |
|---|---|
| **Dossier `backend/`** | **Interdit** : ne jamais lire pour modifier, créer, renommer ou supprimer quoi que ce soit dedans. |
| **Fichiers partagés** | Ne pas modifier sans accord de Dayane : `lib/main.dart`, `lib/core/`, `lib/models/`, `lib/providers/auth_provider.dart`, `lib/services/auth_service.dart`, `pubspec.yaml`. |
| **Périmètre** | Écrire uniquement dans le dossier du lot (`lib/features/<lot>/`). |
| **Commentaires** | **Le moins possible.** Aucun commentaire qui répète le code. Un « pourquoi » non évident : une ligne maximum. Dans le doute, aucun. |
| **Code livré** | Fichiers complets (jamais d'extraits partiels), imports relatifs, `flutter analyze` sans alerte. |
| **Langue de l'interface** | Français. |
| **API** | N'utiliser que les endpoints listés en §6. Ne jamais inventer une route ni un champ. |
| **Visuel** | Suivre la capture jointe pour l'apparence ; suivre ce contexte et le document du membre pour la structure et les données. Couleurs et styles via `Theme.of(context)`, aucune couleur en dur. |
| **Git** | Une branche `feature/<lot>`, jamais de travail direct sur `main`. |

---

## 2. Structure du projet

```text
mobile/lib/
├── main.dart                 ← MultiProvider + AuthGate (Dayane)
├── core/
│   ├── config/api_config.dart        ← ApiConfig.baseUrl (se termine par /api)
│   ├── network/                      ← api_client, api_exception, token_storage
│   ├── theme/app_theme.dart          ← thème vert
│   ├── state/load_state.dart         ← enum LoadState {loading, ready, error}
│   ├── widgets/                      ← LoadingView, EmptyView, ErrorView, StatusChip
│   ├── location/device_location.dart ← currentPosition()
│   └── utils/format.dart             ← formatDateTime(), formatDate()
├── models/                   ← 36 fichiers, lecture seule pour l'équipe
├── providers/auth_provider.dart
├── services/auth_service.dart
└── features/
    ├── auth/        ← Dayane (connexion, inscription)
    ├── shell/       ← Dayane (onglets par rôle)
    ├── map/         ← Dayane (carte, itinéraire, sélecteur de position)
    ├── household/   ← Membre 2
    ├── collector/   ← Membre 3
    ├── admin/
    │   ├── dashboard/    ← Membre 4
    │   ├── collectors/   ← Membre 4
    │   ├── households/   ← Membre 5
    │   └── reports/      ← Membre 5
    └── profile/     ← Membre 5 (tous les rôles)
```

Dans chaque dossier de lot :

```text
<lot>/
├── <nom>_screen.dart       ← écrans
├── <nom>_service.dart      ← appels API
├── <nom>_provider.dart     ← état (ChangeNotifier)
└── widgets/                ← composants réutilisables du lot
```

Imports UI : reprendre exactement ceux de `features/auth/login_screen.dart` (`package:material_ui/material_ui.dart`, `package:provider/provider.dart`).

---

## 3. Réseau

### `ApiClient` (`core/network/api_client.dart`)

| Méthode | Signature |
|---|---|
| GET | `get(String path, {Map<String, dynamic>? query})` |
| POST | `post(String path, {Object? data})` |
| PUT | `put(String path, {Object? data})` |
| PATCH | `patch(String path, {Object? data})` |
| DELETE | `delete(String path)` |

- Chemins **sans** `/api` : `'/household/status'`.
- Le jeton `Bearer` est ajouté automatiquement.
- Chaque méthode renvoie le **corps HTTP complet** (`dynamic`), pas la clé `data`.
- Un **401** déconnecte automatiquement l'utilisateur : ne jamais le gérer dans un écran.
- Récupération : `context.read<ApiClient>()`.

### `ApiException`

| Membre | Usage |
|---|---|
| `message` | texte français prêt à afficher |
| `statusCode` | `int?` (null = réseau injoignable) |
| `fieldErrors` | `Map<String, List<String>>` (erreurs 422 par champ) |
| `firstErrorFor('email')` | premier message d'un champ |
| `isForbidden`, `isValidation`, `isTooManyRequests`, `isUnauthorized` | tests rapides |

Toujours attraper `on ApiException` puis un `catch (_)` générique.

### Enveloppes de réponse

| Réponse | Où lire les données |
|---|---|
| Succès standard | `body['data']` (objet, liste ou `null`) |
| Liste paginée | `body['data']` (liste) + `PageMeta.fromJson(body['meta'])` |
| `/auth/login`, `/auth/register` | racine du corps |
| `/auth/me`, `/auth/change-password` | `body['user']` |
| 404 métier | `{"message": "...", "data": null}` |

Pagination : 15 éléments par page, paramètre `page` (à partir de 1).

---

## 4. Session

`AuthProvider` (`context.watch<AuthProvider>()` ou `read`) :

| Membre | Rôle |
|---|---|
| `status` | `AuthStatus.loading / signedOut / signedIn / offline` |
| `user` | `User?` (nom, e-mail, téléphone, `role`, `sector`, `latitude`, `longitude`, `addressNote`, `mustChangePassword`) |
| `error` | dernier message d'erreur |
| `busy` | opération en cours |
| `login(email, password)` | connexion |
| `register({...})` | inscription ménage |
| `changePassword(current, password, confirmation)` | met à jour `user` |
| `refreshUser()` | relit le profil (après un changement de domicile) |
| `logout()` | déconnexion |

Le **super admin** n'a aucun écran mobile : il est refusé à la connexion.
`user.role` : `UserRole.household`, `collector`, `sectorAdmin`, `superAdmin` (`.label` en français).

---

## 5. Modèles (`lib/models/`, lecture seule)

Tous : champs `final`, `fromJson(Map<String, dynamic>)`, aucun `toJson` (sauf géométrie). Un champ manquant lève `ModelFormatException`.

| Modèle | Reçu de | Notes |
|---|---|---|
| `User` | auth | `isAdmin` |
| `SectorRef` | imbriqué | `id`, `name`, `code` |
| `CurrentSector` | `GET /sector` | avec `boundary` |
| `Report` | vue **ménage** | `status`, `reportedAt`, `collectedAt`, `collector`, `isCancellable` |
| `ReportCollectorView` | vue **éboueur** | `household` (nom, tél.), `distanceM`, `createdAt`, pas de statut |
| `ReportAdminView` | vue **admin** | `status`, `household`, `collector`, `isPending` |
| `CollectResult` | ramassage | `id`, `status`, `collectedAt`, `collectedBy` |
| `HouseholdLocationResponse` | changement de domicile | `latitude`, `longitude`, `sector` |
| `Household` | admin | `pendingReportsCount`, `hasLocation`, détail : `reportsCount`, `lastLoginAt` |
| `RouteResponse`, `RouteStart`, `RouteStep` | itinéraire | `geometry` et `mode` ajoutés par Dayane |
| `MapMarker`, `MapMarkerColor` | cartes | `color` vert/rouge, `hasPendingReport` |
| `CollectorLocationResponse` | position de l'éboueur | |
| `SectorChangeRequest`, `ChangeRequestStatus` | demandes de secteur | `isPending`, `decisionNote` |
| `AdminUser` | admin, comptes | `role`, `isActive`, `mustChangePassword` |
| `TemporaryPasswordResponse` | création / réinitialisation | lit `body['data']`, contient `temporaryPassword` |
| `AdminStats`, `DailyReportPoint` | tableau de bord | |
| `PageMeta` | pagination | `hasNextPage` |
| `ReportStatus` | statuts | `pending` / `collected` / `cancelled`, `.label` |
| `ValidationError` | erreurs 422 | utilisé par le client réseau |

Utilitaires de lecture : `models/json_utils.dart`. Si un modèle manque un champ, **demander à Dayane** au lieu de le modifier.

---

## 6. Endpoints disponibles

Tous exigent un jeton. Les chemins sont à passer à `ApiClient` sans `/api`.

### Tous rôles

| Méthode | Chemin | Corps / paramètres | Réponse |
|---|---|---|---|
| GET | `/auth/me` | — | `body['user']` |
| PATCH | `/auth/me` | `name?`, `phone?`, `address_note?` (optionnels, `phone`/`address_note` nullables) | `body['user']` + `message` |
| POST | `/auth/change-password` | `current_password`, `password`, `password_confirmation` | `body['user']` |
| POST | `/auth/forgot-password` | `email` (public, limité) | `message` neutre (code à 6 chiffres, 15 min) |
| POST | `/auth/reset-password` | `email`, `code` (6 chiffres), `password`, `password_confirmation` (public, limité) | `message` |
| POST | `/auth/logout` | — | 204 |
| GET | `/sector` | — | `CurrentSector?` |

Mot de passe : 8 caractères minimum, lettres et chiffres, différent de l'actuel.

### Ménage

| Méthode | Chemin | Corps / paramètres | Réponse | Erreurs |
|---|---|---|---|---|
| GET | `/household/status` | — | `Report?` | |
| POST | `/household/reports` | aucun | `Report` (201) | 409 déjà en attente · 422 position |
| GET | `/household/reports` | `page` | `List<Report>` + `PageMeta` | |
| GET | `/household/reports/{id}` | — | `Report` | 404 |
| PATCH | `/household/reports/{id}/cancel` | — | `Report` | 409 pas en attente · 404 |
| PATCH | `/household/location` | `latitude`, `longitude` | `HouseholdLocationResponse` | 422 hors secteur · 422 signalement en attente |

### Éboueur

| Méthode | Chemin | Corps / paramètres | Réponse | Erreurs |
|---|---|---|---|---|
| GET | `/collector/reports` | `page`, `latitude`, `longitude` (les deux, optionnels : active le tri par distance) | `List<ReportCollectorView>` + `PageMeta` | 422 sans secteur |
| POST | `/collector/reports/{id}/collect` | aucun | `CollectResult` | 404 hors secteur · 409 déjà traité |
| GET | `/collector/route` | `latitude`, `longitude` (obligatoires) | `RouteResponse` | 422 |
| POST | `/collector/location` | `latitude`, `longitude` | `CollectorLocationResponse` | |
| GET | `/collector/sectors` | — | `List<SectorRef>` (sans son secteur) | |
| GET | `/collector/sector-change-requests` | `page` | `List<SectorChangeRequest>` + `PageMeta` | |
| POST | `/collector/sector-change-requests` | `to_sector_id`, `reason?` (500 max) | `SectorChangeRequest` (201) | 409 demande en attente · 422 même secteur |
| GET | `/collector/map` | — | `List<MapMarker>` (non paginé) | |

### Admin de secteur

| Méthode | Chemin | Corps / paramètres | Réponse |
|---|---|---|---|
| GET | `/admin/stats` | — | `AdminStats` |
| GET | `/admin/reports/series` | `days` = 7 ou 30 | `List<DailyReportPoint>` |
| GET | `/admin/reports` | `page`, `status?`, `from?`, `to?` (`yyyy-MM-dd`) | `List<ReportAdminView>` + `PageMeta` |
| GET | `/admin/households` | `page`, `search?` | `List<Household>` + `PageMeta` |
| GET | `/admin/households/{id}` | — | `Household` (avec `reportsCount`, `lastLoginAt`) |
| GET | `/admin/users` | `page`, `role=collector`, `is_active?`, `search?` | `List<AdminUser>` + `PageMeta` |
| POST | `/admin/users` | `name`, `email`, `phone?`, `role='collector'` | `TemporaryPasswordResponse` (201) |
| GET | `/admin/users/{id}` | — | `AdminUser` |
| PUT | `/admin/users/{id}` | `name?`, `phone?` | `AdminUser` |
| PATCH | `/admin/users/{id}/activate` | — | `AdminUser` |
| PATCH | `/admin/users/{id}/deactivate` | — | `AdminUser` |
| DELETE | `/admin/users/{id}` | — | `data` = null |
| POST | `/admin/users/{id}/reset-password` | — | `TemporaryPasswordResponse` |
| GET | `/admin/map` | — | `List<MapMarker>` |

Le secteur de l'admin est appliqué automatiquement par le serveur. Compte hors périmètre : 403 ou 404.

---

## 7. Modèles de code à reproduire

**Service**

```dart
class HouseholdService {
  HouseholdService(this._api);
  final ApiClient _api;

  Future<Report?> status() async {
    final body = await _api.get('/household/status') as Map<String, dynamic>;
    final data = body['data'];
    return data == null ? null : Report.fromJson(data as Map<String, dynamic>);
  }

  Future<({List<Report> items, PageMeta meta})> history(int page) async {
    final body = await _api.get('/household/reports', query: {'page': page})
        as Map<String, dynamic>;
    return (
      items: (body['data'] as List)
          .map((e) => Report.fromJson(e as Map<String, dynamic>))
          .toList(),
      meta: PageMeta.fromJson(body['meta'] as Map<String, dynamic>),
    );
  }
}
```

**État**

```dart
class HouseholdHomeProvider extends ChangeNotifier {
  HouseholdHomeProvider(this._service);
  final HouseholdService _service;

  LoadState state = LoadState.loading;
  Report? pending;
  String? error;

  Future<void> load() async {
    state = LoadState.loading;
    notifyListeners();
    try {
      pending = await _service.status();
      state = LoadState.ready;
    } on ApiException catch (e) {
      error = e.message;
      state = LoadState.error;
    } catch (_) {
      error = 'Une erreur inattendue est survenue.';
      state = LoadState.error;
    }
    notifyListeners();
  }
}
```

**Écran d'entrée** : le provider est créé localement, sans toucher à `main.dart`.

```dart
class HouseholdHomeScreen extends StatelessWidget {
  const HouseholdHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => HouseholdHomeProvider(
        HouseholdService(context.read<ApiClient>()),
      )..load(),
      child: const _HouseholdHomeView(),
    );
  }
}
```

**Règles d'écran**

- Trois états sur tout écran qui charge : chargement (`LoadingView`), liste vide (`EmptyView('message')`), erreur (`ErrorView(message, onRetry: ...)`).
- Bouton désactivé pendant une requête (aucun double appui).
- Action destructive ou irréversible : boîte de confirmation.
- Message d'erreur = `ApiException.message`, ou `firstErrorFor(champ)` sous un champ de formulaire.
- Listes : `RefreshIndicator` + bouton « Charger plus » tant que `meta.hasNextPage`.

---

## 8. Éléments communs fournis par Dayane

| Élément | Fichier |
|---|---|
| `LoadState` | `core/state/load_state.dart` |
| `LoadingView()`, `EmptyView(message)`, `ErrorView(message, onRetry: ...)`, `StatusChip(status)` | `core/widgets/` |
| `currentPosition()` → `({double latitude, double longitude})?` (null si refusé) | `core/location/device_location.dart` |
| `pickLocation(context, {initial})` → même type, ouvre le sélecteur de position | `features/map/location_picker.dart` |
| `formatDateTime(DateTime?)`, `formatDate(DateTime?)` | `core/utils/format.dart` |
| `AuthProvider.refreshUser()` | `providers/auth_provider.dart` |
| Onglets par rôle : `HouseholdShell`, `CollectorShell`, `AdminShell` | `features/shell/` |

### Points d'entrée imposés (noms exacts, appelés par les onglets)

| Lot | Classe | Fichier |
|---|---|---|
| Ménage | `HouseholdHomeScreen` | `features/household/household_home_screen.dart` |
| Ménage | `HouseholdHistoryScreen` | `features/household/household_history_screen.dart` |
| Ménage | `HouseholdProfileSection` | `features/household/widgets/household_profile_section.dart` |
| Éboueur | `CollectorReportsScreen` | `features/collector/collector_reports_screen.dart` |
| Éboueur | `CollectorProfileSection` | `features/collector/widgets/collector_profile_section.dart` |
| Éboueur | `CollectButton` | `features/collector/widgets/collect_button.dart` |
| Admin | `AdminDashboardScreen` | `features/admin/dashboard/admin_dashboard_screen.dart` |
| Admin | `AdminCollectorsScreen` | `features/admin/collectors/admin_collectors_screen.dart` |
| Admin | `AdminHouseholdsScreen` | `features/admin/households/admin_households_screen.dart` |
| Admin | `AdminReportsScreen` | `features/admin/reports/admin_reports_screen.dart` |
| Profil | `ProfileScreen({List<Widget> extraSections})` | `features/profile/profile_screen.dart` |
| Profil | `ChangePasswordScreen({bool forced})` | `features/profile/change_password_screen.dart` |

Dayane crée ces fichiers vides au départ ; chaque membre les remplit **sans changer nom, classe ni constructeur**.

---

## 9. Ce que l'API ne fournit pas (ne rien inventer)

| Manque | Conséquence côté écran |
|---|---|
| Modification du profil (nom, téléphone, repère) | Formulaire complet ; bouton **Enregistrer** → « Bientôt disponible » (voir `membre-5`) |
| Notifications push | Aucun écran |
| Mot de passe oublié | Aucun écran |
| Demandes de changement de secteur vues par l'admin de secteur | Aucun écran |
| Lecture de la position en direct d'un éboueur | Aucun affichage |
| Photos, commentaires, type de déchet sur un signalement | Ne pas les prévoir |
| Création ou modification d'un ménage par un admin | Lecture seule |
| Liste des secteurs côté ménage | Le secteur du ménage est déduit de sa position par le serveur |
