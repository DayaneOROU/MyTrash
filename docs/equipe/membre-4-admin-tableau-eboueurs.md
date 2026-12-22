# Membre 4 — Admin de secteur (1/2) : tableau de bord et éboueurs

> Lire d'abord `docs/CONTEXTE_FLUTTER.md`. Branche : `feature/admin-collectors`.
> Dossiers de travail : `lib/features/admin/dashboard/` et `lib/features/admin/collectors/`.
> Interdit : `backend/`. Commentaires : minimum. Le super admin n'a aucun écran mobile.

---

## 1. Fichiers à créer

```text
features/admin/
├── dashboard/
│   ├── admin_dashboard_screen.dart     ← imposé
│   ├── dashboard_service.dart
│   ├── dashboard_provider.dart
│   └── widgets/
│       ├── stat_card.dart
│       └── series_bars.dart
└── collectors/
    ├── admin_collectors_screen.dart    ← imposé
    ├── collector_form_screen.dart
    ├── collector_detail_screen.dart
    ├── collectors_service.dart
    ├── collectors_provider.dart
    └── widgets/
        ├── collector_tile.dart
        └── temporary_password_dialog.dart
```

---

## 2. Écran : tableau de bord (`AdminDashboardScreen`)

```text
AdminDashboardScreen
└─ RefreshIndicator
   └─ ListView
      ├─ En-tête : « Secteur {user.sector.name} »
      ├─ Grille 2 × 2 de StatCard
      │  ├─ Ménages            (households)
      │  ├─ Éboueurs           (collectors)
      │  ├─ En attente         (pendingReports)
      │  └─ Ramassés aujourd'hui (collectedToday)
      ├─ Sélecteur 7 jours / 30 jours
      └─ SeriesBars : une ligne par jour
         └─ date + barres en attente / ramassés / annulés + total
```

| Action | Appel |
|---|---|
| Ouverture / rafraîchir | `GET /admin/stats` et `GET /admin/reports/series?days=7` |
| Changer la période | `GET /admin/reports/series?days=30` |

Les barres se dessinent avec des `Container` à largeur proportionnelle : aucun nouveau paquet.
Modèles : `AdminStats`, `DailyReportPoint`.

---

## 3. Écran : liste des éboueurs (`AdminCollectorsScreen`)

```text
AdminCollectorsScreen
├─ Champ de recherche (attendre 400 ms après la frappe)
├─ Filtre : Tous / Actifs / Désactivés
├─ RefreshIndicator
│  └─ ListView.builder
│     ├─ CollectorTile
│     │  ├─ name, email
│     │  ├─ Pastille « Actif » ou « Désactivé »
│     │  └─ « Mot de passe provisoire » si mustChangePassword
│     └─ « Charger plus » si meta.hasNextPage
└─ Bouton flottant « Nouvel éboueur » → CollectorFormScreen
```

| Action | Appel |
|---|---|
| Charger la liste | `GET /admin/users?role=collector&page=N&search=…&is_active=true|false` |
| Toucher une tuile | ouvre `CollectorDetailScreen` |

Liste vide : `EmptyView('Aucun éboueur')`.

---

## 4. Écran : création (`CollectorFormScreen`)

```text
CollectorFormScreen
├─ Nom (obligatoire)
├─ E-mail (obligatoire)
├─ Téléphone (facultatif)
└─ Bouton « Créer l'éboueur »
```

| Action | Appel | Suite |
|---|---|---|
| Créer | `POST /admin/users` `{name, email, phone?, role: 'collector'}` | ouvre `TemporaryPasswordDialog`, puis retour à la liste rechargée |

| Erreur | Affichage |
|---|---|
| 422 e-mail déjà utilisé | sous le champ e-mail (`firstErrorFor('email')`) |
| 422 autres champs | sous le champ concerné |

Aucun e-mail n'est envoyé par le serveur : le mot de passe provisoire n'est visible **qu'ici**.

### `TemporaryPasswordDialog` (réutilisé par la réinitialisation)

```text
TemporaryPasswordDialog
├─ Titre « Mot de passe provisoire »
├─ Mot de passe en gros, sélectionnable
├─ Bouton « Copier » (Clipboard)
├─ Avertissement « Il ne sera plus affiché. Transmettez-le à l'éboueur. »
└─ Bouton « J'ai noté le mot de passe »
```

Modèle : `TemporaryPasswordResponse` (`temporaryPassword`, `user`).

---

## 5. Écran : fiche d'un éboueur (`CollectorDetailScreen`)

```text
CollectorDetailScreen
├─ Informations : nom, e-mail, téléphone, statut, dernière connexion (lastLoginAt), créé le (createdAt)
├─ Bouton « Modifier » → formulaire nom + téléphone
├─ Bouton « Désactiver » ou « Réactiver » (selon isActive)
├─ Bouton « Réinitialiser le mot de passe »
└─ Bouton « Supprimer » (rouge)
```

| Action | Confirmation | Appel |
|---|---|---|
| Modifier | — | `PUT /admin/users/{id}` `{name?, phone?}` |
| Désactiver | oui | `PATCH /admin/users/{id}/deactivate` |
| Réactiver | oui | `PATCH /admin/users/{id}/activate` |
| Réinitialiser | oui | `POST /admin/users/{id}/reset-password` → `TemporaryPasswordDialog` |
| Supprimer | oui, explicite | `DELETE /admin/users/{id}` → retour à la liste |

| Erreur | Comportement |
|---|---|
| 403 « hors de votre périmètre » | afficher le message, retour à la liste |
| 403 sur son propre compte | afficher le message |

Après chaque action : recharger la fiche. Modèle : `AdminUser`.

---

## 6. Terminé quand

- [ ] Les chiffres du tableau de bord correspondent à ceux du panneau web pour le même secteur.
- [ ] Créer un éboueur affiche le mot de passe provisoire une seule fois.
- [ ] Désactiver un éboueur change sa pastille et le rend incapable de se connecter.
- [ ] Aucun écran ne conserve ni n'affiche un mot de passe après fermeture du dialogue.
- [ ] Chaque écran a ses états : chargement, vide, erreur ; `flutter analyze` sans alerte.
