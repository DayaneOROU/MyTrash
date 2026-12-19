<?php

namespace App\Http\Controllers\Api\Admin;

use App\Enums\ReportStatus;
use App\Http\Controllers\Api\Concerns\AdminScope;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Report;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class ReportController extends Controller
{
    use AdminScope, ApiResponse;

    /**
     * Série quotidienne des signalements (7 ou 30 jours) — endpoint ADDITIF.
     *
     * Une seule requête SQL groupée (jour + statut) ; la continuité de la série
     * (jours sans signalement à 0, ordre du plus ancien au plus récent) est
     * construite en PHP, sans boucle de requête par jour.
     */
    public function series(Request $request): JsonResponse
    {
        $data = $request->validate([
            'days' => ['nullable', 'integer', Rule::in([7, 30])],
            'sector_id' => ['nullable', 'integer', 'exists:sectors,id'],
        ]);

        $days = (int) ($data['days'] ?? 7);

        // Le sector_admin est borné à son secteur, quoi qu'il demande (même règle
        // que pour la liste des signalements).
        $sectorId = $this->actingSectorId($request) ?? ($data['sector_id'] ?? null);

        // Fenêtre glissante : de (days - 1) jours avant aujourd'hui à aujourd'hui,
        // en fuseau de l'application (Africa/Porto-Novo), comme le reste de l'API.
        $start = now()->startOfDay()->subDays($days - 1);

        // Colonne de rattachement : `reported_at` (date de CRÉATION du signalement).
        $rows = Report::query()
            ->selectRaw('DATE(reported_at) as day, status, COUNT(*) as total')
            ->where('reported_at', '>=', $start)
            ->when($sectorId !== null, fn ($query) => $query->where('sector_id', $sectorId))
            ->groupBy('day', 'status')
            ->get();

        // Pivot en mémoire : date => [statut => total]
        $byDay = [];
        foreach ($rows as $row) {
            $day = (string) $row->day;
            $status = $row->status instanceof ReportStatus
                ? $row->status->value
                : (string) $row->status;

            $byDay[$day][$status] = (int) $row->total;
        }

        // Série continue : un élément par jour, même sans signalement
        $series = [];
        for ($offset = 0; $offset < $days; $offset++) {
            $date = $start->copy()->addDays($offset)->toDateString();
            $pending = $byDay[$date]['pending'] ?? 0;
            $collected = $byDay[$date]['collected'] ?? 0;
            $cancelled = $byDay[$date]['cancelled'] ?? 0;

            $series[] = [
                'date' => $date,
                'pending' => $pending,
                'collected' => $collected,
                'cancelled' => $cancelled,
                'total' => $pending + $collected + $cancelled,
            ];
        }

        return $this->ok('Série quotidienne des signalements.', $series);
    }

    /**
     * Liste des signalements filtrée (statut, secteur, période), paginée.
     */
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'status' => ['nullable', Rule::enum(ReportStatus::class)],
            'sector_id' => ['nullable', 'integer', 'exists:sectors,id'],
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date', 'after_or_equal:from'],
        ]);

        // Le sector_admin est borné à son secteur, quoi qu'il demande.
        $sectorId = $this->actingSectorId($request) ?? ($data['sector_id'] ?? null);

        $reports = Report::with([
            'household:id,name,email,phone',
            'sector:id,name,code',
            'collector:id,name',
        ])
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->when($sectorId !== null, fn ($query) => $query->where('sector_id', $sectorId))
            ->when($data['from'] ?? null, fn ($query, $from) => $query->whereDate('reported_at', '>=', $from))
            ->when($data['to'] ?? null, fn ($query, $to) => $query->whereDate('reported_at', '<=', $to))
            ->orderByDesc('reported_at')
            ->orderByDesc('id')
            ->paginate(15);

        return $this->paginated('Signalements.', $reports, fn (Report $report) => [
            'id' => $report->id,
            'status' => $report->status->value,
            'latitude' => (float) $report->latitude,
            'longitude' => (float) $report->longitude,
            'reported_at' => $report->reported_at?->toIso8601String(),
            'collected_at' => $report->collected_at?->toIso8601String(),
            'household' => $report->household === null ? null : [
                'id' => $report->household->id,
                'name' => $report->household->name,
                'email' => $report->household->email,
                'phone' => $report->household->phone,
            ],
            'sector' => $report->sector === null ? null : [
                'id' => $report->sector->id,
                'name' => $report->sector->name,
                'code' => $report->sector->code,
            ],
            'collector' => $report->collector === null ? null : [
                'id' => $report->collector->id,
                'name' => $report->collector->name,
            ],
        ]);
    }
}
