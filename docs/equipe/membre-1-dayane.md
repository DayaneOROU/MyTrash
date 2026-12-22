# Membre 1 — Dayane : base, inscription, carte et itinéraire

> Lire d'abord `docs/CONTEXTE_FLUTTER.md`. Branche : `feature/base`, puis `feature/map`.
> Règles : `backend/` interdit à l'IA, commentaires minimum.

---

## 1. Base à pousser avant la distribution

| # | Livrable | Fichier |
|---|---|---|
| 1 | `AuthProvider.refreshUser()` (relit `/auth/me`, sans repasser par `loading`) | `providers/auth_provider.dart` |
| 2 | Enum `LoadState` | `core/state/load_state.dart` |
| 3 | `LoadingView`, `EmptyView`, `ErrorView`, `StatusChip` | `core/widgets/` |
| 4 | `currentPosition()` (permission, GPS, `null` si refus) | `core/location/device_location.dart` |
| 5 | `formatDateTime`, `formatDate` (`dd/MM/yyyy HH:mm`) | `core/utils/format.dart` |
| 6 | `pickLocation()` : version provisoire basée sur `currentPosition()` | `features/map/location_picker.dart` |
| 7 | Paquets dans `pubspec.yaml` : `geolocator`, `flutter_map`, `latlong2` | `pubspec.yaml` |
| 8 | Écrans vides aux noms imposés (voir contexte §8), chacun affichant son nom | `features/**` |
| 9 | Cadres d'onglets par rôle | `features/shell/` |
| 10 | `AuthGate` mis à jour | `main.dart` |

Puis message « base poussée » au groupe.

---

## 2. AuthGate et onglets

```text
AuthGate
├─ loading              → indicateur de chargement
├─ signedOut            → LoginScreen
├─ offline              → message + « Réessayer »
└─ signedIn
   ├─ user.mustChangePassword → ChangePasswordScreen(forced: true)
   ├─ household               → HouseholdShell
   ├─ collector               → CollectorShell
   └─ sectorAdmin             → AdminShell
```

| Cadre | Onglets (icône + libellé) | Écrans appelés |
|---|---|---|
| `HouseholdShell` | Accueil · Historique · Profil | `HouseholdHomeScreen` · `HouseholdHistoryScreen` · `ProfileScreen(extraSections: [HouseholdProfileSection()])` |
| `CollectorShell` | Tournée · Carte · Profil | `CollectorReportsScreen` · `CollectorMapScreen` · `ProfileScreen(extraSections: [CollectorProfileSection()])` |
| `AdminShell` | Tableau de bord · Éboueurs · Ménages · Signalements · Profil | `AdminDashboardScreen` · `AdminCollectorsScreen` · `AdminHouseholdsScreen` · `AdminReportsScreen` · `ProfileScreen()` |

Composant : `Scaffold` + `NavigationBar` + `IndexedStack` (l'état des onglets est conservé).

---

## 3. Écran : `LoginScreen` (existant, à finir)

```text
LoginScreen
├─ Titre
├─ Champ e-mail
├─ Champ mot de passe
├─ Message d'erreur (auth.error)
├─ Bouton « Se connecter » (désactivé si busy)
└─ Lien « Créer un compte » → RegisterScreen
```

Fichier : `features/auth/login_screen.dart`. Design à refaire d'après la maquette.

---

## 4. Écran : `RegisterScreen` (inscription du ménage)

**Fichiers** : `features/auth/register_screen.dart`, `features/auth/widgets/position_step.dart`.

```text
RegisterScreen (2 étapes)
├─ Étape 1 « Vos informations »
│  ├─ Nom
│  ├─ E-mail
│  ├─ Téléphone (facultatif)
│  ├─ Mot de passe + confirmation (règle : 8 caractères, lettres + chiffres)
│  └─ Repère d'adresse (facultatif)
└─ Étape 2 « Votre position »
   ├─ Explication : à quoi sert la position, qui la voit
   ├─ Bouton « Utiliser ma position » → currentPosition()
   ├─ Bouton « Placer sur la carte » → pickLocation()
   └─ Bouton « Créer mon compte »
```

| Action | Appel |
|---|---|
| Créer le compte | `AuthProvider.register(name, email, password, passwordConfirmation, latitude, longitude, phone?, addressNote?)` |
| Succès | Session ouverte automatiquement, `AuthGate` affiche l'accueil |

| Erreur | Affichage |
|---|---|
| 422 e-mail déjà utilisé | sous le champ e-mail |
| 422 `latitude` hors secteurs | message sous l'étape position, inviter à ajuster |
| 429 | message générique |

Écart avec le cahier des charges : **la position est obligatoire** (l'API la requiert) et **le secteur est déduit par le serveur** (aucun choix de secteur).

---

## 5. Carte et itinéraire

**Fichiers** : `features/map/collector_map_screen.dart`, `route_service.dart`, `route_provider.dart`, `location_picker.dart`, `widgets/`.

**Modèle à compléter** : `RouteResponse` reçoit `geometry` (liste de points `[latitude, longitude]`) et `mode` (`road` ou `approximate`).

```text
CollectorMapScreen
├─ FlutterMap (tuiles OpenStreetMap, identifiant d'application renseigné)
│  ├─ PolylineLayer          ← geometry (tracé sur les routes)
│  ├─ MarkerLayer
│  │  ├─ position de l'éboueur
│  │  └─ arrêts numérotés (steps[].step)
├─ Bande « Itinéraire approximatif » si mode == approximate
├─ Bouton « Recalculer »
└─ Liste des arrêts (bas de l'écran)
   └─ StopTile : numéro, household.name, distance, CollectButton
```

| Étape | Appel |
|---|---|
| Ouverture | `currentPosition()` puis `GET /collector/route?latitude=&longitude=` |
| Recalcul | bouton, et après chaque ramassage (`CollectButton.onCollected`) |
| Position envoyée | `POST /collector/location` à l'ouverture seulement |
| Aucun arrêt | `EmptyView('Rien à collecter')` |
| Permission refusée | message + invitation à l'activer, pas de plantage |

Ne **jamais** appeler la route à chaque mouvement GPS (quota).

`LocationPicker` (`pickLocation`) : carte avec repère déplaçable, bouton « Valider », renvoie `({latitude, longitude})?`. Utilisé par l'inscription et par le domicile du ménage.

Hors MVP (optionnel, en dernier) : carte de l'admin de secteur (`GET /admin/map`).

---

## 6. Après la distribution (seul Dayane)

| Tâche | Où |
|---|---|
| Route de modification du profil, puis branchement du bouton **Enregistrer** | `backend/` puis `ProfileService.update()` |
| Notifications push | backend + `device-tokens` |
| Mot de passe oublié | backend + écran |
| Intégration finale et revue de tous les lots | — |
