# Rapport de refonte visuelle — rôle Ménage

> Branche : `design/refonte` (depuis `main`) · Date : 24 décembre 2026
> Périmètre : `mobile/` uniquement — aucun fichier `backend/` touché.
> Commit : en attente de validation — rien n'est commité ni fusionné.

---

## 1. Thème centralisé (`lib/core/theme/app_theme.dart`)

| Couleur | Valeur |
|---|---|
| Vert principal | `#1B5E20` |
| Vert clair | `#EEF5EA` |
| Fond | `#F6F9F4` |
| Texte | `#14210F` |
| Texte secondaire | `#526052` |
| Attente | `#8A5300` / fond `#FBEBCB` |
| Annulé / danger | `#9B1C1C` / fond `#FBE0DE` |

- Police **Nunito 400 et 800** embarquée dans `assets/fonts/` (2 fichiers TTF) et déclarée dans `pubspec.yaml` avec leur graisse. Application globale via `ThemeData(fontFamily: 'Nunito')`.
- Cartes blanches, rayon **22**, ombre légère (`cardTheme`).
- Fenêtres de dialogue rayon 22, boutons rayon 16, snackbars flottants, champs remplis en blanc.

Le thème étant global, les autres rôles héritent des nouvelles couleurs d'accent et de la police ; leurs écrans n'ont pas été redessinés.

## 2. Barre de navigation flottante

- Nouveau composant réutilisable `core/widgets/floating_nav_bar.dart` : hauteur **68**, rayon **34**, marges **24** gauche/droite, **22** en bas + `SafeArea`, fond blanc, ombre douce.
- Onglet actif : pastille verte avec icône et libellé. Inactifs : icône seule avec `Tooltip`.
- Branché via un drapeau `TabShell(floatingNavBar: true)` **uniquement pour le ménage** (`household_shell.dart`) ; éboueur et admin gardent l'ancienne `NavigationBar`.
- La barre occupe le slot `bottomNavigationBar` du Scaffold : le contenu défile au-dessus de la zone réservée et n'est jamais caché derrière.

## 3. Écrans ménage

### Accueil (`household_home_screen.dart`)
- En-tête « Bonjour, » + nom du ménage, pastille de secteur.
- **État libre** : gros bouton rond vert **220** avec halo **290**, icône poubelle, « Poubelle pleine ? » / « Touchez le bouton pour la signaler ». La boîte de confirmation d'origine est conservée ; le succès reste un simple message (`SnackBar`), aucun écran de confirmation.
- **État en attente** : même structure en orange, icône horloge, « Ramassage en attente » + date réelle du signalement (`Signalé le jj/mm/aaaa hh:mm`), bouton « Annuler mon signalement » (confirmation conservée). Le bouton d'envoi n'existe pas dans cet état et la garde `busy` du provider interdit tout double envoi.
- État « position manquante » conservé : carte invitant à définir le domicile (navigation inchangée vers `HouseholdLocationScreen`, rechargement au retour).
- Bandeau d'erreur d'action (409/validation position) conservé ; `RefreshIndicator`, états chargement/erreur avec réessai conservés.
- Supprimés (deviennent inutiles) : `widgets/report_button.dart`, `widgets/pending_card.dart`.

### Historique (`household_history_screen.dart` + `widgets/report_tile.dart`)
- Une carte par signalement : icôneColorée dans une pastille (horloge = en attente, coche = ramassé, croix = annulé), **date** en gras, **heure** en dessous, badge de statut à droite (En attente / Ramassé / Annulé).
- Nouveau badge dédié `widgets/report_status_badge.dart` aux couleurs du thème. Le `StatusChip` partagé avec l'admin n'a pas été touché.
- Lignes secondaires conservées (date de ramassage, collecteur). États vide / chargement / erreur / « Charger plus » conservés.

### Profil (`profile_screen.dart` + `widgets/household_profile_section.dart`)
- `ProfileScreen` accepte désormais `showRole` et `showSector` (défaut `true` → éboueur et admin inchangés). Pour le ménage : nom + initiales, carte **e-mail + téléphone**, plus de ligne Rôle ni de secteur répété.
- Carte « Mon domicile » : secteur en sous-titre, repère d'adresse, bouton **« Changer »** (navigation vers l'écran de domicile inchangée). Les **coordonnées GPS brutes n'apparaissent plus**.
- Boutons conserver : modifier le profil, changer le mot de passe, se déconnecter (confirmations d'origine).

## 4. Bug des chiffres espacés sur Flutter web

**Cause confirmée.** Avant la refonte, aucune police n'était déclarée : le bloc `fonts:` du `pubspec.yaml` était entièrement commenté et `ThemeData` ne définissait pas de `fontFamily`. Sur Android, le moteur utilise Roboto (embarquée) ; sur web, sans police embarquée, le rendu passe par la pile de polices système du navigateur, dont les glyphes de chiffres ont une chasse plus large que Roboto d'où des chiffres espacés.

**Correctif.** Nunito est embarquée (`assets/fonts/Nunito-Regular.ttf`, `Nunito-ExtraBold.ttf`) et déclarée par graisse dans le `pubspec.yaml`, appliquée par `ThemeData(fontFamily: 'Nunito')`. Tous les glyphes — chiffres compris — proviennent désormais de la même police embarquée sur Android et web. Aucun autre `fontFamily` codé en dur dans le code (vérifié par recherche, seules des références à `AppTheme.fontFamily` existent). Le rendu web réel reste à confirmer visuellement.

## 5. Non-regression

- Appels API, navigation, annulation, changement de domicile, modification du profil, mot de passe, déconnexion : intacts (méthodes provider/service inchangées).
- `flutter analyze` : **No issues found!**
- `flutter test` : **52/52 passent**.
- Eboueur, admin, écrans communs (connexion, inscription) : aucune modification de code, seulement le thème global (couleurs d'accent + police).
- Aucune nouvelle dépendance : seulement des assets de police.

## 6. À valider visuellement

Pas de vérification en navigateur/émulateur exécutée par cet agent : contrôler sur émulateur Android et sur web (Chrome) l'accueil libre/en attente, la barre flottante (pastille active, tooltips), l'historique et la fiche profil, ainsi que l'alignement des chiffres sur web.
