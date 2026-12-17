<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Api\Concerns\AdminScope;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Sector;
use App\Models\User;
use App\Services\AuditLogger;
use Closure;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class SectorController extends Controller
{
    use AdminScope, ApiResponse;

    public function __construct(private readonly AuditLogger $auditLogger) {}

    /**
     * Le super_admin voit tous les secteurs, le sector_admin uniquement le sien.
     */
    public function index(Request $request): JsonResponse
    {
        $sectorId = $this->actingSectorId($request);

        $sectors = Sector::query()
            ->withCount(['users', 'reports'])
            ->when($sectorId !== null, fn ($query) => $query->where('id', $sectorId))
            ->orderBy('name')
            ->paginate(15);

        return $this->paginated('Secteurs.', $sectors, fn (Sector $sector) => $this->serialize($sector));
    }

    /**
     * Secteur de l'utilisateur connecté.
     * Super_admin sans secteur → 200 avec data = null et message spécifique.
     */
    public function mine(Request $request): JsonResponse
    {
        $sector = $request->user()->sector;

        if ($sector === null) {
            return $this->ok('Aucun secteur associé à ce compte.', null);
        }

        // On ne renvoie que les 4 champs demandés.
        return $this->ok('Secteur.', [
            'id' => $sector->id,
            'name' => $sector->name,
            'code' => $sector->code,
            'boundary' => $sector->boundary,
        ]);
    }

    /**
     * Le super_admin voit tous les secteurs, le sector_admin uniquement le sien.
     */
    public function show(Request $request, int $sector): JsonResponse
    {
        $sectorId = $this->actingSectorId($request);

        $model = Sector::withCount(['users', 'reports'])
            ->when($sectorId !== null, fn ($query) => $query->where('id', $sectorId))
            ->findOrFail($sector);

        return $this->ok('Secteur.', $this->serialize($model));
    }

    /**
     * Création (super_admin uniquement, cf. routes).
     */
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:100', 'unique:sectors,name'],
            'code' => ['required', 'string', 'max:20', 'unique:sectors,code'],
            'description' => ['nullable', 'string', 'max:255'],
            'boundary' => ['nullable', $this->boundaryRule()],
        ], [
            'name.unique' => 'Ce nom de secteur existe déjà.',
            'code.unique' => 'Ce code de secteur existe déjà.',
        ]);

        $sector = Sector::create([
            'name' => $data['name'],
            'code' => $data['code'],
            'description' => $data['description'] ?? null,
            'boundary' => isset($data['boundary']) ? $this->normalizeBoundary($data['boundary']) : null,
        ]);

        $this->auditLogger->log('sector.created', $request->user(), Sector::class, $sector->id, null, [
            'name' => $sector->name,
            'code' => $sector->code,
        ], $request);

        return $this->created('Secteur créé.', $this->serialize($sector));
    }

    public function update(Request $request, int $sector): JsonResponse
    {
        $model = Sector::findOrFail($sector);

        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:100', Rule::unique('sectors', 'name')->ignore($model->id)],
            'code' => ['sometimes', 'string', 'max:20', Rule::unique('sectors', 'code')->ignore($model->id)],
            'description' => ['sometimes', 'nullable', 'string', 'max:255'],
            'boundary' => ['sometimes', 'nullable', $this->boundaryRule()],
        ]);

        $old = ['name' => $model->name, 'code' => $model->code, 'description' => $model->description];

        if (array_key_exists('boundary', $data)) {
            $data['boundary'] = $data['boundary'] === null ? null : $this->normalizeBoundary($data['boundary']);
        }

        $model->fill($data)->save();

        $this->auditLogger->log('sector.updated', $request->user(), Sector::class, $model->id, $old, [
            'name' => $model->name,
            'code' => $model->code,
        ], $request);

        return $this->ok('Secteur mis à jour.', $this->serialize($model));
    }

    /**
     * Suppression logique, refusée si des comptes actifs y sont rattachés.
     */
    public function destroy(Request $request, int $sector): JsonResponse
    {
        $model = Sector::findOrFail($sector);

        $activeUsers = User::where('sector_id', $model->id)->where('is_active', true)->count();

        if ($activeUsers > 0) {
            return $this->invalid(
                "Impossible de supprimer ce secteur : {$activeUsers} compte(s) actif(s) y sont rattachés.",
                [],
                422
            );
        }

        $model->delete();

        $this->auditLogger->log('sector.deleted', $request->user(), Sector::class, $model->id, [
            'name' => $model->name,
            'code' => $model->code,
        ], null, $request);

        return $this->ok('Secteur supprimé.', null);
    }

    /**
     * Périmètre GeoJSON : Polygon, ou Feature dont la géométrie est un Polygon.
     */
    private function boundaryRule(): Closure
    {
        return function (string $attribute, mixed $value, Closure $fail): void {
            $ring = $this->extractRing($value);

            if ($ring === null) {
                $fail('Le périmètre doit être un GeoJSON Polygon valide (coordonnées [longitude, latitude]).');

                return;
            }

            if (count($ring) < 3) {
                $fail('Le périmètre doit contenir au moins 3 points.');

                return;
            }

            foreach ($ring as $point) {
                if ($point[0] < -180 || $point[0] > 180 || $point[1] < -90 || $point[1] > 90) {
                    $fail('Coordonnées hors limites : longitude -180..180, latitude -90..90.');

                    return;
                }
            }
        };
    }

    /**
     * Extrait l'anneau extérieur après validation, ou null si la structure est invalide.
     *
     * @return array<int, array{0: float, 1: float}>|null
     */
    private function extractRing(mixed $boundary): ?array
    {
        // Accepte aussi une chaîne JSON (client peu strict).
        if (is_string($boundary)) {
            $boundary = json_decode($boundary, true);
        }

        if (! is_array($boundary)) {
            return null;
        }

        // Feature GeoJSON : on descend dans la géométrie.
        if (($boundary['type'] ?? null) === 'Feature') {
            $boundary = $boundary['geometry'] ?? null;

            if (! is_array($boundary)) {
                return null;
            }
        }

        if (($boundary['type'] ?? null) !== 'Polygon') {
            return null;
        }

        $ring = $boundary['coordinates'][0] ?? null;

        if (! is_array($ring)) {
            return null;
        }

        $points = [];

        foreach ($ring as $position) {
            if (! is_array($position) || ! isset($position[0], $position[1])
                || ! is_numeric($position[0]) || ! is_numeric($position[1])) {
                return null;
            }

            $points[] = [(float) $position[0], (float) $position[1]];
        }

        return $points;
    }

    /**
     * Stocke toujours la même forme : Polygon + anneau extérieur.
     */
    private function normalizeBoundary(mixed $boundary): array
    {
        $ring = $this->extractRing($boundary);

        return [
            'type' => 'Polygon',
            'coordinates' => [$ring],
        ];
    }

    private function serialize(Sector $sector): array
    {
        return [
            'id' => $sector->id,
            'name' => $sector->name,
            'code' => $sector->code,
            'description' => $sector->description,
            'boundary' => $sector->boundary,
            'users_count' => (int) ($sector->users_count ?? 0),
            'reports_count' => (int) ($sector->reports_count ?? 0),
            'created_at' => $sector->created_at?->toIso8601String(),
        ];
    }
}
