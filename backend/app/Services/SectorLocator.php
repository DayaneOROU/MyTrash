<?php

namespace App\Services;

use App\Models\Sector;

class SectorLocator
{
    // Mètres par degré : latitude quasi constante, longitude dépendante de la latitude.
    private const METERS_PER_DEGREE_LAT = 111132.0;

    private const METERS_PER_DEGREE_LON = 111320.0;

    public function find(float $lat, float $lng): ?Sector
    {
        $tolerance = (float) config('mytrash.sectors.tolerance_meters', 50);

        return Sector::query()
            ->whereNotNull('boundary')
            ->orderBy('id')
            ->get()
            ->first(fn (Sector $sector) => $this->covers($sector->boundary, $lat, $lng, $tolerance));
    }

    private function covers(mixed $boundary, float $lat, float $lng, float $tolerance): bool
    {
        $ring = $this->polygonRing($boundary);

        if ($ring === null) {
            return false;
        }

        if ($this->pointInPolygon($ring, $lng, $lat)) {
            return true;
        }

        foreach ($ring as $index => $point) {
            $next = $ring[($index + 1) % count($ring)];

            if ($this->distanceToSegment($lng, $lat, $point, $next) <= $tolerance) {
                return true;
            }
        }

        return false;
    }

    /**
     * Anneau extérieur d'un Polygon GeoJSON, en [longitude, latitude]. Null si invalide.
     *
     * @return array<int, array{0: float, 1: float}>|null
     */
    private function polygonRing(mixed $boundary): ?array
    {
        if (! is_array($boundary) || ($boundary['type'] ?? null) !== 'Polygon') {
            return null;
        }

        $coordinates = $boundary['coordinates'] ?? null;

        if (! is_array($coordinates) || ! isset($coordinates[0]) || ! is_array($coordinates[0])) {
            return null;
        }

        $ring = [];

        foreach ($coordinates[0] as $position) {
            if (! is_array($position) || ! isset($position[0], $position[1]) || ! is_numeric($position[0]) || ! is_numeric($position[1])) {
                return null;
            }

            $ring[] = [(float) $position[0], (float) $position[1]];
        }

        return count($ring) >= 3 ? $ring : null;
    }

    /**
     * Ray casting : nombre impair de croisements = intérieur.
     *
     * @param  array<int, array{0: float, 1: float}>  $ring
     */
    private function pointInPolygon(array $ring, float $lng, float $lat): bool
    {
        $inside = false;
        $count = count($ring);

        for ($i = 0, $j = $count - 1; $i < $count; $j = $i++) {
            [$xi, $yi] = $ring[$i];
            [$xj, $yj] = $ring[$j];

            if (($yi > $lat) !== ($yj > $lat)
                && $lng < ($xj - $xi) * ($lat - $yi) / ($yj - $yi) + $xi) {
                $inside = ! $inside;
            }
        }

        return $inside;
    }

    /**
     * Distance point-segment en mètres, via une projection équirectangulaire locale.
     *
     * @param  array{0: float, 1: float}  $start
     * @param  array{0: float, 1: float}  $end
     */
    private function distanceToSegment(float $lng, float $lat, array $start, array $end): float
    {
        $metersPerLon = self::METERS_PER_DEGREE_LON * cos(deg2rad($lat));

        $ax = ($start[0] - $lng) * $metersPerLon;
        $ay = ($start[1] - $lat) * self::METERS_PER_DEGREE_LAT;
        $bx = ($end[0] - $lng) * $metersPerLon;
        $by = ($end[1] - $lat) * self::METERS_PER_DEGREE_LAT;

        $dx = $bx - $ax;
        $dy = $by - $ay;

        $lengthSquared = $dx * $dx + $dy * $dy;

        if ($lengthSquared === 0.0) {
            return sqrt($ax * $ax + $ay * $ay);
        }

        $t = max(0.0, min(1.0, -($ax * $dx + $ay * $dy) / $lengthSquared));

        $closestX = $ax + $t * $dx;
        $closestY = $ay + $t * $dy;

        return sqrt($closestX * $closestX + $closestY * $closestY);
    }
}
