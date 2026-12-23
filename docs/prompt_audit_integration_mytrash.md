# MISSION : auditer, corriger et intégrer les 5 lots Flutter de MyTrash

Tu travailles à la racine du dépôt MyTrash (`backend/` + `mobile/`). Le terminal est PowerShell.

## 0. À lire en entier avant toute action
- `docs/CONTEXTE_FLUTTER.md`
- les 5 fichiers `docs/equipe/membre-*.md`
- `backend/docs/API.md`

Les fichiers de chaque membre sont la référence de ce qui est attendu.

## 1. Règles absolues
- Jamais de commit, fusion ni push sur `main`. Ne pousse aucune branche sans mon accord.
- Interdits : `push --force`, `reset --hard`, `clean -f`, suppression ou réécriture de branche.
- Si `git status` n'est pas propre au départ : arrête-toi et préviens-moi.
- `backend/` : lecture seule. Si un ajout est indispensable, propose-le et attends mon accord. L'existant ne se modifie pas.
- N'invente aucune route ni aucun champ.
- Très peu de commentaires, imports relatifs, interface en français, couleurs via `Theme.of(context)`.
- Ne renomme aucune classe, aucun fichier ni aucun constructeur imposé (contexte §8).

## 2. Contradiction connue dans les documents
`CONTEXTE_FLUTTER.md` §6 liste `PATCH /auth/me`, `forgot-password` et `reset-password`, alors que le §9 et le document du membre 5 disent qu'ils n'existent pas.
- Vérifie dans `backend/routes/api.php` : le code fait foi.
- Si `PATCH /auth/me` existe, branche `ProfileService.update()` dessus (tâche du membre 1, autorisée), envoie `name`, `phone`, `address_note`, puis appelle `refreshUser()`.
- Vérifie que l'écran de mot de passe oublié est branché et accessible depuis la connexion.
- Liste les passages périmés des documents et propose leur correction.

## 3. Étape 1 : inventaire (puis continue)
`git fetch origin --prune`

| Lot | Contenu | Branche attendue |
|---|---|---|
| 1 Dayane | base, inscription, carte, itinéraire | feature/base, feature/map, feature/auth |
| 2 | ménage | feature/household |
| 3 | éboueur | feature/collector |
| 4 | tableau de bord admin, éboueurs | feature/admin-collectors |
| 5 | ménages, signalements admin, profil | feature/admin-reports-profile |

Au dernier relevé, `feature/admin-collectors` et `feature/map` n'existaient pas sur GitHub, et `admin_menage_profil` existait sans commit absent de `main`. Pour chaque lot :
- cherche le travail dans `main` ET dans toutes les branches distantes (`git log --all -- <dossier du lot>`) ;
- indique auteur, branche, derniers commits, fusionné ou non.

Une branche sans nouveau commit peut être déjà fusionnée : ne conclus pas à un travail absent sans avoir regardé les fichiers dans `main`. Un écran qui affiche seulement son nom est un écran vide : ABSENT.

## 4. Étape 2 : audit, lot par lot
Statut de chaque exigence : FAIT, PARTIEL ou ABSENT, avec fichier et ligne comme preuve. Vérifie l'arborescence du document, chaque appel API (méthode, chemin, paramètres, lecture de `data` et `meta`), chaque erreur listée, et les états chargement, vide, erreur avec « Réessayer ».

**Lot 1**
- `AuthGate` : loading, signedOut, offline, mot de passe forcé, 3 rôles ; onglets avec `IndexedStack`.
- Inscription en 2 étapes, position obligatoire, erreurs 422 et 429.
- Carte : tracé `geometry`, arrêts numérotés, bande si `approximate`, recalcul après ramassage, position envoyée à l'ouverture seulement, GPS refusé sans plantage.
- `pickLocation` : carte avec repère déplaçable, pas la version provisoire.

**Lot 2**
- Accueil : libre, en attente, sans position ; signaler et annuler avec confirmation ; 409 et 422.
- Historique paginé, écran de changement de domicile, puis `refreshUser()`.

**Lot 3**
- Liste paginée, tri par distance si GPS, sans blocage sinon.
- `CollectButton(reportId, onChanged)` : confirmation, pas de double envoi, 409 et 404.
- Changement de secteur : formulaire masqué si demande en attente, historique, pagination.

**Lot 4**
- 4 cartes de statistiques, série 7 et 30 jours sans nouveau paquet.
- Liste : recherche à 400 ms, filtre actif/désactivé, pagination.
- Création, fiche, modification, activation, réinitialisation, suppression avec confirmations.
- Mot de passe provisoire affiché une seule fois et conservé nulle part.

**Lot 5**
- Ménages : recherche, pagination, détail en lecture seule.
- Signalements : filtres statut et période, retour en page 1.
- Profil pour les 3 rôles avec `extraSections`, modification, mot de passe (mode forcé bloque le retour), déconnexion confirmée.

**Pour tous** : fichiers modifiés hors du lot (`git diff --name-only origin/main...origin/<branche>`), en particulier `main.dart`, `core/`, `models/`, `pubspec.yaml`, `backend/`.

## 5. Étape 3 : intégration
1. Crée `integration/equipe` depuis `origin/main`.
2. Fusionne une branche à la fois, dans cet ordre : lot 2, lot 3, lot 4, lot 5 (seulement celles qui apportent des commits).
3. Après chacune : `flutter pub get`, `flutter analyze`, `flutter test` dans `mobile/`.
4. Conflit simple (imports, lignes voisines) : résous et explique. Conflit de logique : arrête-toi.

## 6. Étape 4 : corrections, sur `integration/equipe` uniquement
**Sans mon accord** : erreurs et alertes d'analyse, imports, fautes de texte, commentaires inutiles, navigation non branchée, état chargement/vide/erreur manquant, confirmation ou protection contre le double appui manquante, paramètre ou champ mal nommé par rapport à `API.md`.

**Avec mon accord** : écran ou fonctionnalité absent, lot entier manquant, `backend/`, nouvelle dépendance, modification d'un modèle, changement de design ou d'architecture, suppression du code d'un membre.

Un commit par correction, message clair indiquant le lot.

## 7. Étape 5 : vérification finale
- `flutter analyze` sans alerte, `flutter test`, `flutter build apk --debug`, `flutter build web`.
- `php artisan route:list` et comparaison avec tous les appels de l'app.
- Ne lance pas de tests qui vident la base de développement.

## 8. Rapport : `docs/RAPPORT_INTEGRATION.md`
1. Résumé : lot, auteur, branche, pourcentage (exigences FAIT / total), bloquants.
2. Un tableau par lot : exigence, statut, preuve.
3. Corrections faites, avec leur commit.
4. Décisions qui attendent mon accord, avec ton estimation d'effort.
5. Scénarios à tester à la main pour chaque rôle.

N'écris jamais « vérifié » ou « fonctionne » pour ce que tu n'as pas exécuté : écris « lu dans le code, non testé ». Puis arrête-toi et attends mes instructions.
