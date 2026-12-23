<?php

namespace App\Providers;

use App\Services\LoginService;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        // Limite de connexion par couple e-mail + IP, partagée API / web.
        RateLimiter::for('login', function (Request $request) {
            $key = LoginService::throttleKey((string) $request->input('email'), $request->ip());

            return Limit::perMinute(10)->by($key)->response(
                fn (Request $request, array $headers) => response()->json([
                    'message' => 'Trop de tentatives de connexion. Réessayez dans une minute.',
                    'code' => 'too_many_attempts',
                ], 429, $headers)
            );
        });

        // Limite d'inscription par IP, même format de 429 que la connexion.
        RateLimiter::for('register', function (Request $request) {
            return Limit::perMinute(10)->by('register|'.$request->ip())->response(
                fn (Request $request, array $headers) => response()->json([
                    'message' => 'Trop de tentatives. Réessayez dans une minute.',
                    'code' => 'too_many_attempts',
                ], 429, $headers)
            );
        });

        RateLimiter::for('password-forgot', function (Request $request) {
            $key = 'password-forgot|'.mb_strtolower(trim((string) $request->input('email'))).'|'.$request->ip();

            return Limit::perMinute(5)->by($key)->response(
                fn (Request $request, array $headers) => response()->json([
                    'message' => 'Trop de demandes. Réessayez dans une minute.',
                    'code' => 'too_many_attempts',
                ], 429, $headers)
            );
        });

        RateLimiter::for('password-reset', function (Request $request) {
            $key = 'password-reset|'.mb_strtolower(trim((string) $request->input('email'))).'|'.$request->ip();

            return Limit::perMinute(10)->by($key)->response(
                fn (Request $request, array $headers) => response()->json([
                    'message' => 'Trop de tentatives. Réessayez dans une minute.',
                    'code' => 'too_many_attempts',
                ], 429, $headers)
            );
        });

        \App\Models\Report::observe(\App\Observers\ReportObserver::class);
    }
}
