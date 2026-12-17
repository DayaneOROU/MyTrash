<?php

namespace App\Services;

/**
 * Distance orthodromique (formule de Haversine) en mètres.
 */
final class GeoDistance
{
    private const EARTH_RADIUS_METERS = 6371000.0;

    public static function meters(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $deltaLat = deg2rad($lat2 - $lat1);
        $deltaLng = deg2rad($lng2 - $lng1);

        $a = sin($deltaLat / 2) ** 2
            + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($deltaLng / 2) ** 2;

        // asin borné pour éviter les erreurs d'arrondi au-delà de 1.
        return 2 * self::EARTH_RADIUS_METERS * asin(min(1.0, sqrt($a)));
    }
}
