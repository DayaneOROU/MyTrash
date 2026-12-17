<?php

namespace App\Http\Controllers\Api;

use App\Enums\ReportStatus;
use App\Enums\Role as RoleEnum;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Report;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Carte partagée éboueur / administrateur : tous les ménages du périmètre,
 * colorés selon qu'ils ont ou non un signalement en attente.
 */
class MapController extends Controller
{
    use ApiResponse;

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $isSuperAdmin = $user->role?->name === RoleEnum::SuperAdmin->value;

        // Ménages localisés, avec leur secteur et leur rôle (rôle filtré plus bas).
        $households = User::query()
            ->with(['role:id,name', 'sector:id,name,code'])
            ->whereHas('role', fn ($query) => $query->where('name', RoleEnum::Household->value))
            ->whereNotNull('latitude')
            ->whereNotNull('longitude')
            ->when(! $isSuperAdmin, fn ($query) => $query->where('sector_id', $user->sector_id))
            ->when($isSuperAdmin && $request->filled('sector_id'), fn ($query) => $query->where('sector_id', (int) $request->query('sector_id')))
            ->orderBy('id')
            ->get();

        // Identifiants des ménages ayant au moins un signalement en attente (une seule requête).
        $pendingIds = Report::query()
            ->where('status', ReportStatus::Pending)
            ->whereIn('household_id', $households->pluck('id'))
            ->pluck('household_id')
            ->flip();

        $data = $households->map(fn (User $household) => [
            'id' => $household->id,
            'name' => $household->name,
            'latitude' => (float) $household->latitude,
            'longitude' => (float) $household->longitude,
            'sector' => $household->sector === null ? null : [
                'id' => $household->sector->id,
                'name' => $household->sector->name,
                'code' => $household->sector->code,
            ],
            // Vert : aucun signalement actif ; rouge : signalement en attente.
            'color' => $pendingIds->has($household->id) ? 'red' : 'green',
            'has_pending_report' => $pendingIds->has($household->id),
        ])->values();

        return $this->ok('Carte des ménages.', $data);
    }
}
