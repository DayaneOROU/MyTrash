<?php

namespace Database\Seeders\Demo;

/**
 * Outils géométriques du seeder de démonstration.
 *
 * Convention d'ordre des coordonnées (identique à l'API, voir docs/API.md) :
 * - GeoJSON et `sectors.boundary` : [longitude, latitude] ;
 * - Leaflet et le mobile : [latitude, longitude].
 * Toutes les méthodes de cette classe prennent donc ($lng, $lat) dans cet ordre.
 */
class Geometry
{
    /**
     * Générateur pseudo-aléatoire dédié au tirage des positions (graine fixe).
     * Son état est indépendant de mt_rand(), utilisé par le seeder pour les volumes.
     */
    private static ?\Random\Randomizer $randomizer = null;

    /**
     * Renvoie (et crée au besoin) le générateur dédié.
     */
    private static function randomizer(): \Random\Randomizer
    {
        return self::$randomizer ??= new \Random\Randomizer(new \Random\Engine\Mt19937(20260214));
    }

    /**
     * Anneau ouvert ([lng, lat]) extrait d'un `boundary` GeoJSON Polygon.
     * Le dernier point (fermeture) est retiré pour simplifier les calculs.
     *
     * @return array<int, array{0: float, 1: float}>
     */
    public static function ring(array $boundary): array
    {
        $ring = [];

        foreach (($boundary['coordinates'][0] ?? []) as $position) {
            if (is_array($position) && isset($position[0], $position[1])) {
                $ring[] = [(float) $position[0], (float) $position[1]];
            }
        }

        // Anneau fermé : on enlève le point de fermeture s'il est identique au premier
        if (count($ring) > 1 && $ring[0] === $ring[count($ring) - 1]) {
            array_pop($ring);
        }

        return $ring;
    }

    /**
     * Test point-dans-polygone par ray casting (lancer de rayon horizontal).
     *
     * @param  array<int, array{0: float, 1: float}>  $ring
     */
    public static function contains(array $ring, float $lng, float $lat): bool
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

    /**
     * Boîte englobante d'un anneau.
     *
     * @param  array<int, array{0: float, 1: float}>  $ring
     * @return array{minLng: float, minLat: float, maxLng: float, maxLat: float}
     */
    public static function bounds(array $ring): array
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
     * Point tiré au hasard À L'INTÉRIEUR de l'anneau (tirage par rejet dans la
     * boîte englobante). Retourne [lng, lat], ou null si la forme est trop fine
     * pour être échantillonnée correctement.
     *
     * @param  array<int, array{0: float, 1: float}>  $ring
     * @return array{0: float, 1: float}|null
     */
    public static function randomPoint(array $ring): ?array
    {
        $bounds = self::bounds($ring);
        $randomizer = self::randomizer();

        // Rejet : en moyenne quelques tirages suffisent (le ratio de remplissage
        // des secteurs va de 0,39 à 0,82). Le nombre de tirages dépend de la forme
        // du polygone : il utilise donc un générateur DÉDIÉ, pour que les volumes
        // tirés ailleurs par le seeder (nombre de ménages, etc.) ne varient pas
        // quand les contours changent.
        for ($attempt = 0; $attempt < 500; $attempt++) {
            $lng = $bounds['minLng'] + $randomizer->nextFloat() * ($bounds['maxLng'] - $bounds['minLng']);
            $lat = $bounds['minLat'] + $randomizer->nextFloat() * ($bounds['maxLat'] - $bounds['minLat']);

            if (self::contains($ring, $lng, $lat)) {
                return [$lng, $lat];
            }
        }

        return null;
    }

    /**
     * Aire signée en degrés² (shoelace) : suffisante pour les ratios.
     *
     * @param  array<int, array{0: float, 1: float}>  $ring
     */
    public static function signedArea(array $ring): float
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
     * Rapport aire du polygone / aire de son rectangle englobant.
     * Un rectangle vaut 1,0 : le seuil de qualité retenu est < 0,85.
     *
     * @param  array<int, array{0: float, 1: float}>  $ring
     */
    public static function fillRatio(array $ring): float
    {
        $bounds = self::bounds($ring);
        $boxArea = ($bounds['maxLng'] - $bounds['minLng']) * ($bounds['maxLat'] - $bounds['minLat']);

        return $boxArea > 0 ? abs(self::signedArea($ring)) / $boxArea : 0.0;
    }

    /**
     * Détecte une auto-intersection entre deux segments non adjacents.
     *
     * @param  array<int, array{0: float, 1: float}>  $ring
     */
    public static function selfIntersects(array $ring): bool
    {
        $count = count($ring);

        for ($i = 0; $i < $count; $i++) {
            $a1 = $ring[$i];
            $a2 = $ring[($i + 1) % $count];

            for ($j = $i + 1; $j < $count; $j++) {
                // Segments adjacents : ils partagent un sommet, ce n'est pas une intersection
                if ($j === $i || $j === ($i + 1) % $count || ($j + 1) % $count === $i) {
                    continue;
                }

                if (self::segmentsCross($a1, $a2, $ring[$j], $ring[($j + 1) % $count])) {
                    return true;
                }
            }
        }

        return false;
    }

    /**
     * Deux segments se croisent-ils strictement (hors extrémités) ?
     *
     * @param  array{0: float, 1: float}  $p1
     * @param  array{0: float, 1: float}  $p2
     * @param  array{0: float, 1: float}  $q1
     * @param  array{0: float, 1: float}  $q2
     */
    private static function segmentsCross(array $p1, array $p2, array $q1, array $q2): bool
    {
        $orient = static fn (array $a, array $b, array $c): float
            => ($b[0] - $a[0]) * ($c[1] - $a[1]) - ($b[1] - $a[1]) * ($c[0] - $a[0]);

        $d1 = $orient($q1, $q2, $p1);
        $d2 = $orient($q1, $q2, $p2);
        $d3 = $orient($p1, $p2, $q1);
        $d4 = $orient($p1, $p2, $q2);

        return (($d1 > 0 && $d2 < 0) || ($d1 < 0 && $d2 > 0))
            && (($d3 > 0 && $d4 < 0) || ($d3 < 0 && $d4 > 0));
    }
}
