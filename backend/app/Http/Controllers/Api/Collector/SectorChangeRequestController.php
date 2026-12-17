<?php

namespace App\Http\Controllers\Api\Collector;

use App\Enums\ChangeRequestStatus;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Sector;
use App\Models\SectorChangeRequest;
use App\Models\User;
use App\Services\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class SectorChangeRequestController extends Controller
{
    use ApiResponse;

    public function __construct(private readonly AuditLogger $auditLogger) {}

    /**
     * Demandes de changement de secteur de l'éboueur connecté.
     */
    public function index(Request $request): JsonResponse
    {
        $requests = SectorChangeRequest::with(['fromSector:id,name,code', 'toSector:id,name,code', 'decider:id,name'])
            ->where('user_id', $request->user()->id)
            ->orderByDesc('id')
            ->paginate(15);

        return $this->paginated('Demandes de changement de secteur.', $requests, fn (SectorChangeRequest $item) => $this->serialize($item));
    }

    /**
     * Crée une demande : un seul élément en attente par utilisateur.
     */
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'to_sector_id' => ['required', 'integer', 'exists:sectors,id'],
            'reason' => ['nullable', 'string', 'max:500'],
        ], [
            'to_sector_id.required' => 'Le secteur cible est obligatoire.',
            'to_sector_id.exists' => 'Le secteur cible est introuvable.',
            'reason.max' => 'Le motif ne peut pas dépasser 500 caractères.',
        ]);

        $collector = $request->user();

        if ($collector->sector_id === null) {
            return $this->invalid('Aucun secteur associé à votre compte.', [], 422);
        }

        if ((int) $data['to_sector_id'] === (int) $collector->sector_id) {
            return $this->invalid('Le secteur cible doit être différent de votre secteur actuel.', [], 422);
        }

        try {
            return DB::transaction(function () use ($request, $data, $collector) {
                // Verrou sur l'utilisateur : évite deux demandes concurrentes.
                $locked = User::whereKey($collector->id)->lockForUpdate()->firstOrFail();

                $pending = SectorChangeRequest::where('user_id', $locked->id)
                    ->whereNotNull('pending_user_id')
                    ->lockForUpdate()
                    ->first();

                if ($pending !== null) {
                    return $this->invalid('Vous avez déjà une demande en attente.');
                }

                $changeRequest = SectorChangeRequest::create([
                    'user_id' => $locked->id,
                    'from_sector_id' => $locked->sector_id,
                    'to_sector_id' => (int) $data['to_sector_id'],
                    'reason' => $data['reason'] ?? null,
                    'status' => ChangeRequestStatus::Pending,
                    // Tant que la demande est en attente, cette colonne vaut l'id de l'utilisateur.
                    'pending_user_id' => $locked->id,
                ]);

                $this->auditLogger->log('sector_change_request.created', $locked, SectorChangeRequest::class, $changeRequest->id, null, [
                    'from_sector_id' => $changeRequest->from_sector_id,
                    'to_sector_id' => $changeRequest->to_sector_id,
                ], $request);

                return $this->created(
                    'Demande envoyée.',
                    $this->serialize($changeRequest->load(['fromSector:id,name,code', 'toSector:id,name,code']))
                );
            });
        } catch (QueryException $exception) {
            // Filet de sécurité si l'index unique `pending_user_id` rejette l'insertion.
            if (($exception->errorInfo[1] ?? null) === 1062) {
                return $this->invalid('Vous avez déjà une demande en attente.');
            }

            throw $exception;
        }
    }

    /**
     * Projection JSON d'une demande de changement de secteur.
     */
    private function serialize(SectorChangeRequest $item): array
    {
        return [
            'id' => $item->id,
            'status' => $item->status->value,
            'from_sector' => $item->fromSector === null ? null : [
                'id' => $item->fromSector->id,
                'name' => $item->fromSector->name,
                'code' => $item->fromSector->code,
            ],
            'to_sector' => $item->toSector === null ? null : [
                'id' => $item->toSector->id,
                'name' => $item->toSector->name,
                'code' => $item->toSector->code,
            ],
            'reason' => $item->reason,
            'decision_note' => $item->decision_note,
            'decided_at' => $item->decided_at?->toIso8601String(),
            'decided_by' => $item->decider === null ? null : [
                'id' => $item->decider->id,
                'name' => $item->decider->name,
            ],
            'created_at' => $item->created_at?->toIso8601String(),
        ];
    }
}
