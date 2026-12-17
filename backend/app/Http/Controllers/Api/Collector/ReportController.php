<?php

namespace App\Http\Controllers\Api\Collector;

use App\Enums\ReportStatus;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Report;
use App\Models\User;
use App\Services\AuditLogger;
use App\Services\GeoDistance;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

class ReportController extends Controller
{
    use ApiResponse;

    /** Durée de conservation de la position live de l'éboueur (pas de colonne dédiée en base). */
    private const LOCATION_TTL_MINUTES = 10;

    public function __construct(private readonly AuditLogger $auditLogger) {}

    /**
     * Signalements EN ATTENTE du secteur de l'éboueur.
     * Triés par distance croissante si la position courante est fournie, sinon par date.
     */
    public function index(Request $request): JsonResponse
    {
        $collector = $request->user();

        if ($collector->sector_id === null) {
            return $this->invalid('Aucun secteur associé à votre compte.', [], 422);
        }

        // Position courante optionnelle (transmise par l'application mobile).
        $data = $request->validate([
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
        ]);

        $reports = Report::with('household:id,name,phone')
            ->where('sector_id', $collector->sector_id)
            ->where('status', ReportStatus::Pending)
            ->orderByDesc('reported_at')
            ->get();

        // Calcul de la distance pour chaque signalement quand la position est connue.
        if (isset($data['latitude'], $data['longitude'])) {
            $lat = (float) $data['latitude'];
            $lng = (float) $data['longitude'];

            $reports = $reports
                ->map(function (Report $report) use ($lat, $lng) {
                    $report->setAttribute(
                        'distance_m',
                        round(GeoDistance::meters($lat, $lng, (float) $report->latitude, (float) $report->longitude))
                    );

                    return $report;
                })
                // Le ménage le plus proche d'abord.
                ->sortBy('distance_m')
                ->values();
        }

        return $this->paginated('Signalements en attente.', $this->manualPaginate($request, $reports), fn (Report $report) => $this->serialize($report));
    }

    /**
     * Confirme le ramassage d'un signalement du secteur de l'éboueur.
     */
    public function collect(Request $request, int $report): JsonResponse
    {
        $collector = $request->user();

        return DB::transaction(function () use ($request, $report, $collector) {
            // Cloisonnement par secteur appliqué dès la requête : un signalement
            // d'un autre secteur est donc introuvable (404).
            $model = Report::where('sector_id', $collector->sector_id)
                ->lockForUpdate()
                ->find($report);

            if ($model === null) {
                return $this->ok('Signalement introuvable dans votre secteur.', null, 404);
            }

            if ($model->status !== ReportStatus::Pending) {
                return response()->json([
                    'message' => 'Ce signalement n\'est plus en attente.',
                ], 409);
            }

            $model->forceFill([
                'status' => ReportStatus::Collected,
                'collected_at' => now(),
                'collected_by' => $collector->id,
                // Libère la contrainte « un seul signalement en attente par ménage ».
                'pending_household_id' => null,
            ])->save();

            $this->auditLogger->log('report.collected', $collector, Report::class, $model->id, [
                'status' => ReportStatus::Pending->value,
            ], [
                'status' => ReportStatus::Collected->value,
                'household_id' => $model->household_id,
                'sector_id' => $model->sector_id,
            ], $request);

            return $this->ok('Ramassage confirmé.', [
                'id' => $model->id,
                'status' => $model->status->value,
                'collected_at' => $model->collected_at?->toIso8601String(),
                'collected_by' => $collector->id,
            ]);
        });
    }

    /**
     * Enregistre la position en direct de l'éboueur.
     * Aucune colonne dédiée en base : stockage en cache 10 minutes.
     */
    public function updateLocation(Request $request): JsonResponse
    {
        $data = $request->validate([
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
        ]);

        Cache::put(
            'collector_location:'.$request->user()->id,
            [
                'latitude' => (float) $data['latitude'],
                'longitude' => (float) $data['longitude'],
                'recorded_at' => now()->toIso8601String(),
            ],
            now()->addMinutes(self::LOCATION_TTL_MINUTES)
        );

        return $this->ok('Position enregistrée.', [
            'latitude' => (float) $data['latitude'],
            'longitude' => (float) $data['longitude'],
            'expires_in_minutes' => self::LOCATION_TTL_MINUTES,
        ]);
    }

    /**
     * Pagination manuelle d'une collection déjà triée en mémoire (tri par distance).
     */
    private function manualPaginate(Request $request, \Illuminate\Support\Collection $items): LengthAwarePaginator
    {
        $perPage = 15;
        $page = max(1, (int) $request->query('page', 1));

        return new LengthAwarePaginator(
            $items->forPage($page, $perPage)->values(),
            $items->count(),
            $perPage,
            $page,
            ['path' => $request->url(), 'query' => $request->query()]
        );
    }

    /**
     * Projection JSON d'un signalement pour l'éboueur.
     */
    private function serialize(Report $report): array
    {
        return [
            'id' => $report->id,
            'household' => $report->household === null ? null : [
                'name' => $report->household->name,
                'phone' => $report->household->phone,
            ],
            'latitude' => (float) $report->latitude,
            'longitude' => (float) $report->longitude,
            'distance_m' => $report->getAttribute('distance_m'),
            'created_at' => $report->reported_at?->toIso8601String(),
        ];
    }
}
