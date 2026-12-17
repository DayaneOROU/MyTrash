<?php

namespace App\Http\Controllers\Api\Admin;

use App\Enums\ReportStatus;
use App\Enums\Role as RoleEnum;
use App\Http\Controllers\Api\Concerns\AdminScope;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Report;
use App\Models\Sector;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class StatsController extends Controller
{
    use AdminScope, ApiResponse;

    /**
     * Compteurs du tableau de bord administrateur.
     */
    public function index(Request $request): JsonResponse
    {
        $sectorId = $this->actingSectorId($request);
        $isSuperAdmin = $this->isSuperAdmin($request);

        // Compteurs globaux (ou restreints au secteur de l'admin).
        $households = User::whereHas('role', fn ($query) => $query->where('name', RoleEnum::Household->value))
            ->when($sectorId !== null, fn ($query) => $query->where('sector_id', $sectorId))
            ->count();

        $collectors = User::whereHas('role', fn ($query) => $query->where('name', RoleEnum::Collector->value))
            ->when($sectorId !== null, fn ($query) => $query->where('sector_id', $sectorId))
            ->count();

        $pendingReports = Report::where('status', ReportStatus::Pending)
            ->when($sectorId !== null, fn ($query) => $query->where('sector_id', $sectorId))
            ->count();

        $collectedToday = Report::where('status', ReportStatus::Collected)
            ->whereDate('collected_at', now()->toDateString())
            ->when($sectorId !== null, fn ($query) => $query->where('sector_id', $sectorId))
            ->count();

        $data = [
            'households' => $households,
            'collectors' => $collectors,
            'pending_reports' => $pendingReports,
            'collected_today' => $collectedToday,
        ];

        // Détail par secteur réservé au super_admin.
        if ($isSuperAdmin) {
            $data['by_sector'] = $this->perSector();
        }

        return $this->ok('Statistiques.', $data);
    }

    /**
     * Agrégats par secteur en trois requêtes groupées (pas de N+1).
     */
    private function perSector(): array
    {
        $households = User::query()
            ->selectRaw('sector_id, count(*) as total')
            ->whereHas('role', fn ($query) => $query->where('name', RoleEnum::Household->value))
            ->whereNotNull('sector_id')
            ->groupBy('sector_id')
            ->pluck('total', 'sector_id');

        $collectors = User::query()
            ->selectRaw('sector_id, count(*) as total')
            ->whereHas('role', fn ($query) => $query->where('name', RoleEnum::Collector->value))
            ->whereNotNull('sector_id')
            ->groupBy('sector_id')
            ->pluck('total', 'sector_id');

        $pending = Report::query()
            ->selectRaw('sector_id, count(*) as total')
            ->where('status', ReportStatus::Pending)
            ->groupBy('sector_id')
            ->pluck('total', 'sector_id');

        $collectedToday = Report::query()
            ->selectRaw('sector_id, count(*) as total')
            ->where('status', ReportStatus::Collected)
            ->whereDate('collected_at', now()->toDateString())
            ->groupBy('sector_id')
            ->pluck('total', 'sector_id');

        return Sector::orderBy('id')->get()->map(fn (Sector $sector) => [
            'sector_id' => $sector->id,
            'sector_name' => $sector->name,
            'sector_code' => $sector->code,
            'households' => (int) ($households[$sector->id] ?? 0),
            'collectors' => (int) ($collectors[$sector->id] ?? 0),
            'pending_reports' => (int) ($pending[$sector->id] ?? 0),
            'collected_today' => (int) ($collectedToday[$sector->id] ?? 0),
        ])->all();
    }
}
