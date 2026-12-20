#!/usr/bin/env python
"""
Découpe des secteurs MyTrash par la limite terrestre de la commune de Cotonou.

OUTIL DE DÉVELOPPEMENT — n'est jamais exécuté par le seeder (aucun appel réseau,
aucune dépendance à l'exécution). Appelé par database/data/build_sectors_geojson.php,
qui produit d'abord les cellules de Voronoï « brutes » (database/data/sectors.geojson
avant découpe), puis ce script les intersecte avec la limite de commune téléchargée
depuis OpenStreetMap (database/data/cotonou-boundary.geojson).

Bibliothèque : shapely (GEOS), intersection exacte de polygones concaves
(Sutherland-Hodgman est volontairement écarté : il ne traite que le convexe).

Usage :
    python clip_sectors_to_commune.py <secteurs_bruts.json> <sortie.geojson> \
        <limite_commune.geojson> <rapport.json>
"""

import json
import math
import sys

from shapely.geometry import Polygon, shape
from shapely.validation import explain_validity

# Tolérance de simplification : 15 m convertis en degrés à la latitude de Cotonou
# (1° de latitude ≈ 111 132 m ; 1° de longitude ≈ 110 633 m à 6,365° N).
SIMPLIFY_METERS = 15.0
LAT_DEG_M = 111132.0
LNG_DEG_M = 111320.0 * math.cos(math.radians(6.365))
SIMPLIFY_TOLERANCE = SIMPLIFY_METERS / ((LAT_DEG_M + LNG_DEG_M) / 2)

# Aires exprimées en km², via la même projection locale que le générateur PHP
def km2(geometry):
    return geometry.area * LAT_DEG_M * LNG_DEG_M / 1e6


def to_ring(geometry):
    """Anneau extérieur d'un polygone, arrondi à 6 décimales et fermé."""
    coords = list(geometry.exterior.coords)
    ring = [[round(x, 6), round(y, 6)] for x, y in coords]

    # Fermeture explicite : GeoJSON exige le premier point répété en fin d'anneau
    if ring[0] != ring[-1]:
        ring.append(ring[0])

    # Orientation antihoraire (recommandation RFC 7946 pour l'anneau extérieur)
    signed = 0.0
    for i in range(len(ring) - 1):
        signed += ring[i][0] * ring[i + 1][1] - ring[i + 1][0] * ring[i][1]
    if signed < 0:
        ring.reverse()

    return ring


def fill_ratio(geometry):
    """Rapport aire du polygone / aire de son rectangle englobant."""
    minx, miny, maxx, maxy = geometry.bounds
    box = (maxx - minx) * (maxy - miny)
    return geometry.area / box if box else 0.0


def main():
    raw_path, out_path, commune_path, report_path = sys.argv[1:5]

    # --- Limite de commune (résultat brut Nominatim, champ `geojson`) ---------
    commune_raw = json.load(open(commune_path, encoding='utf-8'))
    if isinstance(commune_raw, list):
        commune = shape(commune_raw[0]['geojson'])
    else:
        commune = shape(commune_raw['geojson'] if 'geojson' in commune_raw else commune_raw)

    if commune.geom_type not in ('Polygon', 'MultiPolygon'):
        raise SystemExit('La limite de commune n’est pas un polygone : %s' % commune.geom_type)

    # --- Simplification de la limite AVANT découpe ---------------------------
    # On simplifie une seule fois la limite de commune, puis on découpe tous les
    # secteurs avec CETTE version : les frontières entre secteurs voisins restent
    # des copies exactes les unes des autres (elles viennent des cellules brutes),
    # et la côte est identique pour tous les secteurs qui la touchent.
    commune_simple = commune.simplify(SIMPLIFY_TOLERANCE, preserve_topology=True)
    if not commune_simple.is_valid:
        commune_simple = commune_simple.buffer(0)

    # La simplification peut déborder vers l'extérieur de la limite brute, dans la
    # limite de la tolérance (≤ 15 m). On ne ré-intersecte PAS avec la limite brute :
    # cela ramènerait les 3 000 sommets d'origine (mesuré : 2 081 points de découpe)
    # et annulerait la simplification. Le débordement côtier reste donc borné à la
    # tolérance, ce que vérifient les contrôles (points hors commune < 0,1 %).

    if commune_simple.geom_type == 'MultiPolygon':
        commune_simple = max(commune_simple.geoms, key=lambda p: p.area)

    # --- Découpe secteur par secteur ----------------------------------------
    raws = json.load(open(raw_path, encoding='utf-8'))
    features = []
    report = {
        'commune': {
            'vertices_before': len(commune.exterior.coords) if commune.geom_type == 'Polygon' else None,
            'vertices_after': len(commune_simple.exterior.coords),
            'area_km2_before': round(km2(commune), 3),
            'area_km2_after': round(km2(commune_simple), 3),
            'simplify_tolerance_deg': round(SIMPLIFY_TOLERANCE, 8),
        },
        'sectors': [],
    }

    for feature in raws['features']:
        props = feature['properties']
        subject = Polygon(feature['geometry']['coordinates'][0])
        clipped = subject.intersection(commune_simple)

        # Morceaux : on ne garde que le plus grand polygone
        if clipped.is_empty:
            raise SystemExit('Intersection vide pour %s' % props['name'])

        pieces = list(clipped.geoms) if clipped.geom_type == 'MultiPolygon' else [clipped]
        pieces = [p for p in pieces if p.geom_type == 'Polygon' and not p.is_empty]
        pieces.sort(key=lambda p: p.area, reverse=True)

        largest = pieces[0]

        # Trous éventuels (étangs, lagune) : on garde l'anneau extérieur seul
        holes = len(largest.interiors)
        if holes:
            largest = Polygon(largest.exterior)

        ring = to_ring(largest)
        polygon = Polygon(ring)

        before = km2(subject)
        after = km2(polygon)
        dropped = [
            {'area_km2': round(km2(p), 4), 'share_pct': round(100 * km2(p) / before, 1)}
            for p in pieces[1:]
        ]

        report['sectors'].append({
            'name': props['name'],
            'code': props['code'],
            'area_km2_before': round(before, 3),
            'area_km2_after': round(after, 3),
            'loss_pct': round(100 * (1 - after / before), 1),
            'vertices': len(ring) - 1,
            'fill_ratio': round(fill_ratio(polygon), 3),
            'holes_removed': holes,
            'dropped_pieces': dropped,
            'valid': polygon.is_valid,
            'validity': explain_validity(polygon) if not polygon.is_valid else 'ok',
        })

        features.append({
            'type': 'Feature',
            'properties': {
                'name': props['name'],
                'code': props['code'],
                'description': props.get('description'),
            },
            'geometry': {'type': 'Polygon', 'coordinates': [ring]},
        })

    # --- Contrôle de jointure : union vs somme des aires ---------------------
    polys = [Polygon(f['geometry']['coordinates'][0]) for f in features]
    union = polys[0]
    for p in polys[1:]:
        union = union.union(p)

    report['join'] = {
        'sum_area_km2': round(sum(km2(p) for p in polys), 4),
        'union_area_km2': round(km2(union), 4),
        'overlap_area_km2': round(sum(km2(p) for p in polys) - km2(union), 6),
        'outside_commune_km2': round(km2(union.difference(commune_simple)), 6),
        'commune_uncovered_km2': round(km2(commune_simple.difference(union)), 4),
    }

    # --- Écriture ------------------------------------------------------------
    collection = {
        'type': 'FeatureCollection',
        'attribution': '© contributeurs OpenStreetMap (ODbL) — centroïdes des quartiers et limite de '
                       'la commune de Cotonou (relation OSM 2851879) ; contours découpés pour la démo',
        'source_centroids': 'Nœuds OSM place=neighbourhood (Nominatim, 2026-12-19)',
        'source_commune': 'Relation OSM 2851879 — Cotonou, Littoral, Bénin (Nominatim, 2026-12-20)',
        'processing': 'Intersection shapely/GEOS avec la limite de commune simplifiée '
                      '(Douglas-Peucker %.0f m), plus grand morceau conservé, trous comblés' % SIMPLIFY_METERS,
        'features': features,
    }

    with open(out_path, 'w', encoding='utf-8') as handle:
        json.dump(collection, handle, ensure_ascii=False, indent=2)
        handle.write('\n')

    with open(report_path, 'w', encoding='utf-8') as handle:
        json.dump(report, handle, ensure_ascii=False, indent=2)

    print('Découpe terminée : %d secteurs écrits dans %s' % (len(features), out_path))


if __name__ == '__main__':
    main()
