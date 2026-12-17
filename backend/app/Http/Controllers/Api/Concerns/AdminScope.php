<?php

namespace App\Http\Controllers\Api\Concerns;

use App\Enums\Role as RoleEnum;
use Illuminate\Http\Request;

/**
 * Cloisonnement des administrateurs : le super_admin voit tout,
 * le sector_admin est borné à son propre secteur.
 */
trait AdminScope
{
    protected function isSuperAdmin(Request $request): bool
    {
        return $request->user()?->role?->name === RoleEnum::SuperAdmin->value;
    }

    /**
     * Secteur imposé au sector_admin ; null pour le super_admin (aucune contrainte).
     */
    protected function actingSectorId(Request $request): ?int
    {
        return $this->isSuperAdmin($request) ? null : $request->user()?->sector_id;
    }
}
