<?php

/*
 * Générateur des contours de secteurs de démonstration — OUTIL DE DÉVELOPPEMENT.
 *
 * Ce script n'est pas exécuté par le seeder : il a servi UNE fois à produire
 * database/data/sectors.geojson, qui est versionné. Le seeder lit ce fichier
 * (aucun appel réseau, aucune géométrie calculée à l'exécution du seed).
 *
 * Méthode : OSM ne possède pas de polygones pour les quartiers de Cotonou
 * (uniquement des nœuds `place=neighbourhood`, vérifié via Nominatim puis
 * Overpass). Les contours sont donc dessinés ici : diagramme de Voronoï des
 * centroïdes OSM réels, découpé dans une emprise couvrant le sud de Cotonou,
 * puis déformé (sommets partagés déplacés de la même façon par les secteurs
 * voisins) pour obtenir des limites irrégulières qui restent jointives.
 *
 * Usage : php database/data/build_sectors_geojson.php
 * Sortie : database/data/sectors.geojson + contrôles sur la sortie standard.
 */

declare(strict_types=1);

// Centroïdes réels des quartiers (nœuds OSM `place=neighbourhood`).
// Ils servent d'ancrage géographique, pas de géométrie : les contours sont dessinés.
const SITES = [
    ['name' => 'Fidjrossè', 'code' => 'FDJ-01', 'lat' => 6.35250, 'lng' => 2.36755,
        'description' => 'Front de mer à l\'ouest, quartiers résidentiels de Fidjrossè et Kpoganmè.'],
    ['name' => 'Haie Vive', 'code' => 'HVI-01', 'lat' => 6.35631, 'lng' => 2.39783,
        'description' => 'Zone diplomatique et commerçante, entre Cadjéhoun et le boulevard de la Marina.'],
    ['name' => 'Cadjéhoun', 'code' => 'CDJ-01', 'lat' => 6.35848, 'lng' => 2.39512,
        'description' => 'Quartier dense autour de l\'aéroport et du marché de Cadjéhoun.'],
    ['name' => 'Ganhi', 'code' => 'GNH-01', 'lat' => 6.35476, 'lng' => 2.43810,
        'description' => 'Centre administratif et bancaire, proche du port de Cotonou.'],
    ['name' => 'Akpakpa', 'code' => 'AKP-01', 'lat' => 6.35886, 'lng' => 2.45563,
        'description' => 'Quartier populaire de l\'est, denses zones d\'habitat et marché de Dodomè.'],
    ['name' => 'Gbégamey', 'code' => 'GBG-01', 'lat' => 6.36406, 'lng' => 2.41305,
        'description' => 'Quartiers résidentiels du nord du centre, autour du marché de Gbégamey.'],
    ['name' => 'Jéricho', 'code' => 'JRC-01', 'lat' => 6.37207, 'lng' => 2.42568,
        'description' => 'Zone nord, habitat mixte le long de l\'avenue de l\'Ouémé.'],
];

// Emprise couvrant le sud de Cotonou (lat 6.33–6.42 / lng 2.35–2.47 imposés).
const BOX = ['lng_min' => 2.3530, 'lng_max' => 2.4690, 'lat_min' => 6.3390, 'lat_max' => 6.3970];

// Amplitude de déformation des sommets, en degrés (≈ 45 m).
const JITTER = 0.00040;

/** Décimales conservées pour les coordonnées et clé d'identité des sommets partagés. */
const PRECISION = 6;

/**
 * Découpe un anneau convexe par un demi-plan : on garde les points plus proches
 * du site que du site concurrent (Sutherland–Hodgman, fonction f = (p - M)·d).
 *
 * @param  array<int, array{0: float, 1: float}>  $ring
 * @return array<int, array{0: float, 1: float}>
 */
function clipHalfPlane(array $ring, float $siteLng, float $siteLat, float $otherLng, float $otherLat): array
{
    $midLng = ($siteLng + $otherLng) / 2.0;
    $midLat = ($siteLat + $otherLat) / 2.0;
    $dirLng = $otherLng - $siteLng;
    $dirLat = $otherLat - $siteLat;

    // f < 0 : du côté du site ; f > 0 : du côté du concurrent.
    $f = static fn (array $p): float => ($p[0] - $midLng) * $dirLng + ($p[1] - $midLat) * $dirLat;

    $out = [];
    $count = count($ring);

    for ($i = 0; $i < $count; $i++) {
        $current = $ring[$i];
        $next = $ring[($i + 1) % $count];
        $fCurrent = $f($current);
        $fNext = $f($next);

        if ($fCurrent <= 0.0) {
            $out[] = $current;
        }

        // Intersection avec la frontière du demi-plan
        if (($fCurrent < 0.0 && $fNext > 0.0) || ($fCurrent > 0.0 && $fNext < 0.0)) {
            $t = $fCurrent / ($fCurrent - $fNext);
            $out[] = [
                $current[0] + $t * ($next[0] - $current[0]),
                $current[1] + $t * ($next[1] - $current[1]),
            ];
        }
    }

    return $out;
}

/**
 * Cellule de Voronoï d'un site, découpée dans l'emprise rectangulaire.
 *
 * @return array<int, array{0: float, 1: float}>
 */
function voronoiCell(array $site, array $sites): array
{
    $ring = [
        [BOX['lng_min'], BOX['lat_min']],
        [BOX['lng_max'], BOX['lat_min']],
        [BOX['lng_max'], BOX['lat_max']],
        [BOX['lng_min'], BOX['lat_max']],
    ];

    foreach ($sites as $other) {
        if ($other['code'] === $site['code']) {
            continue;
        }

        $ring = clipHalfPlane($ring, $site['lng'], $site['lat'], $other['lng'], $other['lat']);
    }

    return $ring;
}

/**
 * Décalage déterministe (aucun aléatoire à l'exécution) dérivé d'une clé texte.
 *
 * @return array{0: float, 1: float}
 */
function jitterFor(string $key, float $amplitude): array
{
    $hash = hash('sha256', $key);
    $a = hexdec(substr($hash, 0, 8)) / 0xFFFFFFFF; // 0..1
    $b = hexdec(substr($hash, 8, 8)) / 0xFFFFFFFF;

    return [($a - 0.5) * 2 * $amplitude, ($b - 0.5) * 2 * $amplitude];
}

/**
 * Point d'un segment à la fraction t, avec un décalage perpendiculaire dérivé
 * de la clé canonique du segment : les deux secteurs voisins obtiennent
 * exactement la même géométrie pour leur frontière commune.
 *
 * @param  array{0: float, 1: float}  $a
 * @param  array{0: float, 1: float}  $b
 * @return array{0: float, 1: float}
 */
function pointOnEdge(array $a, array $b, float $t, float $amplitude): array
{
    // Clé canonique : extrémités triées, pour un résultat identique dans les deux sens.
    $keyA = sprintf('%.'.PRECISION.'F,%.'.PRECISION.'F', ...$a);
    $keyB = sprintf('%.'.PRECISION.'F,%.'.PRECISION.'F', ...$b);
    $flipped = $keyA > $keyB;
    $key = $flipped ? $keyB.'|'.$keyA : $keyA.'|'.$keyB;

    $x = $a[0] + $t * ($b[0] - $a[0]);
    $y = $a[1] + $t * ($b[1] - $a[1]);

    // Normale unitaire au segment, orientée par la clé canonique
    $dx = $b[0] - $a[0];
    $dy = $b[1] - $a[1];
    $length = sqrt($dx * $dx + $dy * $dy);

    if ($length <= 0.0) {
        return [$x, $y];
    }

    // Fraction et normale exprimées dans le sens canonique : les deux secteurs
    // voisins décrivent ainsi exactement la même courbe, sans bande de recouvrement.
    $tCanon = $flipped ? 1.0 - $t : $t;
    [$offset] = jitterFor('edge|'.$key.'|'.sprintf('%.4F', $tCanon), $amplitude * 0.5);

    $normX = -$dy / $length;
    $normY = $dx / $length;

    if ($flipped) {
        $normX = -$normX;
        $normY = -$normY;
    }

    return [$x + $normX * $offset, $y + $normY * $offset];
}

/**
 * Construit l'anneau final d'une cellule : sommets déformés (clé = coordonnée
 * partagée) puis segments subdivisés pour obtenir une limite irrégulière.
 *
 * @param  array<int, array{0: float, 1: float}>  $cell
 * @return array<int, array{0: float, 1: float}>
 */
function buildRing(array $cell, float $amplitude, int $subdivisions): array
{
    // 1. Déformation des sommets : même décalage pour deux secteurs qui partagent un sommet.
    $vertices = [];
    foreach ($cell as $point) {
        $key = sprintf('%.'.PRECISION.'F,%.'.PRECISION.'F', $point[0], $point[1]);
        [$dx, $dy] = jitterFor('vertex|'.$key, $amplitude);
        $vertices[] = [$point[0] + $dx, $point[1] + $dy];
    }

    // 2. Subdivision des segments avec décalage perpendiculaire partagé.
    $ring = [];
    $count = count($vertices);
    for ($i = 0; $i < $count; $i++) {
        $a = $vertices[$i];
        $b = $vertices[($i + 1) % $count];
        $ring[] = $a;

        for ($k = 1; $k < $subdivisions; $k++) {
            $ring[] = pointOnEdge($a, $b, $k / $subdivisions, $amplitude);
        }
    }

    return $ring;
}

/**
 * Aire signée (degrés²) : suffisante pour les ratios, indépendants de l'unité.
 */
function ringArea(array $ring): float
{
    $area = 0.0;
    $count = count($ring);
    for ($i = 0; $i < $count; $i++) {
        $a = $ring[$i];
        $b = $ring[($i + 1) % $count];
        $area += $a[0] * $b[1] - $b[0] * $a[1];
    }

    return $area / 2.0;
}

/**
 * Aire réelle approximative en km² (projection locale, latitude de Cotonou).
 */
function areaKm2(array $ring): float
{
    $metersPerDegreeLat = 111132.0;
    $metersPerDegreeLng = 111320.0 * cos(deg2rad(6.365));

    return abs(ringArea($ring)) * $metersPerDegreeLng * $metersPerDegreeLat / 1_000_000.0;
}

/**
 * Boîte englobante d'un anneau.
 *
 * @return array{minLng: float, minLat: float, maxLng: float, maxLat: float}
 */
function bounds(array $ring): array
{
    $minLng = $minLat = INF;
    $maxLng = $maxLat = -INF;

    foreach ($ring as [$lng, $lat]) {
        $minLng = min($minLng, $lng);
        $maxLng = max($maxLng, $lng);
        $minLat = min($minLat, $lat);
        $maxLat = max($maxLat, $lat);
    }

    return ['minLng' => $minLng, 'minLat' => $minLat, 'maxLng' => $maxLng, 'maxLat' => $maxLat];
}

/**
 * Détecte une auto-intersection entre segments non adjacents de l'anneau.
 */
function hasSelfIntersection(array $ring): bool
{
    $count = count($ring);

    for ($i = 0; $i < $count; $i++) {
        $a1 = $ring[$i];
        $a2 = $ring[($i + 1) % $count];

        for ($j = $i + 1; $j < $count; $j++) {
            // Segments adjacents (ou premier/dernier) : partagent un sommet, on ignore.
            if ($j === $i || $j === ($i + 1) % $count || ($j + 1) % $count === $i) {
                continue;
            }

            $b1 = $ring[$j];
            $b2 = $ring[($j + 1) % $count];

            if (segmentsIntersect($a1, $a2, $b1, $b2)) {
                return true;
            }
        }
    }

    return false;
}

function segmentsIntersect(array $a1, array $a2, array $b1, array $b2): bool
{
    $orient = static function (array $p, array $q, array $r): float {
        return ($q[0] - $p[0]) * ($r[1] - $p[1]) - ($q[1] - $p[1]) * ($r[0] - $p[0]);
    };

    $d1 = $orient($b1, $b2, $a1);
    $d2 = $orient($b1, $b2, $a2);
    $d3 = $orient($a1, $a2, $b1);
    $d4 = $orient($a1, $a2, $b2);

    return (($d1 > 0 && $d2 < 0) || ($d1 < 0 && $d2 > 0))
        && (($d3 > 0 && $d4 < 0) || ($d3 < 0 && $d4 > 0));
}

/** Ray casting : le point est-il à l'intérieur de l'anneau ? */
function pointInRing(array $ring, float $lng, float $lat): bool
{
    $inside = false;
    $count = count($ring);

    for ($i = 0, $j = $count - 1; $i < $count; $j = $i++) {
        [$xi, $yi] = $ring[$i];
        [$xj, $yj] = $ring[$j];

        if ((($yi > $lat) !== ($yj > $lat))
            && ($lng < ($xj - $xi) * ($lat - $yi) / ($yj - $yi) + $xi)) {
            $inside = ! $inside;
        }
    }

    return $inside;
}

// ---------------------------------------------------------------------------
// Construction
// ---------------------------------------------------------------------------
$features = [];
$rings = [];

foreach (SITES as $index => $site) {
    $cell = voronoiCell($site, SITES);

    // Subdivisions croissantes : garantit au moins 12 sommets avant fermeture.
    $ring = buildRing($cell, JITTER, 4);

    // Orientation antihoraire (recommandation RFC 7946 pour l'anneau extérieur).
    if (ringArea($ring) < 0) {
        $ring = array_reverse($ring);
    }

    // Fermeture de l'anneau (premier point répété).
    $ring[] = $ring[0];

    // Arrondi final : deux secteurs voisins gardent des points identiques.
    $ring = array_map(static fn (array $p): array => [
        round($p[0], PRECISION),
        round($p[1], PRECISION),
    ], $ring);

    $rings[$site['code']] = $ring;

    $features[] = [
        'type' => 'Feature',
        'properties' => [
            'name' => $site['name'],
            'code' => $site['code'],
            'description' => $site['description'],
        ],
        'geometry' => [
            'type' => 'Polygon',
            'coordinates' => [$ring], // GeoJSON : [longitude, latitude]
        ],
    ];
}

// ---------------------------------------------------------------------------
// Découpe par la limite terrestre de la commune de Cotonou
// ---------------------------------------------------------------------------
// Les cellules de Voronoï ci-dessus couvrent une emprise rectangulaire qui
// déborde en mer et sur le lac Nokoué. On les intersecte avec la limite
// administrative de la commune (relation OSM 2851879, téléchargée une fois par
// Nominatim dans database/data/cotonou-boundary.geojson). L'intersection de
// polygones concaves est faite par shapely/GEOS dans un outil Python séparé :
// Sutherland-Hodgman ne traite que le convexe et ne convient pas ici.
$rawTarget = sys_get_temp_dir().'/mytrash_sectors_raw.json';
$reportTarget = sys_get_temp_dir().'/mytrash_clip_report.json';
$target = __DIR__.'/sectors.geojson';
$communePath = __DIR__.'/cotonou-boundary.geojson';
$clipScript = __DIR__.'/clip_sectors_to_commune.py';

// Les cellules brutes sont transmises à l'outil de découpe
file_put_contents(
    $rawTarget,
    json_encode(['features' => $features], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES)
);

if (! is_file($communePath)) {
    fwrite(STDERR, "Limite de commune absente : {$communePath}\n");
    exit(1);
}

// Appel de l'outil Python (shapely). Aucun réseau : tout est local.
$command = implode(' ', array_map('escapeshellarg', [
    PHP_OS_FAMILY === 'Windows' ? 'python' : 'python3',
    $clipScript,
    $rawTarget,
    $target,
    $communePath,
    $reportTarget,
])).' 2>&1';

exec($command, $clipOutput, $clipStatus);

if ($clipStatus !== 0) {
    fwrite(STDERR, "Échec de la découpe :\n".implode("\n", $clipOutput)."\n");
    exit(1);
}

$clipReport = json_decode((string) file_get_contents($reportTarget), true);

printf(
    "Commune de Cotonou : %d sommets simplifiés en %d (%.3f km², tolérance %.5f°)\n\n",
    $clipReport['commune']['vertices_before'],
    $clipReport['commune']['vertices_after'],
    $clipReport['commune']['area_km2_after'],
    $clipReport['commune']['simplify_tolerance_deg']
);

// Tableau AVANT / APRÈS découpe
printf("%-12s %4s %10s %10s %8s %8s %5s\n", 'Secteur', 'Somm', 'Aire avant', 'Aire après', 'Perte', 'Ratio', 'Trous');
printf("%s\n", str_repeat('-', 72));

foreach ($clipReport['sectors'] as $row) {
    printf(
        "%-12s %4d %10.3f %10.3f %7.1f%% %8.3f %5d%s\n",
        $row['name'],
        $row['vertices'],
        $row['area_km2_before'],
        $row['area_km2_after'],
        $row['loss_pct'],
        $row['fill_ratio'],
        $row['holes_removed'],
        $row['valid'] ? '' : '  INVALIDE : '.$row['validity']
    );

    foreach ($row['dropped_pieces'] as $piece) {
        printf("             morceau écarté : %.4f km² (%.1f %%)\n", $piece['area_km2'], $piece['share_pct']);
    }
}

printf(
    "\nJointure : somme des aires %.4f km² = union %.4f km² (chevauchement %.6f km²)\n",
    $clipReport['join']['sum_area_km2'],
    $clipReport['join']['union_area_km2'],
    $clipReport['join']['overlap_area_km2']
);
printf(
    "Hors commune : %.6f km² — commune non couverte par un secteur : %.3f km²\n",
    $clipReport['join']['outside_commune_km2'],
    $clipReport['join']['commune_uncovered_km2']
);

// Les contrôles détaillés ci-dessous portent sur les polygones DÉCOUPÉS :
// on relit le fichier final et on remplace les anneaux en mémoire.
$finalCollection = json_decode((string) file_get_contents($target), true);
$features = $finalCollection['features'];
$rings = [];
foreach ($features as $feature) {
    $rings[$feature['properties']['code']] = $feature['geometry']['coordinates'][0];
}

printf("\nContrôles des polygones découpés\n");

// ---------------------------------------------------------------------------
// Contrôles
// ---------------------------------------------------------------------------
printf("%-12s %-8s %4s %10s %8s %10s %10s\n", 'Secteur', 'Code', 'Somm.', 'Aire km²', 'Ratio', 'minLng/maxLng', 'minLat/maxLat');
printf("%s\n", str_repeat('-', 78));

$totalArea = 0.0;

foreach ($features as $feature) {
    $ring = $rings[$feature['properties']['code']];
    $open = array_slice($ring, 0, -1);
    $box = bounds($open);
    $boxArea = ($box['maxLng'] - $box['minLng']) * ($box['maxLat'] - $box['minLat']);
    $ratio = $boxArea > 0 ? abs(ringArea($open)) / $boxArea : 0.0;
    $totalArea += abs(ringArea($open));

    printf(
        "%-12s %-8s %4d %10.3f %8.3f %10.4f %10.4f%s\n",
        $feature['properties']['name'],
        $feature['properties']['code'],
        count($open),
        areaKm2($open),
        $ratio,
        $box['minLng'],
        $box['maxLng'],
        hasSelfIntersection($open) ? '  AUTO-INTERSECTION' : ''
    );
}

// L’emprise rectangulaire n’est plus la référence : les secteurs sont découpés
// par la limite de commune. Le total est comparé à l’aire de la commune.
$box = BOX;
$boxArea = ($box['lng_max'] - $box['lng_min']) * ($box['lat_max'] - $box['lat_min']);
$sectorsArea = array_sum(array_map(static fn (array $row): float => $row['area_km2_after'], $clipReport['sectors']));
printf("\nSomme des aires des secteurs : %.3f km² (commune : %.3f km²)\n", $sectorsArea, $clipReport['commune']['area_km2_after']);

// Chevauchement : échantillonnage dense du pourtour de l'emprise.
mt_srand(20260101);
$overlaps = 0;
$samples = 20000;
for ($i = 0; $i < $samples; $i++) {
    $lng = $box['lng_min'] + (mt_rand() / mt_getrandmax()) * ($box['lng_max'] - $box['lng_min']);
    $lat = $box['lat_min'] + (mt_rand() / mt_getrandmax()) * ($box['lat_max'] - $box['lat_min']);
    $hits = 0;
    foreach ($rings as $ring) {
        if (pointInRing(array_slice($ring, 0, -1), $lng, $lat)) {
            $hits++;
        }
    }
    if ($hits > 1) {
        $overlaps++;
    }
}
printf("Chevauchements : %d point(s) sur %d échantillons (%.4f %%)\n", $overlaps, $samples, 100 * $overlaps / $samples);
printf("Fichier écrit : %s\n", $target);
