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
