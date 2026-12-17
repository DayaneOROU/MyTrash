<?php

namespace App\Http\Controllers\Api\Collector;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Sector;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SectorController extends Controller
{
    use ApiResponse;

    /**
     * Tous les secteurs SAUF celui de l'éboueur connecté, triés par nom.
     * Sert au choix de destination d'une demande de changement de secteur.
     */
    public function index(Request $request): JsonResponse
    {
        $sectors = Sector::query()
            // Un éboueur sans secteur voit tous les secteurs.
            ->when($request->user()->sector_id !== null, fn ($query, $id) => $query->where('id', '!=', $id))
            ->orderBy('name')
            ->get(['id', 'name', 'code']);

        return $this->ok('Secteurs disponibles.', $sectors->map(fn (Sector $sector) => [
            'id' => $sector->id,
            'name' => $sector->name,
            'code' => $sector->code,
        ])->all());
    }
}
