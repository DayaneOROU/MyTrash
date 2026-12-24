# Rapport de refonte visuelle — rôle Éboueur

> Branche : `design/refonte` · Date : 24 décembre 2026
> Périmètre : `mobile/` et `docs/` uniquement — aucun fichier `backend/` modifié.
> Commit : rien n'est commité.

---

## 0. Référence visuelle et informations manquantes

- **Référence visuelle introuvable** : `docs/design/eboueur.png` n'existe pas dans le dépôt
  (`docs/` ne contient que `LIVRABLE.md` et `RAPPORT_REFONTE_MENAGE.md`). La refonte s'appuie
  donc sur le thème existant, `FloatingNavBar`, `ProfileRow` et le rapport de refonte ménage.
- **« Ramassées aujourd'hui » masquée** : aucun endpoint `collector` ne fournit ce compteur.
  Seul `GET /api/admin/stats` expose `collected_today`, route interdite au rôle `collector`.
  La carte verte n'est donc pas affichée ; seule la carte rouge « À ramasser » (issue de
  `/api/collector/route`) est visible. À réactiver dès qu'un compteur éboueur existera côté API.
- **Repère (adresse / point de repère) masqué** : `/api/collector/route`, `/api/collector/reports`
  et `/api/collector/map` ne renvoient ni `address_note` ni adresse ni géocodage inverse. Aucun
  repère n'est affiché sur la prochaine poubelle ni sur les cartes de la liste.
- **Téléphone masqué si absent** : `household.phone` est nullable dans le contrat (§5.3) ; la
  ligne téléphone de la feuille du bas n'apparaît que s'il est renseigné.

## 1. Navigation

- `CollectorShell` utilise désormais `TabShell(floatingNavBar: true)` avec 4 onglets :
  **Accueil**, **Poubelles**, **Carte**, **Profil**.
- Un `RouteProvider` unique est fourni au niveau de `CollectorShell` : Accueil, Poubelles et Carte
  lisent tous **le même `/api/collector/route`**, donc le même ordre, les mêmes numéros `step` et
  les mêmes distances. Un ramassage ou un « Recalculer » met à jour les trois onglets.
- `TabShellScope` permet aux boutons « Démarrer l'itinéraire » et « Voir la carte » d'ouvrir
  l'onglet Carte.

## 2. Distances — ce que mesure chaque valeur

Toutes les distances affichées côté éboueur proviennent du champ `distance_from_previous_m` de
`/api/collector/route` (et non de `distance_m` de `/api/collector/reports`, qui n'est pas dans le
même ordre) :

- **Arrêt n° 1** : distance entre le point de départ de la tournée (la position de l'éboueur au
  moment du calcul) et la première poubelle → libellé **« depuis vous »**.
- **Arrêts n° 2 et suivants** : distance entre l'arrêt précédent et l'arrêt courant → libellé
  **« depuis l'arrêt précédent »**.

La liste précise ce point sous le titre ; chaque carte indique aussi le libellé court
« depuis vous » / « depuis l'arrêt préc. ».

## 3. Écrans

### Accueil (`collector_home_screen.dart`, nouveau)
- « Bonjour, prénom » (premier mot du `name` réel) + pastille secteur.
- Carte rouge « À ramasser » avec `count` de la tournée. Carte verte « Ramassées aujourd'hui »
  masquée (voir §0). Pas de cloche de notification.
- Carte « Prochaine poubelle » : numéro, nom du ménage, distance depuis l'éboueur, bouton
  « Démarrer l'itinéraire » qui ouvre l'onglet Carte. Repère masqué.
- Aperçu carte du secteur (même fond OSM, marqueurs rouges numérotés, tracé bleu, position
  éboueur) avec bouton « Voir la carte ». `RefreshIndicator` et états chargement/erreur conservés.

### Poubelles pleines (`collector_reports_screen.dart` + `collect_button.dart`)
- Titre « Poubelles pleines » + « N à ramasser » + rappel de l'unité des distances.
- Cartes compactes : numéro dans un rond rouge, nom, ancienneté réelle calculée depuis
  `created_at` (« il y a 2 h »), distance à droite. Plus de gros bouton par carte.
- Toucher une carte ouvre une feuille du bas : numéro, nom, distance, ancienneté, téléphone
  (si renseigné) et bouton « Ramassé » avec dialogue de confirmation.
- État vide soigné (cercle vert, coche, « Tout est ramassé »).
- Ancien provider paginé `/collector/reports` supprimé : la liste suit la tournée.

### Carte (`collector_map_screen.dart` + `map/widgets/route_map.dart`)
- Plein écran dans l'onglet, sans AppBar.
- Marqueurs **rouges numérotés** (numéro `step`), **tracé bleu**, position de l'éboueur mise en
  avant (pastille bleue à halo + camion).
- Bouton rond flottant « Recalculer » (icône rafraîchir, spinner pendant le recalcul).
- Feuille rétractable (`DraggableScrollableSheet`) au-dessus de la barre flottante : prochain
  arrêt + « Ramassé », tirer pour déplier et voir les autres arrêts (chacun avec sa distance et
  un bouton « Ramassé » compact). Bandeau « Itinéraire approximatif » conservé si `mode` vaut
  `approximate`.

### Profil (`collector_profile_screen.dart`, nouveau)
- Même structure que le profil ménage : rôle puis nom, lignes `ProfileRow` pour **Secteur**
  (puce « Changer » → `SectorChangeScreen`), **E-mail**, **Téléphone**, **Modifier mon profil**,
  **Mot de passe**, puis **Se déconnecter** en texte rouge.
- **Bug « Chargement… » corrigé** : l'ancien `CollectorProfileSection` affichait un
  `FutureBuilder` « Chargement… » sous le secteur en attendant `sector-change-requests`, ce qui
  pouvait rester bloqué (future en attente ou en erreur). Le composant est supprimé ; le profil
  n'a plus de placeholder asynchrone et le changement de secteur s'ouvre directement.

## 4. Fichiers supprimés (remplacés)

- `collector_profile_section.dart`
- `collector_reports_provider.dart`
- `collector/widgets/report_tile.dart`
- `map/widgets/stop_tile.dart`

## 5. Non-régression

- Admin, ménage, connexion/inscription : aucun changement de code (thème partagé inchangé).
- `backend/` : aucun fichier modifié.
- `flutter analyze` : **No issues found!**
- `flutter test` : **56/56 passent** (52 existants + 4 nouveaux tests sur `formatDistance` et
  `formatAgo`).
- Aucune vérification visuelle sur émulateur/navigateur : à contrôler manuellement (barre
  flottante 4 onglets, feuille rétractable au-dessus de la barre, rendu des marqueurs).
