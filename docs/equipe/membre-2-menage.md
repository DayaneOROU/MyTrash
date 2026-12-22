# Membre 2 — Ménage

> Lire d'abord `docs/CONTEXTE_FLUTTER.md`. Branche : `feature/household`.
> Dossier de travail : `lib/features/household/`. Interdit : `backend/`. Commentaires : minimum.

---

## 1. Fichiers à créer

```text
features/household/
├── household_service.dart
├── household_home_provider.dart
├── household_history_provider.dart
├── household_home_screen.dart          ← imposé
├── household_history_screen.dart       ← imposé
├── household_location_screen.dart
└── widgets/
    ├── report_button.dart
    ├── pending_card.dart
    ├── report_tile.dart
    └── household_profile_section.dart  ← imposé
```

`HouseholdService` regroupe les 6 appels ménage ci-dessous. Chaque écran crée son provider localement (voir contexte §7).

---

## 2. Écran : accueil (`HouseholdHomeScreen`)

```text
HouseholdHomeScreen
└─ RefreshIndicator
   └─ ListView
      ├─ « Bonjour {user.name} »
      ├─ Secteur : user.sector.name
      └─ Bloc d'état
         ├─ libre      → ReportButton « Poubelle pleine »
         ├─ en attente → PendingCard
         │               ├─ « Les éboueurs ont été prévenus »
         │               ├─ date : reportedAt
         │               └─ bouton « Annuler mon signalement »
         └─ sans position (user.latitude == null)
                       → message + bouton « Définir mon domicile »
                         → HouseholdLocationScreen
```

| Action | Appel | Résultat |
|---|---|---|
| Ouverture / tirer pour rafraîchir | `GET /household/status` | `Report?` : `null` = libre, sinon en attente |
| Appui sur « Poubelle pleine » | confirmation, puis `POST /household/reports` | succès : message + rechargement |
| Annuler | confirmation, puis `PATCH /household/reports/{id}/cancel` | rechargement |

| Erreur | Comportement |
|---|---|
| 409 déjà en attente | recharger l'état, afficher le message |
| 422 position | afficher le message + proposer « Définir mon domicile » |
| 409 annulation impossible | recharger, afficher le message |

États : chargement, erreur avec « Réessayer ». Bouton désactivé pendant la requête.

---

## 3. Écran : historique (`HouseholdHistoryScreen`)

```text
HouseholdHistoryScreen
└─ RefreshIndicator
   └─ ListView.builder
      ├─ ReportTile
      │  ├─ date : reportedAt
      │  ├─ StatusChip(status)
      │  └─ « Ramassé le … » si collectedAt (+ collector.name si présent)
      └─ « Charger plus » si meta.hasNextPage
```

| Appel | Détail |
|---|---|
| `GET /household/reports?page=N` | `List<Report>` + `PageMeta`, du plus récent au plus ancien |

Liste vide : `EmptyView('Aucun signalement pour l'instant')`.

---

## 4. Profil : bloc domicile (`HouseholdProfileSection`)

Bloc inséré par Dayane dans `ProfileScreen` (membre 5). Il lit `AuthProvider.user`.

```text
HouseholdProfileSection
├─ Titre « Mon domicile »
├─ Secteur : user.sector.name
├─ Repère : user.addressNote (ou « Non renseigné »)
├─ Position : latitude, longitude (ou « Non définie »)
└─ Bouton « Changer de domicile » → HouseholdLocationScreen
```

### `HouseholdLocationScreen`

```text
HouseholdLocationScreen
├─ Position actuelle
├─ Bouton « Utiliser ma position actuelle » → currentPosition()
├─ Bouton « Placer sur la carte »           → pickLocation()
├─ Aperçu de la nouvelle position
└─ Bouton « Enregistrer » (actif seulement si une position est choisie)
```

| Action | Appel | Suite |
|---|---|---|
| Enregistrer | `PATCH /household/location` `{latitude, longitude}` | `AuthProvider.refreshUser()` puis retour avec message |

| Erreur 422 | Message à afficher (tel que renvoyé) |
|---|---|
| Hors des secteurs couverts | rester sur l'écran, inviter à ajuster |
| Signalement en attente | rester sur l'écran |

---

## 5. Modèles utilisés

| Écran | Modèle | Champs utiles |
|---|---|---|
| Accueil, historique | `Report` | `id`, `status`, `reportedAt`, `collectedAt`, `collector`, `isCancellable` |
| Domicile | `HouseholdLocationResponse` | `latitude`, `longitude`, `sector` |
| Profil | `User` | `sector`, `latitude`, `longitude`, `addressNote` |

---

## 6. Terminé quand

- [ ] Signalement, annulation et historique fonctionnent sur l'émulateur avec le backend lancé.
- [ ] Impossible de signaler deux fois.
- [ ] Chaque écran a ses états : chargement, vide, erreur.
- [ ] `flutter analyze` sans alerte.
