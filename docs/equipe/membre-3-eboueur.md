# Membre 3 — Éboueur

> Lire d'abord `docs/CONTEXTE_FLUTTER.md`. Branche : `feature/collector`.
> Dossier de travail : `lib/features/collector/`. Interdit : `backend/`. Commentaires : minimum.
> La carte et l'itinéraire sont à Dayane ; toi, la liste, le ramassage et le secteur.

---

## 1. Fichiers à créer

```text
features/collector/
├── collector_service.dart
├── collector_reports_provider.dart
├── sector_change_provider.dart
├── collector_reports_screen.dart       ← imposé
├── sector_change_screen.dart
└── widgets/
    ├── report_tile.dart
    ├── collect_button.dart             ← imposé (réutilisé par la carte)
    └── collector_profile_section.dart  ← imposé
```

---

## 2. Écran : poubelles pleines (`CollectorReportsScreen`)

```text
CollectorReportsScreen
├─ Résumé : « {meta.total} poubelles pleines — {user.sector.name} »
└─ RefreshIndicator
   └─ ListView.builder
      ├─ ReportTile
      │  ├─ household.name
      │  ├─ household.phone (si présent)
      │  ├─ « Signalé le … » (createdAt)
      │  ├─ distance (distanceM, si présent)
      │  └─ CollectButton
      └─ « Charger plus » si meta.hasNextPage
```

| Action | Appel |
|---|---|
| Ouverture / rafraîchir | `GET /collector/reports?page=N` + `latitude`, `longitude` si `currentPosition()` répond (tri par distance) |
| Position refusée | liste sans distance, aucun blocage |

Liste vide : `EmptyView('Rien à collecter')`. Erreur 422 « Aucun secteur » : afficher le message.

---

## 3. Confirmation de ramassage (`CollectButton`)

Composant réutilisé par la carte de Dayane. Signature imposée :

```dart
CollectButton({super.key, required int reportId, required VoidCallback onChanged})
```

```text
CollectButton
├─ Bouton « Ramassé »
└─ Au clic
   ├─ Boîte de confirmation « Confirmer le ramassage ? »
   ├─ Bouton désactivé pendant la requête
   └─ POST /collector/reports/{id}/collect
```

| Résultat | Comportement |
|---|---|
| Succès | message « Ramassage confirmé », puis `onChanged()` |
| 409 déjà traité | message « Déjà ramassé », puis `onChanged()` |
| 404 hors secteur | message d'erreur, puis `onChanged()` |

Modèle : `CollectResult`.

---

## 4. Profil : secteur et demande de changement

### `CollectorProfileSection`

Bloc inséré par Dayane dans `ProfileScreen` (membre 5).

```text
CollectorProfileSection
├─ Titre « Mon secteur »
├─ Secteur actuel : user.sector.name (code)
├─ Dernière demande : statut + date (si existante)
└─ Bouton « Demander un changement de secteur » → SectorChangeScreen
```

### `SectorChangeScreen`

```text
SectorChangeScreen
├─ Si une demande est en attente
│  └─ Bandeau « Demande en attente » (aucun formulaire)
├─ Sinon : formulaire
│  ├─ Liste déroulante des secteurs
│  ├─ Motif (facultatif, 500 caractères maximum)
│  └─ Bouton « Envoyer la demande »
└─ Historique des demandes
   └─ Tuile : « De → Vers », statut, motif, note de décision, date de décision
```

| Action | Appel |
|---|---|
| Ouverture | `GET /collector/sectors` et `GET /collector/sector-change-requests?page=1` |
| Demande en attente ? | une des demandes chargées avec `isPending` |
| Envoyer | `POST /collector/sector-change-requests` `{to_sector_id, reason?}` |
| Pagination | « Charger plus » si `meta.hasNextPage` |

| Erreur | Message |
|---|---|
| 409 demande déjà en attente | afficher le message, recharger |
| 422 même secteur | afficher le message |

Après acceptation côté super admin, l'éboueur doit se reconnecter : prévenir par un texte d'aide sur l'écran, rien de plus.

---

## 5. Modèles utilisés

| Écran | Modèle | Champs utiles |
|---|---|---|
| Liste | `ReportCollectorView` | `id`, `household` (nom, téléphone), `distanceM`, `createdAt` |
| Ramassage | `CollectResult` | `status`, `collectedAt` |
| Secteurs | `SectorRef` | `id`, `name`, `code` |
| Demandes | `SectorChangeRequest`, `ChangeRequestStatus` | `fromSector`, `toSector`, `reason`, `decisionNote`, `decidedAt`, `isPending` |

---

## 6. Terminé quand

- [ ] La liste n'affiche que le secteur de l'éboueur connecté.
- [ ] Un ramassage fait disparaître la tuile (liste rechargée).
- [ ] Deux appuis rapides n'envoient qu'une requête.
- [ ] Une seconde demande de secteur est impossible tant qu'une est en attente.
- [ ] Chaque écran a ses états : chargement, vide, erreur ; `flutter analyze` sans alerte.
