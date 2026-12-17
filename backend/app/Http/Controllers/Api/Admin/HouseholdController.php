<?php

namespace App\Http\Controllers\Api\Admin;

use App\Enums\Role as RoleEnum;
use App\Http\Controllers\Api\Concerns\AdminScope;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class HouseholdController extends Controller
{
    use AdminScope, ApiResponse;

    /**
     * Lecture seule des ménages du périmètre de l'administrateur.
     */
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'sector_id' => ['nullable', 'integer', 'exists:sectors,id'],
            'search' => ['nullable', 'string', 'max:100'],
        ]);

        $sectorId = $this->actingSectorId($request) ?? ($data['sector_id'] ?? null);

        $households = User::with('sector:id,name,code')
            ->withCount(['reports as pending_reports_count' => fn ($query) => $query->whereNotNull('pending_household_id')])
            ->whereHas('role', fn ($query) => $query->where('name', RoleEnum::Household->value))
            ->when($sectorId !== null, fn ($query) => $query->where('sector_id', $sectorId))
            ->when($data['search'] ?? null, function ($query, $search) {
                $query->where(fn ($inner) => $inner
                    ->where('name', 'like', "%{$search}%")
                    ->orWhere('email', 'like', "%{$search}%")
                    ->orWhere('phone', 'like', "%{$search}%"));
            })
            ->orderBy('name')
            ->paginate(15);

        return $this->paginated('Ménages.', $households, fn (User $household) => $this->serialize($household));
    }

    /**
     * Détail d'un ménage ; 404 s'il est hors du périmètre.
     */
    public function show(Request $request, int $household): JsonResponse
    {
        $sectorId = $this->actingSectorId($request);

        $model = User::with(['sector:id,name,code'])
            ->withCount(['reports', 'reports as pending_reports_count' => fn ($query) => $query->whereNotNull('pending_household_id')])
            ->whereHas('role', fn ($query) => $query->where('name', RoleEnum::Household->value))
            ->when($sectorId !== null, fn ($query) => $query->where('sector_id', $sectorId))
            ->findOrFail($household);

        return $this->ok('Ménage.', $this->serialize($model, detailed: true));
    }

    private function serialize(User $household, bool $detailed = false): array
    {
        $data = [
            'id' => $household->id,
            'name' => $household->name,
            'email' => $household->email,
            'phone' => $household->phone,
            'address_note' => $household->address_note,
            'latitude' => $household->latitude === null ? null : (float) $household->latitude,
            'longitude' => $household->longitude === null ? null : (float) $household->longitude,
            'is_active' => (bool) $household->is_active,
            'sector' => $household->sector === null ? null : [
                'id' => $household->sector->id,
                'name' => $household->sector->name,
                'code' => $household->sector->code,
            ],
            'pending_reports_count' => (int) ($household->pending_reports_count ?? 0),
            'created_at' => $household->created_at?->toIso8601String(),
        ];

        if ($detailed) {
            $data['reports_count'] = (int) ($household->reports_count ?? 0);
            $data['last_login_at'] = $household->last_login_at?->toIso8601String();
        }

        return $data;
    }
}
