<?php

namespace App\Http\Controllers\Api\Admin;

use App\Enums\ChangeRequestStatus;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\SectorChangeRequest;
use App\Models\User;
use App\Services\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class SectorChangeRequestController extends Controller
{
    use ApiResponse;

    public function __construct(private readonly AuditLogger $auditLogger) {}

    /**
     * Toutes les demandes, filtrables par statut (super_admin uniquement).
     */
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'status' => ['nullable', Rule::enum(ChangeRequestStatus::class)],
        ]);

        $requests = SectorChangeRequest::with([
            'user:id,name,email,sector_id',
            'fromSector:id,name,code',
            'toSector:id,name,code',
            'decider:id,name',
        ])
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->orderByDesc('id')
            ->paginate(15);

        return $this->paginated('Demandes de changement de secteur.', $requests, fn (SectorChangeRequest $item) => $this->serialize($item));
    }

    /**
     * Approbation : l'éboueur change de secteur et la contrainte d'attente est libérée.
     */
    public function approve(Request $request, int $sectorChangeRequest): JsonResponse
    {
        return DB::transaction(function () use ($request, $sectorChangeRequest) {
            $changeRequest = SectorChangeRequest::with(['user:id,name,sector_id', 'fromSector:id,name,code', 'toSector:id,name,code'])
                ->lockForUpdate()
                ->find($sectorChangeRequest);

            if ($changeRequest === null) {
                return $this->ok('Demande introuvable.', null, 404);
            }

            if ($changeRequest->status !== ChangeRequestStatus::Pending) {
                return response()->json(['message' => 'Cette demande a déjà été traitée.'], 409);
            }

            // Verrou sur l'éboueur avant de changer son secteur.
            $collector = User::whereKey($changeRequest->user_id)->lockForUpdate()->firstOrFail();
            $previousSectorId = $collector->sector_id;

            $collector->forceFill(['sector_id' => $changeRequest->to_sector_id])->save();

            $changeRequest->forceFill([
                'status' => ChangeRequestStatus::Approved,
                'decided_by' => $request->user()->id,
                'decided_at' => now(),
                // La demande quitte l'état « en attente » : la contrainte est libérée.
                'pending_user_id' => null,
            ])->save();

            $this->auditLogger->log('sector_change_request.approved', $request->user(), SectorChangeRequest::class, $changeRequest->id, [
                'status' => ChangeRequestStatus::Pending->value,
                'sector_id' => $previousSectorId,
            ], [
                'status' => ChangeRequestStatus::Approved->value,
                'sector_id' => $changeRequest->to_sector_id,
            ], $request);

            return $this->ok('Demande approuvée.', $this->serialize($changeRequest->load(['user:id,name,email', 'fromSector:id,name,code', 'toSector:id,name,code'])));
        });
    }

    /**
     * Refus, avec motif optionnel stocké dans `decision_note`.
     */
    public function reject(Request $request, int $sectorChangeRequest): JsonResponse
    {
        $data = $request->validate([
            'decision_note' => ['nullable', 'string', 'max:500'],
            'reason' => ['nullable', 'string', 'max:500'],
        ]);

        return DB::transaction(function () use ($request, $sectorChangeRequest, $data) {
            $changeRequest = SectorChangeRequest::with(['user:id,name,email', 'fromSector:id,name,code', 'toSector:id,name,code'])
                ->lockForUpdate()
                ->find($sectorChangeRequest);

            if ($changeRequest === null) {
                return $this->ok('Demande introuvable.', null, 404);
            }

            if ($changeRequest->status !== ChangeRequestStatus::Pending) {
                return response()->json(['message' => 'Cette demande a déjà été traitée.'], 409);
            }

            $changeRequest->forceFill([
                'status' => ChangeRequestStatus::Rejected,
                'decided_by' => $request->user()->id,
                'decided_at' => now(),
                // `reason` est accepté comme alias de `decision_note` côté client.
                'decision_note' => $data['decision_note'] ?? $data['reason'] ?? null,
                'pending_user_id' => null,
            ])->save();

            $this->auditLogger->log('sector_change_request.rejected', $request->user(), SectorChangeRequest::class, $changeRequest->id, [
                'status' => ChangeRequestStatus::Pending->value,
            ], [
                'status' => ChangeRequestStatus::Rejected->value,
                'decision_note' => $changeRequest->decision_note,
            ], $request);

            return $this->ok('Demande refusée.', $this->serialize($changeRequest));
        });
    }

    private function serialize(SectorChangeRequest $item): array
    {
        return [
            'id' => $item->id,
            'status' => $item->status->value,
            'user' => $item->user === null ? null : [
                'id' => $item->user->id,
                'name' => $item->user->name,
                'email' => $item->user->email,
            ],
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
            'decided_by' => $item->decider === null ? null : [
                'id' => $item->decider->id,
                'name' => $item->decider->name,
            ],
            'decided_at' => $item->decided_at?->toIso8601String(),
            'created_at' => $item->created_at?->toIso8601String(),
        ];
    }
}
