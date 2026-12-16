<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureRole
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $roleName = $request->user()?->role?->name;

        if ($roleName === null || ! in_array($roleName, $roles, true)) {
            if ($request->is('api/*') || $request->expectsJson()) {
                return response()->json([
                    'message' => 'Accès refusé pour ce rôle.',
                    'code' => 'forbidden_role',
                ], 403);
            }

            abort(403, "Accès réservé aux administrateurs.");
        }

        return $next($request);
    }
}
