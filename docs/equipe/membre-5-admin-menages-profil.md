# Membre 5 — Admin de secteur (2/2) : ménages, signalements, profil

> Lire d'abord `docs/CONTEXTE_FLUTTER.md`. Branche : `feature/admin-reports-profile`.
> Dossiers de travail : `lib/features/admin/households/`, `lib/features/admin/reports/`, `lib/features/profile/`.
> Interdit : `backend/`. Commentaires : minimum.

---

## 1. Fichiers à créer

```text
features/
├── admin/
│   ├── households/
│   │   ├── admin_households_screen.dart   ← imposé
│   │   ├── household_detail_screen.dart
│   │   ├── households_service.dart
│   │   └── households_provider.dart
│   └── reports/
│       ├── admin_reports_screen.dart      ← imposé
│       ├── admin_reports_service.dart
│       └── admin_reports_provider.dart
└── profile/
    ├── profile_screen.dart                ← imposé
    ├── edit_profile_screen.dart
    ├── change_password_screen.dart        ← imposé
    └── profile_service.dart
```

---

## 2. Écran : ménages (`AdminHouseholdsScreen`)

```text
AdminHouseholdsScreen
├─ Champ de recherche (nom, e-mail, téléphone ; attendre 400 ms)
├─ RefreshIndicator
│  └─ ListView.builder
│     ├─ Tuile
│     │  ├─ name, phone
│     │  ├─ Pastille « Désactivé » si !isActive
│     │  └─ Badge « {pendingReportsCount} en attente » si > 0
│     └─ « Charger plus » si meta.hasNextPage
```

| Appel | Détail |
|---|---|
| `GET /admin/households?page=N&search=…` | `List<Household>` + `PageMeta` |

### `HouseholdDetailScreen` (lecture seule)

```text
HouseholdDetailScreen
├─ name, e-mail, téléphone
├─ Repère d'adresse (addressNote)
├─ Position : latitude, longitude (ou « Non définie » si !hasLocation)
├─ Secteur
├─ Nombre de signalements (reportsCount)
└─ Dernière connexion (lastLoginAt)
```

Appel : `GET /admin/households/{id}`. Aucune action de modification (l'API n'en offre pas). Erreur 404 : message, retour à la liste.

---

## 3. Écran : signalements (`AdminReportsScreen`)

```text
AdminReportsScreen
├─ Filtres
│  ├─ Pastilles : Tous · En attente · Ramassés · Annulés
│  └─ Bouton « Période » (showDateRangePicker) + croix pour effacer
├─ RefreshIndicator
│  └─ ListView.builder
│     ├─ Tuile
│     │  ├─ household.name, household.phone
│     │  ├─ StatusChip(status)
│     │  ├─ « Signalé le … » (reportedAt)
│     │  └─ « Ramassé le … par {collector.name} » si collectedAt
│     └─ « Charger plus » si meta.hasNextPage
```

| Appel | Paramètres |
|---|---|
| `GET /admin/reports` | `page`, `status` (`pending`, `collected`, `cancelled`), `from`, `to` au format `yyyy-MM-dd` |

Changer un filtre : recharger depuis la page 1. Modèle : `ReportAdminView`.

---

## 4. Profil commun (tous les rôles mobiles)

### `ProfileScreen`

Constructeur imposé : `ProfileScreen({super.key, this.extraSections = const []})`. Dayane y passe les blocs du ménage ou de l'éboueur.

```text
ProfileScreen
├─ En-tête : initiales, user.name, user.role.label
├─ Carte d'informations
│  ├─ E-mail
│  ├─ Téléphone (ou « Non renseigné »)
│  ├─ Rôle
│  └─ Secteur (user.sector.name)
├─ ...extraSections           ← blocs propres au rôle
├─ Bouton « Modifier mon profil »        → EditProfileScreen
├─ Bouton « Changer mon mot de passe »   → ChangePasswordScreen
└─ Bouton « Se déconnecter » (confirmation) → AuthProvider.logout()
```

Source des données : `context.watch<AuthProvider>().user`. Aucun appel réseau.

### `EditProfileScreen`

```text
EditProfileScreen
├─ Nom
├─ Téléphone
├─ Repère d'adresse   ← seulement si user.role == UserRole.household
└─ Bouton « Enregistrer »
```

L'API n'offre pas encore la modification du profil. Interface **complète**, branchement différé :

| Élément | Règle |
|---|---|
| `ProfileService.update({name, phone, addressNote})` | lève `UnimplementedError` |
| Bouton « Enregistrer » | attrape l'erreur et affiche « Bientôt disponible » |
| Appel réseau | aucun, ne pas inventer de route |

Dayane branchera `update()` quand la route existera.

### `ChangePasswordScreen`

Constructeur imposé : `ChangePasswordScreen({super.key, this.forced = false})`.

```text
ChangePasswordScreen
├─ Si forced : bandeau « Vous devez choisir un nouveau mot de passe »
├─ Mot de passe actuel
├─ Nouveau mot de passe
├─ Confirmation
├─ Règle affichée : 8 caractères minimum, lettres et chiffres, différent de l'actuel
├─ Message d'erreur (auth.error)
├─ Bouton « Enregistrer » (désactivé si busy)
└─ Si forced : bouton « Se déconnecter » ; retour système bloqué (PopScope)
```

| Action | Appel |
|---|---|
| Enregistrer | `AuthProvider.changePassword(current, password, confirmation)` |
| Succès, mode normal | retour au profil + message « Mot de passe mis à jour » |
| Succès, mode `forced` | rien à faire : `AuthGate` affiche l'accueil du rôle |
| Échec | afficher `auth.error` (le test se fait sur `auth.error == null` après l'`await`) |

Le serveur déconnecte les autres appareils lors du changement : ne pas s'en préoccuper.

---

## 5. Modèles utilisés

| Écran | Modèle | Champs utiles |
|---|---|---|
| Ménages | `Household` | `name`, `phone`, `isActive`, `pendingReportsCount`, `hasLocation`, `reportsCount`, `lastLoginAt` |
| Signalements | `ReportAdminView` | `status`, `household`, `collector`, `reportedAt`, `collectedAt` |
| Profil | `User` | `name`, `email`, `phone`, `role`, `sector`, `addressNote` |

---

## 6. Terminé quand

- [ ] Un admin de secteur ne voit que les ménages et signalements de son secteur.
- [ ] Le filtre « Ramassés » n'affiche que des signalements ramassés.
- [ ] Le profil fonctionne avec les trois rôles (aucun bloc spécifique ne plante s'il est absent).
- [ ] Un compte à mot de passe provisoire ne peut pas quitter `ChangePasswordScreen(forced: true)` sans changer son mot de passe ou se déconnecter.
- [ ] Chaque écran a ses états : chargement, vide, erreur ; `flutter analyze` sans alerte.
