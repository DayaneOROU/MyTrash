<?php

namespace App\Http\Controllers\Api\Household;

use App\Enums\ReportStatus;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Report;
use App\Models\User;
use App\Services\AuditLogger;
use App\Services\SectorLocator;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class LocationController extends Controller
{
    use ApiResponse;

    public function __construct(
        private readonly SectorLocator $sectorLocator,
        private readonly AuditLogger $auditLogger,
    ) {}

    /**
     * Met à jour la position du ménage et re-détecte son secteur.
     */
    public function update(Request $request): JsonResponse
    {
        // Règles de validation appliquées directement dans le contrôleur.
        $data = $request->validate([
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
        ], [
            'latitude.required' => 'La latitude est obligatoire.',
            'latitude.between' => 'La latitude doit être comprise entre -90 et 90.',
            'longitude.required' => 'La longitude est obligatoire.',
            'longitude.between' => 'La longitude doit être comprise entre -180 et 180.',
        ]);

        $latitude = (float) $data['latitude'];
        $longitude = (float) $data['longitude'];

        // Le nouveau point doit tomber dans un secteur (tolérance de config/mytrash.php).
        $sector = $this->sectorLocator->find($latitude, $longitude);

        if ($sector === null) {
            return $this->invalid('Votre position est hors des secteurs couverts.', [
                'latitude' => ['Votre position est hors des secteurs couverts.'],
            ], 422);
        }

        return DB::transaction(function () use ($request, $latitude, $longitude, $sector) {
            // Verrou sur le ménage : évite un changement de position pendant un signalement.
            $household = User::whereKey($request->user()->id)->lockForUpdate()->firstOrFail();

            $hasPending = Report::where('household_id', $household->id)
                ->where('status', ReportStatus::Pending)
                ->lockForUpdate()
                ->exists();

            if ($hasPending) {
                return $this->invalid('Impossible de changer de position : un signalement est en attente.', [
                    'latitude' => ['Un signalement est en attente.'],
                ], 422);
            }

            $old = [
                'latitude' => $household->latitude === null ? null : (float) $household->latitude,
                'longitude' => $household->longitude === null ? null : (float) $household->longitude,
                'sector_id' => $household->sector_id,
            ];

            $household->forceFill([
                'latitude' => $latitude,
                'longitude' => $longitude,
                'sector_id' => $sector->id,
            ])->save();

            $this->auditLogger->log('household.location.updated', $household, User::class, $household->id, $old, [
                'latitude' => $latitude,
                'longitude' => $longitude,
                'sector_id' => $sector->id,
            ], $request);

            return $this->ok('Position mise à jour.', [
                'latitude' => (float) $household->latitude,
                'longitude' => (float) $household->longitude,
                'sector' => [
                    'id' => $sector->id,
                    'name' => $sector->name,
                    'code' => $sector->code,
                ],
            ]);
        });
    }
}
