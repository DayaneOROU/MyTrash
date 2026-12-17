<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureRole
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();

        // Pas d'utilisateur authentifié : 401 JSON pour l'API, redirection pour le web.
        if ($user === null) {
            if ($request->is('api/*') || $request->expectsJson()) {
                return response()->json(['message' => 'Non authentifié.'], 401);
            }

            return redirect()->route('login');
        }

        $roleName = $user->role?->name;

        // Rôle absent ou non autorisé : 403 JSON pour l'API, page 403 pour le web.
        if ($roleName === null || ! in_array($roleName, $roles, true)) {
            if ($request->is('api/*') || $request->expectsJson()) {
                return response()->json(['message' => 'Accès refusé pour votre rôle.'], 403);
            }

            abort(403, 'Accès réservé aux administrateurs.');
        }

        return $next($request);
    }
}
