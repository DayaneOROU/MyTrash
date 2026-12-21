# Rapport — Nettoyage des commentaires et audit des modèles Dart

- Périmètre mobile retenu : **ménage**, **éboueur**, **admin de secteur**. Le super admin reste sur le web.
- Référence : `backend/docs/API.md`. Contrôle croisé avec `routes/api.php`, les contrôleurs de `app/Http/Controllers/Api/` et `app/Http/Resources/UserResource.php`.
- Aucune modification n'a été apportée à `backend/` (ce rapport vit désormais dans `docs/`, à la racine ; les prochains rapports y vont aussi).

### État après application des décisions (audit validé)

- **4 modèles supprimés** : `audit_log_entry.dart`, `sector_change_request_admin_view.dart`, `user_ref.dart`, `by_sector.dart` → `mobile/lib/models/` passe de 40 à **36 fichiers**.
- `AdminStats` ne porte plus que les 4 compteurs du secteur : champ `bySector`, import `by_sector.dart`, getter `hasPerSectorBreakdown` et tests associés retirés.
- Tests liés aux 4 modèles supprimés retirés ; `mobile/test/widget_test.dart` (vide) supprimé ; `unnecessary_underscores` corrigé dans `main.dart`.
- Vérification : `flutter analyze` → **No issues found!** ; `flutter test` → **+50 : All tests passed!**

---

## 1. Nettoyage des commentaires

### Méthode

Suppression mécanique de **tous** les commentaires (`//`, `///`, `/* */`), y compris les doc-comments, avec un analyseur qui respecte les chaînes Dart (simples, doubles, triples, raw) pour ne jamais toucher au contenu des littéraux ni au `//` des URL.
Réintroduction ensuite de **11 commentaires seulement**, un par ligne, réservés aux pièges non déductibles du code.

### Preuve d'absence de modification de code

Un script de contrôle a re-tiré les commentaires des fichiers **avant** (copie de sauvegarde) et **après** nettoyage, puis a comparé ligne par ligne le code restant (espaces de fin et lignes vides ignorés) :

```
fichiers avec code modifie: 0
commentaires restants: 11
```

Les deux commandes de vérification (section 3) confirment également que le code compile et que les 56 tests passent à l'identique.

### Volume

| Mesure | Avant | Après |
|---|---|---|
| Lignes totales (`mobile/lib` + `mobile/test`) | 4 045 | 3 052 |
| Commentaires | ~1 100 | 11 |
| Modèles dans `lib/models/` | 40 | 36 |

### Fichiers nettoyés (47, dont 4 modèles supprimés depuis)

`lib/core/config/api_config.dart`, `lib/core/network/api_client.dart`, `lib/core/network/api_exception.dart`, `lib/core/network/token_storage.dart`, `lib/core/theme/app_theme.dart`, `lib/main.dart`, puis les 40 fichiers de `lib/models/` :

`admin_stats.dart`, `admin_user.dart`, `audit_log_entry.dart`, `auth_response.dart`, `by_sector.dart`, `change_request_status.dart`, `collect_result.dart`, `collector_location_response.dart`, `collector_ref.dart`, `current_sector.dart`, `daily_report_point.dart`, `device_platform.dart`, `device_token.dart`, `geo_position.dart`, `household.dart`, `household_contact.dart`, `household_location_response.dart`, `household_summary.dart`, `json_utils.dart`, `map_marker.dart`, `map_marker_color.dart`, `page_meta.dart`, `register_response.dart`, `report.dart`, `report_admin_view.dart`, `report_collector_view.dart`, `report_status.dart`, `route_response.dart`, `route_start.dart`, `route_step.dart`, `sector.dart`, `sector_boundary.dart`, `sector_change_request.dart`, `sector_change_request_admin_view.dart`, `sector_ref.dart`, `temporary_password_response.dart`, `user.dart`, `user_ref.dart`, `user_role.dart`, `validation_error.dart`,

ainsi que `test/models_test.dart`.
`test/widget_test.dart` est un fichier **vide (0 octet)** : rien à nettoyer (voir section 4, point bloquant).

### Les 11 commentaires conservés

| Fichier | Commentaire | Justification |
|---|---|---|
| `core/config/api_config.dart` | `// 10.0.2.2 est l'hôte tel que vu depuis l'émulateur Android.` | adresse non déductible du code |
| `models/geo_position.dart` | `// GeoJSON impose [longitude, latitude] : l'inverse de Leaflet.` | piège d'ordre des coordonnées |
| `models/json_utils.dart` | `// round() de PHP rend un float : 105.0 arrive pour un entier attendu.` | explique la tolérance `num` de `_toInt` |
| `models/report_collector_view.dart` | `// L'API nomme ici created_at ce que la base appelle reported_at.` | renommage invisible côté Dart |
| `models/household.dart` | `// Envoyés par la vue détail seulement, absents de la liste (API.md §9.9).` | explique la nullabilité |
| `models/register_response.dart` | `// Contrairement à login, l'inscription n'envoie pas must_change_password à la racine.` | asymétrie du contrat |
| `models/map_marker.dart` | `// Miroir de hasPendingReport, jamais incohérent côté serveur.` | redondance volontaire |
| `models/validation_error.dart` | `// Absent sur certains 422 métier levés par invalid(msg, [], 422).` | explique `errors` nullable |
| `models/admin_stats.dart` | `// Envoyé uniquement à un super_admin : reste null pour un sector_admin.` | explique `bySector` nullable |
| `models/current_sector.dart` | `// /api/sector ne renvoie que ces 4 champs : plus pauvre que Sector (API.md §9.11).` | évite la confusion avec `Sector` |
| `models/sector_boundary.dart` | `// Le serveur normalise toujours en Polygon réduit à l'anneau extérieur.` | forme imposée côté Laravel |

---

## 2. Audit des modèles

Colonnes : **Rôle(s) mobile(s)** = `M` ménage, `E` éboueur, `AS` admin de secteur, `—` aucun endpoint accessible dans le périmètre mobile (réservé au super admin).

| Fichier | Endpoint(s) | Rôle(s) mobile(s) | Verdict | Raison |
|---|---|---|---|---|
| `admin_stats.dart` | `GET /api/admin/stats` | AS | garder | Seul modèle des 4 compteurs du tableau de bord de secteur. |
| `admin_user.dart` | `GET/POST/PUT /api/admin/users`, `/{id}`, `activate`, `deactivate`, `DELETE`, `reset-password` | AS | garder | Gestion des éboueurs par l'admin de secteur (§6.4). |
| `audit_log_entry.dart` | `GET /api/admin/audit-logs` | — | **supprimer** | Route réservée au super admin : aucun écran mobile ne la consomme. |
| `auth_response.dart` | `POST /api/auth/login` | M, E, AS | garder | Réponse du login pour les trois rôles mobiles. |
| `by_sector.dart` | `GET /api/admin/stats` (`by_sector`) | — | **supprimer** | Bloc renvoyé uniquement au super admin (§6.1). |
| `change_request_status.dart` | `GET/POST /api/collector/sector-change-requests` | E | garder | Enum `status` de `sector_change_request.dart`. |
| `collect_result.dart` | `POST /api/collector/reports/{id}/collect` | E | garder | Forme courte spécifique du ramassage (§9.25). |
| `collector_location_response.dart` | `POST /api/collector/location` | E | garder | Seule réponse contenant `expires_in_minutes`. |
| `collector_ref.dart` | `report.collector`, `decided_by` (ménage + admin) | M, E, AS | garder | Objet `{id, name}` réutilisé par plusieurs vues. |
| `current_sector.dart` | `GET /api/sector` | M, E, AS | garder | 4 champs seulement, non couverts par `Sector`. |
| `daily_report_point.dart` | `GET /api/admin/reports/series` | AS | garder | Série quotidienne du tableau de bord de secteur. |
| `device_platform.dart` | `POST /api/device-tokens` | M, E, AS | garder | Enum `platform` exigé par l'API. |
| `device_token.dart` | `POST /api/device-tokens` | M, E, AS | garder | Upsert du jeton de notification au login. |
| `geo_position.dart` | `boundary` de `/api/sector` et `/api/admin/sectors` | M, E, AS | garder | Sommet GeoJSON typé, évite l'inversion latitude/longitude. |
| `household.dart` | `GET /api/admin/households`, `/{id}` | AS | garder | Liste et détail des ménages du secteur. |
| `household_contact.dart` | `GET /api/collector/reports`, `GET /api/collector/route` | E | garder | `{name, phone}` **sans id**, incompatible avec les autres formes. |
| `household_location_response.dart` | `PATCH /api/household/location` | M | garder | Réponse dédiée de la mise à jour de position. |
| `household_summary.dart` | `GET /api/admin/reports` (`household`) | AS | garder | `{id, name, email, phone}` propre à la vue admin. |
| `json_utils.dart` | — (support) | M, E, AS | garder | Helpers de parsing + exceptions, utilisés par tous les modèles. |
| `map_marker.dart` | `GET /api/collector/map`, `GET /api/admin/map` | E, AS | garder | Ménage géolocalisé coloré, non paginé. |
| `map_marker_color.dart` | `GET /api/collector/map`, `GET /api/admin/map` | E, AS | garder | Enum `green`/`red` (§8.5). |
| `page_meta.dart` | toutes les listes paginées | M, E, AS | garder | Bloc `meta` identique partout (§9.21). |
| `register_response.dart` | `POST /api/auth/register` | M | garder | Réponse sans `must_change_password` à la racine. |
| `report.dart` | `/api/household/reports*`, `/status` | M | garder | Vue ménage : `reported_at`, `collector` nullable. |
| `report_admin_view.dart` | `GET /api/admin/reports` | AS | garder | Vue admin : `status`, `household` avec id/email. |
| `report_collector_view.dart` | `GET /api/collector/reports` | E | garder | Vue éboueur : `distance_m`, `created_at`, sans `status`. |
| `report_status.dart` | `report.status`, `collect_result.status` | M, E, AS | garder | Enum `pending`/`collected`/`cancelled` (§8.2). |
| `route_response.dart` | `GET /api/collector/route` | E | garder | Enveloppe `start`/`steps`/`count`/`total_m`. |
| `route_start.dart` | `GET /api/collector/route` (`start`) | E | garder | Objet `{latitude, longitude}` distinct d'un point GeoJSON. |
| `route_step.dart` | `GET /api/collector/route` (`steps[]`) | E | garder | Étape ordonnée avec `distance_from_previous_m`. |
| `sector.dart` | `GET /api/admin/sectors`, `/{id}` | AS | garder | Vue admin avec `boundary`, `users_count`, `reports_count`. |
| `sector_boundary.dart` | `boundary` de `/api/sector` et `/api/admin/sectors` | M, E, AS | garder | Contour GeoJSON typé, aussi sérialisé en écriture. |
| `sector_change_request.dart` | `/api/collector/sector-change-requests` | E | garder | Vue éboueur sans `user`. |
| `sector_change_request_admin_view.dart` | `/api/admin/sector-change-requests*` | — | **supprimer** | Routes réservées au super admin (§6.7). |
| `sector_ref.dart` | `user.sector`, `map.sector`, `GET /api/collector/sectors`, etc. | M, E, AS | garder | Forme courte `{id, name, code}` réutilisée partout. |
| `temporary_password_response.dart` | `POST /api/admin/users`, `.../reset-password` | AS | garder | Un administrateur de secteur crée des éboueurs et lit le mot de passe provisoire. |
| `user.dart` | `POST /api/auth/login`, `/register`, `GET /api/auth/me`, `/change-password` | M, E, AS | garder | Profil renvoyé par toutes les routes d'authentification. |
| `user_ref.dart` | `sector-change-request.user`, `auditLog.actor` | — | **supprimer** | Ses deux seuls consommateurs sont les deux vues super admin ci-dessus. |
| `user_role.dart` | `user.role`, `adminUser.role`, `auditLog.actor_role` | M, E, AS | garder | Enum des 4 rôles (§8.1). |
| `validation_error.dart` | corps des 422 | M, E, AS | garder | `message` + `errors` exploités par `ApiClient`. |

### Bilan

- **32 garder**, **4 supprimer (appliqué)**, **0 fusionner**.
- Suppressions effectuées : `audit_log_entry.dart`, `sector_change_request_admin_view.dart`, puis `user_ref.dart` (plus aucun consommateur), puis `by_sector.dart` avec le champ `bySector` de `AdminStats`.

### Fusions examinées et écartées

Aucune fusion n'a été retenue : toutes les candidates ajouteraient des champs nullables ou casseraient une forme JSON distincte.

| Paire examinée | Obstacle |
|---|---|
| `CurrentSector` + `Sector` | `users_count`, `reports_count`, `created_at` absents de `/api/sector` → 3 nullables de plus. |
| `SectorChangeRequest` + `SectorChangeRequestAdminView` | `user` deviendrait nullable ; la vue admin est hors périmètre mobile. |
| `User` + `AdminUser` | `AdminUser` ajoute `created_by`/`created_at`, `User` ajoute `latitude`/`longitude`/`address_note` → 5 nullables de plus. |
| `CollectorRef` + `UserRef` | `email` deviendrait nullable pour un objet qui n'en a jamais. |
| `HouseholdContact` + `HouseholdSummary` | `id` et `email` deviendraient nullable. |
| `RouteStart` + `GeoPosition` | mêmes champs mais JSON différent (objet nommé vs tableau ordonné). |
| `Report` + `ReportCollectorView` + `ReportAdminView` | `reported_at`/`created_at`, `household` avec ou sans `id`, `status` absent : API.md §9.25 interdit explicitement la réutilisation. |
| `AuthResponse` + `RegisterResponse` | `must_change_password` deviendrait nullable à la racine. |
| `HouseholdLocationResponse` + `CollectorLocationResponse` | `sector` vs `expires_in_minutes` : aucune compatibilité. |

---

## 3. Résultats des vérifications

| Commande | Résultat |
|---|---|
| `flutter analyze` (dans `mobile/`) | **No issues found!** (0 erreur, 0 avertissement). |
| `flutter test` (suite complète) | **`+50 : All tests passed!`** — le blocage dû à `test/widget_test.dart` vide a disparu avec sa suppression. |
| `flutter test test/models_test.dart` | **`+50 : All tests passed!`** |

---

## 4. Incohérences entre `API.md` et le code Laravel

| # | API.md | Code Laravel | Conséquence côté Dart |
|---|---|---|---|
| 1 | §9.9 `Household` : `reports_count` et `last_login_at` typés « Nullable : non » **et** marqués « détail uniquement » (contradictoire). | `Admin\HouseholdController::serialize()` ne les ajoute que si `$detailed = true`. | Champs typés `int?` / `DateTime?` ; null dans la liste. |
| 2 | §9.7 `distance_m` annoncé `int`. | `Collector\ReportController` utilise `round(GeoDistance::meters(...))`, qui rend un `float` PHP → le JSON peut contenir `105.0`. | `readInt` accepte `int`, `double` entier et `String` numérique. |
| 3 | §9 listant 25 modèles est incomplet. | `GET /api/admin/reports/series` (§6.2) et `GET /api/sector` (§7.0) existent mais n'ont pas de modèle décrit. | Modèles `DailyReportPoint` et `CurrentSector` créés. |
| 4 | §12.3 : « 44 endpoints, toutes les routes de `routes/api.php` sont couvertes ». | `routes/api.php` contient aussi `reports/series`, soit **45** routes. | Sans impact. |
| 5 | §6.4 : l'exemple `GET /api/admin/users/6` renvoie `"id": 7`. | `Admin\UserController::show()` renvoie l'id demandé. | Coquille de documentation ; aucune incidence sur le modèle. |
| 6 | §9.12/§9.13 : `decided_by` décrit comme « `CollectorRef`-like ». | Le décideur est un administrateur (`User`), jamais un éboueur. | Champ typé `CollectorRef?` (structure `{id, name}` identique), nom trompeur. |
| 7 | §9.13 : ordre des clés `…, decision_note, decided_by, decided_at, …`. | `Admin\SectorChangeRequestController::serialize()` envoie `decided_by` **avant** `decided_at`. | Ordre JSON sans effet sur le parsing. |
| 8 | §9.2/§9.3 : `must_change_password` présent à la racine au login mais absent à l'inscription. | `AuthController::register()` ne l'ajoute pas à la racine (déjà signalé en §12.5 n°7). | Deux classes distinctes ; pas d'héritage commun. |
| 9 | §9.18 : `by_sector` « *(absent)* » pour un `sector_admin`. | `Admin\StatsController` n'ajoute la clé que pour un `super_admin`. | Modèle nullable lu via `readListOrNull`. |
| 10 | §9.5 : `Report.sector` nullable. | `Household\ReportController::serialize()` renvoie `null` seulement si le secteur est absent (suppression logique du secteur). | Champ conservé nullable. |
| 11 | §5.2 : le ramassage renvoie `collected_by`. | `Collector\ReportController::collect()` renvoie bien `collected_by` = id de l'éboueur, sans `household` ni coordonnées. | Modèle `CollectResult` séparé de `Report`. |
| 12 | §1.3 : format de succès `{message, data}` ; §12.5 n°1 : `GET /api/auth/me` fait exception. | `AuthController::me()` renvoie `{"user": …}` sans `message`/`data`. | Le service appelant doit lire la clé racine `user`. |
| 13 | §6.2 `reports/series` : `days` limité à 7 ou 30. | `ReportController::series()` valide `Rule::in([7, 30])`. | Conforme ; aucune contrainte côté modèle. |
| 14 | §12.4 « 429 register » : ligne classée « non testé » mais colonne « Testé : oui » (contradiction interne). | `throttle:register` renvoie le même corps 429 que `login`. | Sans impact. |
| 15 | §9.10 : `created_by` = « **nom** du créateur ». | `$user->creator?->name`. | Champ typé `String?`, pas un id. |
