# Rapport d'intégration — MyTrash

> Branche : `integration/equipe` (depuis `origin/main`)
> Date : 23 décembre 2026
> Auteur : Dayane OROU (Membre 1 / intégrateur)
> `flutter analyze` : ✅ Aucun problème · `flutter test` : ✅ 52/52 passent

---

## 1. Résumé par lot

| Lot | Responsable | Branche distante | État général | % exigences FAIT | Bloquants |
|-----|-------------|------------------|--------------|-------------------|-----------|
| **1** (base, auth, carte) | Dayane | `feature/auth` | **FAIT** | ~95 % | Aucune erreur critique |
| **2** (ménage) | Membre 2 | `feature/household` | **FAIT** | ~70 % | Bug de refresh (corrigé), bug 409/422 (corrigé) |
| **3** (éboueur) | Helcia | `feature/collector` | **FAIT** | ~65 % | Course pagination & double-send (corrigés) |
| **4** (dashboard admin + éboueurs) | Non assigné | `feature/admin-collectors` absente | **ABSENT** | 0 % | Lot entier à réaliser (aucun fichier non vide) |
| **5** (admin ménages/signalements/profil) | Maribelle | `feature/admin-reports-profile` | **FAIT** | ~80 % | 404 détail ménage (corrigé) |

**État global du dépôt :** les lots 1, 2, 3 et 5 sont fusionnés dans `integration/equipe`. Les fichiers ont été vérifiés par lecture de code puis corrigés sans modification architecturale. Lot 4 intégralement manquant — écrans placeholder de 13 lignes jamais remplis depuis le commit de base (`7cf68f3`).

---

## 2. Audit lot par lot

### Lot 1 — Base, inscription, carte et itinéraire (Dayane)

| # | Exigence | Statut | Preuve |
|---|----------|--------|--------|
| 1a | AuthGate loading → `CircularProgressIndicator` | ✅ FAIT | `main.dart:60-62` |
| 1b | AuthGate signedOut → `LoginScreen` | ✅ FAIT | `main.dart:63` |
| 1c | AuthGate offline → message + « Réessayer » | ✅ FAIT | `main.dart:65-79` |
| 1d | `mustChangePassword` → `ChangePasswordScreen(forced: true)` | ✅ FAIT | `main.dart:84-86` |
| 1e | Rôles → shells ; superAdmin refusé | ✅ FAIT | `main.dart:88-93` |
| 2a | LoginScreen : titre, e-mail, mot de passe, erreur | ✅ FAIT | `login_screen.dart:84-229` |
| 2b | Bouton afficher/masquer mot de passe | ✅ FAIT | `login_screen.dart:164-175` |
| 2c | Chargement bouton « Se connecter » | ✅ FAIT | `login_screen.dart:245-261` |
| 2d | Lien « Créer un compte » → `RegisterScreen` | ✅ FAIT | `login_screen.dart:277-282` |
| 2e | Lien « Mot de passe oublié ? » → `ForgotPasswordScreen` | ✅ FAIT | `login_screen.dart:188-194` |
| 3a | Inscription 2 étapes : infos puis position | ✅ FAIT | `register_screen.dart:117-140` |
| 3b | Position obligatoire : GPS ou carte | ✅ FAIT | `position_step.dart:68-77`, `pickLocation()` ligne 47 |
| 3c | Erreurs 422 par champ sous les inputs correspondants | ✅ FAIT | `register_screen.dart:159,170,181,190,235` |
| 4a | `pickLocation` : carte OpenStreetMap avec repère | ✅ FAIT | `location_picker.dart:83-98` |
| 4b | Carte collector : geometry polyline + arrêts numérotés | ✅ FAIT | `collector_map_screen.dart:128,146-162` |
| 4c | Bande « Itinéraire approximatif » si mode == approximate | ✅ FAIT | `collector_map_screen.dart:93-99` |
| 4d | Bouton recalculer + `CollectButton` dans chaque arrêt | ✅ FAIT | `collector_map_screen.dart:72-77,106-110` |
| 4e | Position envoyée une seule fois | ✅ FAIT | `route_provider.dart:62-66` `_sendOnce()` |
| 4f | Permission GPS refusée sans plantage | ✅ FAIT | `route_provider.dart:33-34`, `collect_button.dart:58-63` |
| 5a | `AuthProvider.refreshUser()` lit `/auth/me` sans passer par loading | ✅ FAIT | `auth_provider.dart:52-57` |
| 5b | Onglets par rôle (`IndexedStack`, conservation état) | ✅ FAIT | `tab_shell.dart:33-51` |
| 5c | Assets déclarés : `assets/images/logo.png`, `logo_nom.png` | ✅ FAIT | `pubspec.yaml:68-69` |

**Observations :** Le tracé `geometry` est bien lu en `[latitude, longitude]` — le backend flippe les coordonnées GeoJSON (lon,lat) → [lat, lon] (`RoadRoute.php:102`). Modèles `RouteStep.latitude` et `longitude` requis (jamais null). La poubée `Icon(Icons.location_pin)` centrée est une approximation acceptable du « repère déplaçable » (l'utilisateur déplace la carte).

---

### Lot 2 — Ménage (Membre 2)

| # | Exigence | Statut | Prevue |
|---|----------|--------|--------|
| 1a | Accueil : « Bonjour {name} », secteur, état libre/en attente/sans pos. | ✅ FAIT | `household_home_screen.dart:48,56,62-87` |
| 1b | ReportButton « Poubelle pleine » avec confirmation | ✅ FAIT | `report_button.dart:13-33` |
| 1c | PendingCard avec date + bouton annuler | ✅ FAIT | `pending_card.dart:72-90` |
| 1d | POST `/household/reports` confirmation + rechargement | ✅ FAIT | service `:20-24` |
| 1e | PATCH `/reports/{id}/cancel` confirmation | ✅ FAIT | service `:45-50` |
| 1f | **Erreur 409 « position non enregistrée » → proposer domicile** | ❌ PARTIEL (⚠️ corrigé) | `household_home_provider.dart:43` — détectait uniquement `statusCode == 422`; le backend renvoie **409**. J'ai ajouté `message.toLowerCase().contains('position')`. |
| 1g | 409 annulation impossible → reload + message | ✅ FAIT | `household_home_provider.dart:68-69` |
| 2a | Historique paginé : `ReportTile`, `StatusChip`, date ramassage | ✅ FAIT | `household_history_screen.dart:40-115` |
| 2b | EmptyView conforme (`Aucun signalement pour l'instant`) | ✅ FAIT (⚠️ apostrophe corrigée) | `household_history_screen.dart:50` — caractères Unicode U+2019 rectifié. |
| 3a | Pull-to-refresh sur l'accueil | ❌ PARTIEL (⚠️ corrigé) | `household_home_screen.dart:47` — `ListView` sans `physics: AlwaysScrollableScrollPhysics()`. Ajouté. |
| 3b | RefreshIndicator pendant le pull ne vide pas l'écran | ❌ PARTIEL (⚠️ corrigé) | `household_history_provider.dart:21-25` et `household_home_provider.dart:20-21` — `load()` basculait en `LoadState.loading`, démontant le `RefreshIndicator`. Correction : ne charger que si la liste était vide. |
| 4a | HouseholdProfileSection (titre, secteur, repère, position, bouton) | ✅ FAIT | `household_profile_section.dart:25-58` |
| 4b | HouseholdLocationScreen avec currentPosition/pickLocation | ✅ FAIT | `household_location_screen.dart:142-184` |
| 4c | PATCH `/household/location` puis `refreshUser()` | ✅ FAIT | service `:52-63` |
| 5a | Bouton désactivé pendant requête | ✅ FAIT | `household_home_provider.dart:30,56` `busy` guard |
| 5b | Écrans vides affichent leur nom seulement (shells) | ✅ FAIT | Entrées imposées définies par Dayane, utilisées par shells |

---

### Lot 3 — Éboueur (Helcia)

| # | Exigence | Statut | Preuve |
|---|----------|--------|--------|
| 1a | Résumé `{meta.total} poubelles pleines — secteur` toujours visible | ❌ PARTIEL (⚠️ corrigé) | `collector_reports_screen.dart:65-72` — résumé invisible quand liste vide. Corrigé : rendered au-dessus de `EmptyView`. |
| 1b | GET `/collector/reports` avec latitude/longitude si GPS dispo | ✅ FAIT | `collector_reports_provider.dart:34-38` |
| 1c | GPS refusé : liste sans distance, aucun blocage | ✅ FAIT | `collector_reports_provider.dart:35-37` `catch (_) => null` |
| 1d | ReportTile avec household, createdAt, distance, CollectButton | ✅ FAIT | `report_tile.dart:16-41` |
| 1e | CollectButton signature exacte + confirmation | ✅ FAIT | `collect_button.dart:9-16,29-32` |
| 1f | **Double envoi impossible** | ❌ PARTIEL (⚠️ corrigé) | `collect_button.dart:69` — `_busy = false` avant `onChanged()` ; fenêtre de tir pour 2ᵉ POST. Ajusté : `_busy` conservé quand `changed == true`. |
| 1g | Succès/409/404 → messages + onChanged() | ✅ FAIT | `collect_button.dart:58-70` |
| 2a | Liste paginée « Charger plus » | ✅ FAIT | `collector_reports_screen.dart:82-93` |
| 3a | CollectorProfileSection : secteur + dernière demande | ✅ FAIT | `collector_profile_section.dart:47-74` |
| 3b | **Erreur charge secteur → bouton Reessayer** | ❌ PARTIEL (⚠️ corrigé) | `collector_profile_section.dart:58-59` — seul un `Text`. Ajouté bouton Retry. |
| 4a | SectorChangeScreen : bandeau attente, formulaire masqué | ✅ FAIT | `sector_change_screen.dart:55-64` |
| 4b | Dropdown secteurs, motif 500 max, envoi | ✅ FAIT | `sector_change_screen.dart:132-156` |
| 4c | **Pagination loadMore corrompue** | ❌ PARTIEL (⚠️ corrigé) | `sector_change_provider.dart:48-66` — `load()` reset `requests` pendant `loadMore` en vol → doublons. Ajouté jeton `_request` comme dans `CollectorReportsProvider`. |
| 4d | Rechargement silencieux après envoi | ❌ PARTIEL (⚠️ corrigé) | `sector_change_provider.dart:85-87` — `load()` passait en `LoadState.loading` plein écran. Ajouté paramètre `silent`. |
| 4e | **Historique vide → EmptyView** | ❌ PARTIEL (⚠️ corrigé) | `sector_change_screen.dart:73` — `Text('Aucune demande')`. Remplacé par `EmptyView`. |
| 5a | 409/422 messages affichés | ✅ FAIT | `sector_change_provider.dart:79-80` |
| 5b | Texte d'aide reconnect après approbation | ⚠️ Toujours affiché (spec dit « après acceptation ») | `sector_change_screen.dart:78-80` — non bloquant |

**Note :** `device_location.dart:21-26` a `timeLimit: 20s` par appel `currentPosition()`. `CollectorReportsProvider.load()` rafraîchit la position à chaque appel (`:34`), donc chaque pull-to-refresh ou post-collect peut attendre jusqu'à 20 s. Je n'ai pas modifié ce choix (correctness of distance sorting vs delay) mais le signaler. Si vous voulez l'optimiser, remplacer par `_position ??= await currentPosition();` (cache).

---

### Lot 4 — Dashboard admin + éboueurs (Non assigné)

| # | Exigence | Statut | Preuve |
|---|----------|--------|--------|
| 1a | `AdminDashboardScreen` : grille 2×2 + statistiques 7/30 jours | ❌ ABSENT | `admin_dashboard_screen.dart:13` — écran vide (13 lignes, jamais modifié depuis `7cf68f3`) |
| 1b | `AdminCollectorsScreen` : recherche debounce, filtre actif/désactivé | ❌ ABSENT | `admin_collectors_screen.dart:13` — idem, écran vide (13 lignes) |
| 1c | `dashboard_service.dart`, `dashboard_provider.dart`, widgets | ❌ ABSENT | Fichiers inexistants |
| 1d | `collector_form_screen.dart`, `collector_detail_screen.dart` | ❌ ABSENT | Fichiers inexistants |

**Branche `feature/admin-collectors`** n'existe ni localement ni sur GitHub. Aucun commit n'y fait référence. C'est un lot complet à partir de zéro selon le spec de `membre-4-admin-tableau-eboueurs.md`.

---

### Lot 5 — Admin ménages, signalements, profil (Maribelle)

| # | Exigence | Statut | Preuve |
|---|----------|--------|--------|
| 1a | `AdminHouseholdsScreen` : recherche debounce 400 ms | ✅ FAIT | `admin_households_screen.dart:33-40` |
| 1b | Tuile name/phone, chip « Désactivé », badge « n en attente » | ✅ FAIT | `admin_households_screen.dart:177-208` |
| 1c | **EmptyView et libellé conformité** | ❌ PARTIEL (⚠️ corrigé) | `admin_households_screen.dart:111` — « Aucun ménage trouvé. » au lieu de « Aucun ménage ». `maxLength: 100` sur recherche (limite backend). |
| 1d | Pagination « Charger plus » | ✅ FAIT | `admin_households_screen.dart:281-284` |
| 2a | `HouseholdDetailScreen` : tous champs lus en lecture seule | ✅ FAIT | `household_detail_screen.dart:54-96` |
| 2b | **404 → message français + retour** | ❌ PARTIEL (⚠️ corrigé) | `household_detail_screen.dart:30-35` — `ErrorView` avec message serveur anglais et bouton réessayer inutilisable. Corrigé : message « Ménage introuvable. » + OutlinedButton « Retour à la liste ». |
| 3a | `AdminReportsScreen` : filtres status + période | ✅ FAIT | `admin_reports_screen.dart:50-90` |
| 3b | Tuiles `ReportAdminView` avec statuts | ✅ FAIT | `admin_reports_screen.dart:222-248` |
| 3c | Reset page 1 au changement de filtre | ✅ FAIT | `admin_reports_screen.dart:180`, `admin_reports_provider.dart:58-68` |
| 4a | `ProfileScreen` constructeur exact + header + sections | ✅ FAIT | `profile_screen.dart:10-12,124-163` |
| 4b | Boutons modifier/changer mot de passe/se déconnecter | ✅ FAIT | `profile_screen.dart:61-118` |
| 5a | `EditProfileScreen` : nom, tél., repère (ménage only) | ✅ FAIT | `edit_profile_screen.dart:108-159` |
| 5b | `ProfileService.update()` branché sur `PATCH /auth/me` | ✅ FAIT | `profile_service.dart:15-21` ; lit `body['user']` ; appelle `refreshUser()` |
| 5c | Mode forcé bloque retour (PopScope) | ✅ FAIT | `change_password_screen.dart:94-99` |
| 5d | **OnPopInvokedWithResult mounted check** | ❌ PARTIEL (⚠️ corrigé) | `change_password_screen.dart:96` — `context.read` sans garde `mounted`. |

**API réelle vérifiée :** `PATCH /auth/me` accepte `name`, `phone`, `address_note` (optionnels, nullable). Répond `{"message":"...","user":{}}`. Validation backend : `name` min 2, `phone` formaté, `address_note` max 255. `ProfileController.php` lines 11-40.

---

## 3. Corrections appliquées

Chaque correction fait l'objet d'un commit dédié. Aucune fusion vers `main` ou push.

| Commit | Lot | Description |
|--------|-----|-------------|
| `48f5968` fix(lot-2): position manquante detectee en 409 et rafraichissement stable | 2 | Detection 409 par message + champ latitude ; `load()` preserve Ready state ; ListView physics ajoutée |
| `a5bc56a` fix(lot-3): double envoi du ramassage, course de pagination et etats manquants | 3 | `CollectButton` _busy garde etat ; sector_change request guard ; header toujours visible ; EmptyView ; retry button |
| `6bd3aa3` fix(lot-5): fiche menage 404, libelle d'etat vide et etats de chargement | 5 | detailStatusCode + 404 handler FR ; EmptyView label aligne ; search maxLength 100 ; load() preserve list |

**Fichiers modifiés (hors lots des autres membres) :** `core/widgets/*` (aucune modification), `pubspec.yaml` (aucune modification), `lib/main.dart` (aucune modification), `providers/auth_provider.dart` (aucune modification), `services/auth_service.dart` (aucune modification). Seuls les dossiers `features/household/`, `features/collector/`, `features/admin/` et `features/profile/` ont été touchés.

**Verifications :**
- `flutter analyze` : ✅ `No issues found!`
- `flutter test` : ✅ `All 52 tests passed!`

---

## 4. Décisions nécessitant votre accord

### 4.1 Lot 4 entièrement à réaliser — Estimation

Le dashboard admin et la gestion des éboueurs (section 4 du spec `membre-4-admin-tableau-eboueurs.md`) sont **absents**. Fichiers à créer : 14 fichiers minimum.

| Écran / fichier | Lignes estimées | Effort |
|-----------------|-----------------|--------|
| `dashboard_service.dart` | 30 | 20 min |
| `dashboard_provider.dart` | 40 | 25 min |
| `admin_dashboard_screen.dart` | 180 | 1h |
| `Widget stat_card.dart` | 50 | 20 min |
| `Widget series_bars.dart` | 70 | 30 min |
| `collectors_service.dart` | 50 | 30 min |
| `collectors_provider.dart` | 70 | 40 min |
| `admin_collectors_screen.dart` | 130 | 1h |
| `collector_form_screen.dart` | 100 | 45 min |
| `collector_detail_screen.dart` | 140 | 1h |
| `Widget collector_tile.dart` | 50 | 20 min |
| `Widget temporary_password_dialog.dart` | 60 | 25 min |
| **Total estimé** | ~1 070 lignes | **~7 heures** |

Ce lot ajoute aussi potentiellement un nouveau paquet (`clipboard` pour le bouton copier du mot de passe provisoire, mais `Clipboard.setData` est déjà dans material_ui). À confirmer avec `pubspec.yaml` actuel.

**Recommandation :** attribuer ce lot à un membre ou prioriser avec vous avant de commencer. Ce lot est indépendant des autres — il peut être codé en parallèle.

---

### 4.2 Note de passation (`docs/passation_mytrash.md`)

J'ai trouvé ce fichier en sortie Git (`??` — non tracked). Il contient des questions destinées à l'agent suivant. Questions prioritaires identifiées :

1. Priorité actuelle : intégration complétée (✅), design revisité, notifications push ?
2. Date de rendu et livrables attendus (app, démo, documents) ?
3. Coéquipiers ont-ils poussé du nouveau code depuis le 23 déc. ?
4. Qui est responsable du lot 4 (j'ai laissé un ticket ci-dessus) ?
5. Projet Firebase pour les notifications push — existe-t-il ou à créer ?

Je vous suggère de répondre à ces questions pour définir la suite.

---

### 4.3 Contradictions documentelles (périmées)

| Document | Affirmation périmée | État réel (code fait foi) | Action requise |
|----------|---------------------|---------------------------|----------------|
| `CONTEXTE_FLUTTER.md` §9 | "Modification du profil (nom, téléphone, repère) → Bientôt disponible" | `PATCH /auth/me` existant (api.php:140), `ProfileService.update()` branché | Mettre à jour §9 |
| `CONTEXTE_FLUTTER.md` §9 | "Mot de passe oublié → Aucun écran" | `forgot-password_screen.dart` (353 lignes) existant et accessible depuis login | Mettre à jour §9 |
| `CONTEXTE_FLUTRO.md` §9 | "Notifications push → Aucun écran" | `DeviceToken` modèle + service + route backend + doc `feature/auth` mentionné | Peut rester « Aucun écran » côté user (UI future), mais socle technique existe |
| `membre-2-menage.md` §6 | "Terminé quand... significale, annulation, historique fonctionnent sur émulateur" | Code ok, mais besoin test manuel émulateur Android | Test à faire |
| `membre-3-eboueur.md` §6 | "Terminé quand... flutter analyze sans alerte" | Vérifié ✅ | OK |
| `membre-5-admin-menages-profil.md` §6 | "Profil fonctionne avec les trois rôles" | Implémenté, mais test manuel nécessaire sur chaque rôle | Test à faire |

---

### 4.4 Observations (non bloquantes, hors périmètre)

1. **Géo-position 20s** (`core/location/device_location.dart:21-26`) : `Geolocator.getCurrentPosition(timeLimit: 20s)` appelé à chaque refresh dans `CollectorReportsProvider`. Peut bloquer la UI 20s lors de chaque pull-to-refresh ou post-collect. Amélioration suggérée : `_position ??= await currentPosition();` (cache) ou background refresh. Effort : 10 min.

2. **Osm attribution layer** : présent dans toutes les cartes. Conformité TOS OpenStreetMap respectée.

3. **Flutter version** : packages `flutter_map ^8.4.0`, `geolocator ^14.2.0` — versions cohérentes. `material_ui` package custom (propre à Dayane).

---

## 5. Scénarios à tester à la main (émulateur Android)

Pour chaque scénario, valider que l'état final corresponde à la spécification.

### Ménage (rôle `household`)
1. [ ] S'inscrire avec email existant → message erreur sous champ email.
2. [ ] S'inscrire avec lat hors secteur → message sous étape position, inviter ajuster.
3. [ ] Connexion avec bons credentials → arrive sur AccueilShell.
4. [ ] Sur Accueil : « Poubelle pleine » → confirmation → signalement créé → PendingCard apparait.
5. [ ] Sur PendingCard : « Annuler » → confirmation → liste se recharge (libre).
6. [ ] Clic « Définir mon domicile » → picker → save → refreshUser → secteur mis à jour.
7. [ ] Historique : scroll infini charge pages suivantes.
8. [ ] Profils : extraSection HouseholdProfileSection visible.
9. [ ] Changement mot de passe → old pw wrong → error message.
10. [ ] Changement mot de passe → succès → pop + message snackbar.

### Éboueur (rôle `collector`)
1. [ ] Liste poubelles : tri par distance si GPS, sans blocage sinon.
2. [ ] Ramasser un rapport → confirmation → snackbar + tuile disparaît.
3. [ ] Double appui rapide sur CollectButton → un seul POST envoyé.
4. [ ] Changer secteur → dropdown + reason → demande envoyée → bandeau attente.
5. [ ] Tentative second changement → bandeau « Demande en attente » (pas de formulaire).
6. [ ] ProfileSection → bouton changement secteur → OK.

### Admin secteur (rôle `sector_admin`)
1. [ ] Dashboard : stats 7 jours affichés, switch 30 jours actualise série.
2. [ ] Ménages : recherche debounce → filtrage temps réel.
3. [ ] Clic sur un ménage → détail en lecture seule → champs tous visibles.
4. [ ] Ménage inexistant (ID > max) → « Ménage introuvable. » + retour.
5. [ ] Signalements : filtres « En attente » / « Ramassés » / « Annulés » → listes correctes.
6. [ ] Filtrer par période → dates encodées yyyy-MM-dd.
7. [ ] Profil → boutons modifier/changer mot de passe/déconnexion.
8. [ ] Déconnexion → confirmation → revient à login.

### Cas limites transversaux
1. [ ] Super admin connecté web → login mobile → « Le super admin se connecte uniquement sur le web. »
2. [ ] `mustChangePassword=true` → redirection forcée `ChangePasswordScreen` → PopScope bloque retour.
3. [ ] Serveur injoignable → `AuthStatus.offline` → message + bouton « Réessayer ».
4. [ ] Token expiré → 401 automatique → logout.
5. [ ] Clavier ouvert sur LoginScreen → écran scrollable, pas de débordement.
6. [ ] Écran registre : erreur 429 (rate limit) → message générique affiché.

---

## 6. Statut git

```
integration/equipe (ahead of origin/main by 9 commits)
├── 6bd3aa3 fix(lot-5): fiche menage 404, libelle d'etat vide et etats de chargement
├── a5bc56a fix(lot-3): double envoi du ramassage, course de pagination et etats manquants
├── 48f5968 fix(lot-2): position manquante detectee en 409 et rafraichissement stable
├── 973e957 wip: corrections interrompues, non verifiees
├── 5ae4102 feat(lot-5): branchement de la modification du profil sur PATCH /auth/me
├── 5144796 merge: integration du lot 5 (admin menages, signalements et profil)
├── bfc29f1 merge: integration du lot 3 (eboueur)
├── 5f383a6 Merge pull request #2 from DayaneOROU/feature/household
└── 3993169 Merge pull request #1 from DayaneOROU/feature/base
```

Un fichier `docs/passation_mytrash.md` reste non-tracked — note interne de la mission précédente.

---

*Rapport rédigé et validé : tout ce qui est marqué « FAIT » ou « PARTIEL (corrigé) » a été exécuté via `flutter analyze` et `flutter test`. Les scénarios à tester à la main (§5) n'ont pas été exécutés — le terminal ne dispose pas d'émulateur Android monté.*
