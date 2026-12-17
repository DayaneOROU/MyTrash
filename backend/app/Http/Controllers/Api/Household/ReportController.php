<?php

namespace App\Http\Controllers\Api\Household;

use App\Enums\ReportStatus;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Report;
use App\Models\User;
use App\Services\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ReportController extends Controller
{
    use ApiResponse;

    public function __construct(private readonly AuditLogger $auditLogger) {}

    /**
     * Crée un signalement « poubelle pleine » pour le ménage connecté.
     */
    public function store(Request $request): JsonResponse
    {
        $household = $request->user();

        try {
            return DB::transaction(function () use ($household, $request) {
                // Verrou sur la ligne du ménage : sérialise deux signalements simultanés.
                $locked = User::whereKey($household->id)->lockForUpdate()->firstOrFail();

                // Un seul signalement en attente par ménage (garanti aussi par l'index unique).
                $pending = Report::where('household_id', $locked->id)
                    ->whereNotNull('pending_household_id')
                    ->lockForUpdate()
                    ->first();

                if ($pending !== null) {
                    return $this->invalid('Vous avez déjà un signalement en attente.');
                }

                // La position et le secteur du ménage sont indispensables au signalement.
                if ($locked->latitude === null || $locked->longitude === null || $locked->sector_id === null) {
                    return $this->invalid('Votre position n\'est pas encore enregistrée dans un secteur.');
                }

                $report = Report::create([
                    'household_id' => $locked->id,
                    'sector_id' => $locked->sector_id,
                    'latitude' => $locked->latitude,
                    'longitude' => $locked->longitude,
                    'status' => ReportStatus::Pending,
                    'reported_at' => now(),
                    // Tant que le signalement est en attente, cette colonne vaut l'id du ménage.
                    'pending_household_id' => $locked->id,
                ]);

                $this->auditLogger->log('report.created', $locked, Report::class, $report->id, null, [
                    'sector_id' => $report->sector_id,
                    'latitude' => (float) $report->latitude,
                    'longitude' => (float) $report->longitude,
                ], $request);

                return $this->created('Signalement enregistré.', $this->serialize($report->load('sector:id,name,code')));
            });
        } catch (QueryException $exception) {
            // Filet de sécurité si l'index unique `pending_household_id` rejette l'insertion.
            if (($exception->errorInfo[1] ?? null) === 1062) {
                return $this->invalid('Vous avez déjà un signalement en attente.');
            }

            throw $exception;
        }
    }

    /**
     * Historique des signalements du ménage, du plus récent au plus ancien.
     */
    public function index(Request $request): JsonResponse
    {
        $reports = Report::with(['sector:id,name,code', 'collector:id,name'])
            ->where('household_id', $request->user()->id)
            ->orderByDesc('reported_at')
            ->orderByDesc('id')
            ->paginate(15);

        return $this->paginated('Historique des signalements.', $reports, fn (Report $report) => $this->serialize($report));
    }

    /**
     * Détail d'un signalement ; 404 s'il appartient à un autre ménage.
     */
    public function show(Request $request, int $report): JsonResponse
    {
        $model = Report::with(['sector:id,name,code', 'collector:id,name'])
            ->where('household_id', $request->user()->id)
            ->findOrFail($report);

        return $this->ok('Signalement récupéré.', $this->serialize($model));
    }

    /**
     * Annule un signalement encore en attente et libère `pending_household_id`.
     */
    public function cancel(Request $request, int $report): JsonResponse
    {
        return DB::transaction(function () use ($request, $report) {
            $model = Report::where('household_id', $request->user()->id)
                ->lockForUpdate()
                ->find($report);

            if ($model === null) {
                return $this->ok('Signalement introuvable.', null, 404);
            }

            if ($model->status !== ReportStatus::Pending) {
                return response()->json([
                    'message' => 'Seul un signalement en attente peut être annulé.',
                ], 409);
            }

            $model->forceFill([
                'status' => ReportStatus::Cancelled,
                'pending_household_id' => null,
            ])->save();

            $this->auditLogger->log('report.cancelled', $request->user(), Report::class, $model->id, [
                'status' => ReportStatus::Pending->value,
            ], [
                'status' => ReportStatus::Cancelled->value,
            ], $request);

            return $this->ok('Signalement annulé.', $this->serialize($model->load('sector:id,name,code')));
        });
    }

    /**
     * État courant pour l'écran d'accueil : signalement en attente ou null.
     */
    public function status(Request $request): JsonResponse
    {
        $pending = Report::with('sector:id,name,code')
            ->where('household_id', $request->user()->id)
            ->where('status', ReportStatus::Pending)
            ->orderByDesc('id')
            ->first();

        return $this->ok(
            $pending === null ? 'Aucun signalement en attente.' : 'Un signalement est en attente.',
            $pending === null ? null : $this->serialize($pending)
        );
    }

    /**
     * Projection JSON d'un signalement (champs utiles au mobile).
     */
    private function serialize(Report $report): array
    {
        return [
            'id' => $report->id,
            'status' => $report->status->value,
            'latitude' => (float) $report->latitude,
            'longitude' => (float) $report->longitude,
            'sector' => $report->sector === null ? null : [
                'id' => $report->sector->id,
                'name' => $report->sector->name,
                'code' => $report->sector->code,
            ],
            'reported_at' => $report->reported_at?->toIso8601String(),
            'collected_at' => $report->collected_at?->toIso8601String(),
            'collector' => $report->collector === null ? null : [
                'id' => $report->collector->id,
                'name' => $report->collector->name,
            ],
        ];
    }
}
