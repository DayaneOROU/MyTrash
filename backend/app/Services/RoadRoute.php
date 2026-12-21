<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Throwable;

/**
 * Tracé routier via HeiGIT / openrouteservice (profil driving-car).
 *
 * Limites du service hébergé : 50 points par requête, quota Standard
 * 2 000 requêtes/jour et 40/minute. Les tracés sont donc découpés en
 * tronçons partageant leur point de jonction.
 */
final class RoadRoute
{
    /** Points maximum par requête Directions. */
    private const MAX_WAYPOINTS = 50;

    /** Budget total pour tous les appels (secondes). */
    private const TOTAL_TIMEOUT = 10.0;

    /**
     * @param  array<int, array{0: float, 1: float}>  $points  [latitude, longitude] des étapes
     * @return array{mode: string, geometry: array<int, array{0: float, 1: float}>}
     */
    public static function forPoints(float $startLat, float $startLng, array $points): array
    {
        $ordered = array_values(array_merge([[$startLat, $startLng]], $points));

        if (count($ordered) < 2) {
            return ['mode' => 'approximate', 'geometry' => []];
        }

        $fallback = ['mode' => 'approximate', 'geometry' => $ordered];

        $key = config('services.ors.key');

        if (! is_string($key) || trim($key) === '') {
            return $fallback;
        }

        $deadline = microtime(true) + self::TOTAL_TIMEOUT;
        $anchor = array_shift($ordered);
        $geometry = [];

        // Tronçons de 49 étapes maximum, chacun repartant du dernier point du précédent.
        foreach (array_chunk($ordered, self::MAX_WAYPOINTS - 1) as $batch) {
            $leg = self::request($key, array_merge([$anchor], $batch), $deadline);

            if ($leg === null) {
                return $fallback;
            }

            $geometry = array_merge($geometry, $geometry === [] ? $leg : array_slice($leg, 1));
            $anchor = $batch[count($batch) - 1];
        }

        return ['mode' => 'road', 'geometry' => $geometry];
    }

    /**
     * @param  array<int, array{0: float, 1: float}>  $coordinates  [latitude, longitude]
     * @return array<int, array{0: float, 1: float}>|null
     */
    private static function request(string $key, array $coordinates, float $deadline): ?array
    {
        $timeout = $deadline - microtime(true);

        if ($timeout <= 0) {
            return null;
        }

        $payload = array_map(
            fn (array $point) => [(float) $point[1], (float) $point[0]],
            $coordinates
        );

        try {
            $response = Http::withHeaders(['Authorization' => $key])
                ->accept('application/geo+json')
                ->connectTimeout(min(5.0, $timeout))
                ->timeout($timeout)
                ->post((string) config('services.ors.endpoint'), ['coordinates' => $payload]);

            if (! $response->successful()) {
                return null;
            }

            $positions = $response->json('features.0.geometry.coordinates');

            if (! is_array($positions) || $positions === []) {
                return null;
            }

            $path = [];

            foreach ($positions as $position) {
                if (is_array($position) && isset($position[0], $position[1])) {
                    $path[] = [(float) $position[1], (float) $position[0]];
                }
            }

            return $path === [] ? null : $path;
        } catch (Throwable) {
            return null;
        }
    }
}
