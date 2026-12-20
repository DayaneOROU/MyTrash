# Données de démonstration MyTrash

Jeu de données complet pour construire et vérifier les écrans du panneau web et de
l'application mobile : 7 secteurs de Cotonou en contours irréguliers, comptes de tous les
rôles, ~250 signalements répartis sur 30 jours, 8 demandes de changement de secteur et un
journal d'audit cohérent.

## Exécution

```bash
cd backend
php artisan migrate:fresh --seed
```

`DatabaseSeeder` enchaîne : `RoleSeeder` → super administrateur du `.env` → `DayaneSeeder` →
`DemoDataSeeder`. Les données de démonstration ne sont **jamais** créées en production
(`app()->environment('production')`) et le seeder s'arrête de lui-même si elles existent déjà
(repère : `superadmin.demo@example.test`).

Durée mesurée : **~0,8 s** pour la démo, ~7 s pour le `migrate:fresh` complet.

Reproductibilité : graine `mt_srand(20260214)` fixe (mêmes volumes, mêmes choix de personnes
et de secteurs d'un run à l'autre) et insertions par lots de 200. Les **dates sont relatives à
« maintenant »** : le tableau de bord a donc toujours des signalements du jour.

## Comptes

Mot de passe de démonstration : `password` (sauf les comptes de test historiques, inchangés).

| E-mail | Rôle | Secteur | Mot de passe | Doit changer son mot de passe |
|---|---|---|---|---|
| `dayaneorou123@gmail.com` | super_admin | — | `password` | non |
| `superadmin.demo@example.test` | super_admin | — | `password` | non |
| `admin.centre@example.test` | sector_admin | Gbégamey (centre) | `ChangeMe-123` | **oui** |
| `admin.fidjrosse@example.test` | sector_admin | Fidjrossè | `password` | non |
| `admin.haie.vive@example.test` | sector_admin | Haie Vive | `password` | non |
| `admin.cadjehoun@example.test` | sector_admin | Cadjéhoun | `password` | non |
| `admin.ganhi@example.test` | sector_admin | Ganhi | `password` | non |
| `admin.akpakpa@example.test` | sector_admin | Akpakpa | `password` | non |
| `admin.gbegamey@example.test` | sector_admin | Gbégamey | `password` | non |
| `admin.jericho@example.test` | sector_admin | Jéricho | `password` | non |
| `eboueur1@example.test` | collector | Gbégamey | `ChangeMe-123` | oui |
| `menage1@example.test` | household | Gbégamey | `ChangeMe-123` | non |
| `eboueur.<quartier>.<01…06>@example.test` | collector | leur secteur | `password` | non |
| `menage.<quartier>.<01…32>@example.test` | household | leur secteur | `password` | non |

`<quartier>` ∈ `fidjrosse`, `haie.vive`, `cadjehoun`, `ganhi`, `akpakpa`, `gbegamey`, `jericho`.

`admin.centre@example.test` est le seul compte à devoir changer son mot de passe : il sert à
tester la redirection vers `/profile` (middleware `password.changed`).

## Volumes créés

| Table | Volume | Détail |
|---|---|---|
| `sectors` | 7 | Fidjrossè, Haie Vive, Cadjéhoun, Ganhi, Akpakpa, Gbégamey, Jéricho |
| `users` | 241 | 2 super_admin, 8 sector_admin, 34 éboueurs (2 désactivés), 197 ménages (3 désactivés) |
| `reports` | 250 | 55 en attente (22 %), 155 ramassés (62 %), 40 annulés (16 %) ; ≥ 5 par jour sur les 7 derniers jours ; 8 en attente + 8 ramassés aujourd'hui sur les 7 secteurs |
| `sector_change_requests` | 8 | 3 en attente, 3 approuvées (mutation réelle du compte), 2 refusées avec motif |
| `audit_logs` | 61 | 9 types d'événements, étalés sur 30 jours, auteurs et cibles existants |

Les ménages et éboueurs sont **25 à 32 ménages** et **4 à 6 éboueurs** par secteur ; chaque
position (ménage comme éboueur) est tirée à l'intérieur du polygone de son secteur.

## Contours des secteurs

Fichier : `database/data/sectors.geojson` (versionné, lu par le seeder — **aucun appel réseau
au moment du seed**).

- Colonne utilisée : `sectors.boundary`, JSON GeoJSON `Polygon` déjà présent au schéma —
  **aucune migration n'a été nécessaire**.
- Ordre des coordonnées : **`[longitude, latitude]`** (ordre GeoJSON, identique à celui
  documenté dans `docs/API.md`). L'application convertit en `[latitude, longitude]` pour Leaflet.
- Les limites administratives des quartiers de Cotonou ne sont **pas** disponibles en polygones
  dans OpenStreetMap (Nominatim et Overpass ne renvoient que des nœuds `place=neighbourhood`).
  Les contours ont donc été **dessinés** : diagramme de Voronoï des centroïdes OSM réels des
  quartiers, puis déformé de façon déterministe (les sommets partagés par deux secteurs sont
  déplacés à l'identique, ce qui garde les limites jointives). 13 à 139 sommets par secteur,
  rapport aire / aire du rectangle englobant de 0,40 à 0,78 (aucun rectangle).
- **Découpe par la limite terrestre de la commune** : les cellules de Voronoï couvraient une
  emprise rectangulaire qui débordait en mer et sur le lac Nokoué. Elles sont maintenant
  intersectées avec la limite administrative de la commune de Cotonou
  (`database/data/cotonou-boundary.geojson`, relation OSM **2851879**, téléchargée une fois par
  Nominatim, 3 034 sommets). La limite est d'abord simplifiée (Douglas-Peucker, 15 m, 3 034 →
  401 sommets) puis appliquée à **tous** les secteurs, ce qui préserve la jointure entre voisins.
  Le plus grand morceau de chaque intersection est conservé, les trous éventuels sont comblés.
  Surfaces retirées : Fidjrossè −33 %, Haie Vive −30 %, Cadjéhoun −4 %, Ganhi −47 %,
  Akpakpa −32 % (dont un exclave de 0,57 km² écarté), Gbégamey −3 %, Jéricho −16 %.
- Générateurs (outils de développement, exécutés une seule fois) :
  `php database/data/build_sectors_geojson.php` (Voronoï puis appel de l'outil de découpe),
  `database/data/clip_sectors_to_commune.py` (intersection exacte shapely/GEOS).
- Le tirage des positions de comptes dans un polygone utilise un générateur pseudo-aléatoire
  **dédié** (`Random\Engine\Mt19937`), pour que le nombre de tirages rejetés — qui dépend de la
  forme des contours — ne modifie pas les volumes créés par le seeder.

**Attribution obligatoire** : les centroïdes des quartiers et la limite de la commune proviennent
 d'OpenStreetMap — « © contributeurs OpenStreetMap (ODbL) »,
<https://www.openstreetmap.org/copyright>. La mention figure aussi dans les deux fichiers
GeoJSON (`database/data/sectors.geojson`, `database/data/cotonou-boundary.geojson`).

## Ce que les données ne peuvent pas couvrir

- **E-mail vérifié** : la table `users` n'a pas de colonne `email_verified_at` (le modèle
  n'implémente pas `MustVerifyEmail`). Rien à remplir.
- **Commentaire et photo de signalement** : la table `reports` n'expose ni `comment` ni `photo`.
  Aucune valeur de ce type n'est donc créée.
- **Positions d'éboueurs** : il n'existe pas de table de positions. La « dernière position
  connue » de chaque éboueur actif est portée par `users.latitude` / `users.longitude`, à
  l'intérieur de son secteur.
- **Demandes de secteur** : côté API, seuls les éboueurs peuvent créer une demande
  (`POST /api/collector/sector-change-requests`), et l'approbation déplace le compte vers le
  secteur cible. Les 8 demandes de démonstration sont donc émises par des éboueurs ; après
  approbation, le compte est bien dans son nouveau secteur et sa position y est repositionnée.
- **Journal d'audit** : l'application journalise explicitement dans ses contrôleurs
  (`AuditLogger`), sans observer de modèle. Les 61 entrées sont insérées directement, car
  `AuditLogger` écrit toujours à l'instant présent et la table est en ajout seul (triggers MySQL
  qui refusent `UPDATE` et `DELETE`). Les événements reprennent le vocabulaire de l'application
  (`report.created`, `report.collected`, `sector_change_request.approved`, `user.deactivated`…).

## Fichiers

```
database/
├── data/
│   ├── sectors.geojson              # contours versionnés (7 secteurs)
│   └── build_sectors_geojson.php    # générateur (outil de dev, non exécuté au seed)
└── seeders/
    ├── DatabaseSeeder.php           # RoleSeeder → super admin .env → DayaneSeeder → DemoDataSeeder
    ├── DemoDataSeeder.php           # orchestration des données de démonstration
    └── Demo/
        ├── Geometry.php             # point-dans-polygone, tirage dans un polygone, contrôles
        ├── DemoNames.php            # noms, prénoms, adresses et téléphones béninois
        └── DemoWriter.php           # insertions par lots, hachage mémoïsé
```
