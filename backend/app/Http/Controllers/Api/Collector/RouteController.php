<?php

namespace App\Http\Controllers\Api\Collector;

use App\Enums\ReportStatus;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Report;
use App\Services\GeoDistance;
use App\Services\RoadRoute;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class RouteController extends Controller
{
    use ApiResponse;

    /**
     * Tournée optimisée par « plus proche voisin enchaîné » :
     * depuis la position reçue, on prend le signalement le plus proche,
     * puis le plus proche du précédent, etc.
     */
    public function index(Request $request): JsonResponse
    {
        $collector = $request->user();

        if ($collector->sector_id === null) {
            return $this->invalid('Aucun secteur associé à votre compte.', [], 422);
        }

        // La position de départ est indispensable pour ordonner la tournée.
        $data = $request->validate([
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
        ], [
            'latitude.required' => 'Votre position est nécessaire pour calculer la tournée.',
            'longitude.required' => 'Votre position est nécessaire pour calculer la tournée.',
        ]);

        $remaining = Report::with('household:id,name,phone')
            ->where('sector_id', $collector->sector_id)
            ->where('status', ReportStatus::Pending)
            ->orderBy('id')
            ->get();

        $currentLat = (float) $data['latitude'];
        $currentLng = (float) $data['longitude'];

        $steps = [];
        $totalMeters = 0.0;
        $step = 1;

        // Boucle gloutonne : à chaque itération, le point non visité le plus proche.
        while ($remaining->isNotEmpty()) {
            $closestIndex = null;
            $closestDistance = null;

            foreach ($remaining as $index => $report) {
                $distance = GeoDistance::meters(
                    $currentLat,
                    $currentLng,
                    (float) $report->latitude,
                    (float) $report->longitude
                );

                if ($closestDistance === null || $distance < $closestDistance) {
                    $closestDistance = $distance;
                    $closestIndex = $index;
                }
            }

            /** @var Report $next */
            $next = $remaining->pull($closestIndex);

            $steps[] = [
                'step' => $step,
                'id' => $next->id,
                'household' => $next->household === null ? null : [
                    'name' => $next->household->name,
                    'phone' => $next->household->phone,
                ],
                'latitude' => (float) $next->latitude,
                'longitude' => (float) $next->longitude,
                'distance_from_previous_m' => round($closestDistance),
                'created_at' => $next->reported_at?->toIso8601String(),
            ];

            $totalMeters += $closestDistance;
            $currentLat = (float) $next->latitude;
            $currentLng = (float) $next->longitude;
            $step++;
        }

        $route = RoadRoute::forPoints(
            (float) $data['latitude'],
            (float) $data['longitude'],
            array_map(fn (array $step) => [$step['latitude'], $step['longitude']], $steps)
        );

        return $this->ok('Tournée calculée.', [
            'start' => ['latitude' => (float) $data['latitude'], 'longitude' => (float) $data['longitude']],
            'steps' => $steps,
            'count' => count($steps),
            'total_m' => round($totalMeters),
            'geometry' => $route['geometry'],
            'mode' => $route['mode'],
        ]);
    }
}
