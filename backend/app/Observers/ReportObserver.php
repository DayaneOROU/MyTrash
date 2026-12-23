<?php

namespace App\Observers;

use App\Enums\ReportStatus;
use App\Enums\Role as RoleEnum;
use App\Models\Report;
use App\Models\User;
use App\Services\FcmPushService;
use Illuminate\Support\Facades\DB;

class ReportObserver
{
    public function __construct(private readonly FcmPushService $push) {}

    public function created(Report $report): void
    {
        if ($report->status !== ReportStatus::Pending || $report->sector_id === null) {
            return;
        }

        $reportId = $report->id;
        $sectorId = $report->sector_id;

        DB::afterCommit(function () use ($reportId, $sectorId) {
            $collectorIds = User::where('sector_id', $sectorId)
                ->where('is_active', true)
                ->whereHas('role', fn ($query) => $query->where('name', RoleEnum::Collector->value))
                ->pluck('id')
                ->all();

            $this->push->sendToUsers(
                $collectorIds,
                'Nouveau signalement',
                'Une poubelle pleine a été signalée dans votre secteur.',
                [
                    'type' => 'report_created',
                    'report_id' => (string) $reportId,
                ],
            );
        });
    }

    public function updated(Report $report): void
    {
        if (! $report->wasChanged('status') || $report->status !== ReportStatus::Collected) {
            return;
        }

        if ($report->household_id === null) {
            return;
        }

        $reportId = $report->id;
        $householdId = $report->household_id;

        DB::afterCommit(function () use ($reportId, $householdId) {
            $this->push->sendToUsers(
                [$householdId],
                'Poubelle collectée',
                'Votre signalement a été traité par un éboueur.',
                [
                    'type' => 'report_collected',
                    'report_id' => (string) $reportId,
                ],
            );
        });
    }
}
