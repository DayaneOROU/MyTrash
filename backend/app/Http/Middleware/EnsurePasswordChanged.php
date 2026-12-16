<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsurePasswordChanged
{
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->user()?->must_change_password) {
            if ($request->is('api/*') || $request->expectsJson()) {
                return response()->json([
                    'message' => 'Vous devez changer votre mot de passe avant de continuer.',
                    'code' => 'password_change_required',
                ], 403);
            }

            return redirect()->route('profile.edit')
                ->with('status', 'Vous devez changer votre mot de passe avant de continuer.');
        }

        return $next($request);
    }
}
