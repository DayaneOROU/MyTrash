# MyTrash : passation (état au 23 décembre 2026)

## 0. Consignes pour le LLM qui reprend
Tu m'aides à terminer MyTrash. **Avant toute proposition, code ou commande**, pose-moi les questions de la section 8, plus toutes celles que tu juges utiles, puis attends mes réponses. Ce document peut être en retard : le code et `git` font foi. Ne suppose rien sur ce qui n'est pas confirmé.

Demande-moi aussi de te fournir : `docs/CONTEXTE_FLUTTER.md`, `docs/equipe/membre-1` à `5`, `backend/docs/API.md`, `docs/RAPPORT_INTEGRATION.md` (s'il existe), `git status`, `git log --oneline -15`, `git branch -a`.

## 1. Le projet
- **Problème :** les éboueurs passent dans des quartiers sans savoir quelles poubelles sont pleines.
- **Solution :** le ménage signale « poubelle pleine » ; les éboueurs de son secteur voient la liste (la plus proche en haut) et un itinéraire.
- **Cadre :** projet de cours, MVP prévu en 4 à 5 jours, équipe de 5. Budget zéro. Le portfolio ne doit jamais figurer dans le cahier des charges.
- **Rôles :** super admin (web uniquement, gère tout), admin de secteur (web et mobile, crée les éboueurs), éboueur (un seul secteur, changement décidé par le super admin), ménage (s'inscrit seul, position GPS obligatoire, secteur déduit).

## 2. Stack et dépôt
- Dépôt : https://github.com/DayaneOROU/MyTrash (monorepo `backend/` + `mobile/`), en local `C:\Cour L3\Dev Mobile\MyTrash`, sous Windows (PowerShell), Laragon.
- Backend : Laravel 13, Sanctum, MySQL 8.4 (base `mytrash`), fuseau Africa/Porto-Novo, soft delete, journal d'audit.
- Web admin : Blade, Breeze pour l'authentification, Tabler, Leaflet + OpenStreetMap.
- Mobile : Flutter (`dio`, `flutter_secure_storage`, `provider`, `go_router`, `geolocator`, `flutter_map`, `latlong2` ; vérifier `pubspec.yaml`). Émulateur Android « mytrash » (API 34) ; des coéquipiers testent sur Chrome.

## 3. Ce qui est fait (selon les derniers rapports)
- Base de données, modèles, seeders (7 secteurs de Cotonou, données de démo).
- API documentée, avec middleware de rôles.
- Panneau web admin complet côté fonctionnalités.
- App : 36 modèles Dart, authentification, `AuthGate` et onglets par rôle, écrans communs.
- `feature/auth` fusionnée dans `main` : connexion redessinée, inscription et carte éboueur corrigées, `PATCH /api/auth/me`, mot de passe oublié (code à 6 chiffres), socle des notifications push.
- Tracé routier sur `/api/collector/route` (`geometry`, `mode`).

## 4. Répartition
| Lot | Contenu | État connu |
|---|---|---|
| 1 Dayane | base, inscription, carte, itinéraire | dans `main`, des tests restent à faire |
| 2 | ménage (`feature/household`) | aucun commit hors `main` : à vérifier dans le code |
| 3 helcia | éboueur (`feature/collector`) | commit à intégrer |
| 4 | tableau de bord et éboueurs admin (`feature/admin-collectors`) | branche absente de GitHub : à vérifier |
| 5 Maribelle | ménages, signalements admin, profil (`feature/admin-reports-profile`) | commit à intégrer |

## 5. Où nous en sommes
- Un agent exécutait `docs/prompt_audit_integration_mytrash.md` (audit des 5 lots, fusion sur `integration/equipe`, corrections, rapport).
- Il s'est arrêté, quota atteint, avec 7 fichiers modifiés non commités au moment de la capture.
- Il avait été conseillé de faire un commit « wip » puis de passer à un autre agent. **Non confirmé.**
- L'état réel de la fusion et des corrections est inconnu. Aucun rapport final n'est confirmé.

## 6. Reste à faire
1. Sauvegarder le travail interrompu, terminer l'audit et l'intégration.
2. Tester sur l'émulateur les scénarios de chaque rôle, dont l'inscription dans un secteur et le mot de passe oublié.
3. Vérifier que « Enregistrer » du profil appelle `PATCH /api/auth/me`.
4. Pull Request `integration/equipe` vers `main`.
5. Carte : montrer clairement les zones d'intervention.
6. Notifications push : projet Firebase et paquets mobiles manquants.
7. Revoir le design (vert en couleur principale, grand bouton central côté ménage, animation de démarrage).
8. Optionnel : connexion Google, traductions, hébergement gratuit pour la démo.

Les documents d'équipe disent encore que la modification du profil et le mot de passe oublié n'existent pas : ils sont périmés sur ces points.

## 7. Ma façon de travailler
- Réponses en français, directes, sans remplissage. Style « Jarvis », appelle-moi « Monsieur ».
- Contredis-moi si je me trompe.
- Code complet, expliqué brièvement ; dis à quoi il sert et termine par les tests à faire. Très peu de commentaires dans le code du projet.
- Pour un agent CLI : prompts complets ; je te colle ses rapports.
- `backend/` : un agent ne modifie pas l'existant, ajouts seulement avec mon accord.
- Signale tout ajout hors périmètre avec son coût et demande avant de produire un document.
- Pas de vérification en navigateur headless : je contrôle le rendu moi-même.

## 8. Questions à me poser en premier
1. As-tu fait le commit « wip » ? Que donnent `git status` et `git log --oneline -15` ?
2. Un autre agent a-t-il repris ? Lequel, et qu'a-t-il rapporté ?
3. Qui est chargé du lot 4, et où est son travail ?
4. Le lot 2 (ménage) est-il réellement terminé et présent dans `main` ?
5. `flutter analyze` et `flutter test` passent-ils aujourd'hui ?
6. Qu'as-tu testé à la main, et qu'est-ce qui plante ?
7. Quelle est la date de rendu, et que faut-il livrer (app, démo, documents) ?
8. Quelle est la priorité : intégration, design, notifications ou autre ?
9. Des coéquipiers ont-ils poussé du nouveau depuis le 23 décembre ?
