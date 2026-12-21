# Rapport — tracé routier de `GET /api/collector/route`

## Objectif

Ajouter le tracé routier réel à la tournée de l'éboueur, sans changer l'ordre des étapes ni
les champs existants (les distances restent à vol d'oiseau).

## Implémentation

| Fichier | Rôle |
|---|---|
| `backend/app/Services/RoadRoute.php` | appel openrouteservice + découpage + repli |
| `backend/app/Http/Controllers/Api/Collector/RouteController.php` | ajoute `geometry` et `mode` à la réponse |
| `backend/config/services.php` | bloc `ors` (`key`, `endpoint`), clé lue depuis `ORS_API_KEY` |
| `backend/.env.example` | `ORS_API_KEY=` (vide) |
| `backend/tests/Feature/Collector/RouteTest.php` | 5 tests avec `Http::fake` |
| `backend/docs/API.md` | §5.3 et §9.16 mis à jour |

- Endpoint : `POST https://api.heigit.org/openrouteservice/v2/directions/driving-car/geojson`
  (`api.openrouteservice.org` étant coupé, remplacé par `api.heigit.org`).
- En-têtes : `Authorization: <clé>` (sans `Bearer`) et `Accept: application/geo+json`
  — le point d'entrée `/geojson` répond **406** avec `Accept: application/json`.
- Coordonnées envoyées en `[longitude, latitude]`, renvoyées en `[latitude, longitude]`.
- Ordre du tracé : point de départ puis les étapes dans l'ordre calculé.

## Limites et découpage

D'après la documentation officielle (Hosted API Restrictions et plans HeiGIT) :

| Contrainte | Valeur |
|---|---|
| Points par requête (Directions) | **50** |
| Distance maximale par requête | 6 000 km |
| Quota plan Standard | 2 000 requêtes/jour, 40/minute |

Les points sont donc envoyés par lots de 49 étapes (plus le point de jonction), chaque lot
repartant du dernier point du précédent ; les tronçons sont recollés en supprimant le point
dupliqué. Au-delà de 49 étapes, plusieurs appels sont donc émis.

## Robustesse

- Budget total **10 s** : chaque appel reçoit le temps restant (`timeout`), plus de 5 s de
  `connectTimeout` au premier ; un lot qui ne tient pas dans le budget annule le tracé.
- Toute anomalie (statut non 2xx dont 429/403, clé absente, exception réseau, JSON inattendu)
  → `mode: "approximate"` et `geometry` en segments droits (départ + étapes). Jamais de 500.
- Sans étape : aucun appel externe, `mode: "approximate"`, `geometry: []`.

## Vérifications

- `php artisan test tests/Feature/Collector/RouteTest.php` → **5 tests, 33 assertions, OK**
  (succès, découpage >50 points, échec 429, clé absente, sans étape) ; suite complète : 7 tests OK.
- Essai réel avec les positions de démonstration de Fidjrossè (Cotonou) via HTTP :
  `mode: "road"`, 431 points de tracé, 15 étapes, **~2,6 s** de bout en bout.

## Sécurité

La clé n'est lue que par `config('services.ors.key')`, jamais journalisée ni renvoyée dans la
réponse ; `.env` reste ignoré par git et `.env.example` ne contient qu'une valeur vide.
