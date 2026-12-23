<?php

use App\Http\Controllers\Api\Admin;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\Collector;
use App\Http\Controllers\Api\DeviceTokenController;
use App\Http\Controllers\Api\Household;
use App\Http\Controllers\Api\MapController;
use Illuminate\Support\Facades\Route;

/*
 |--------------------------------------------------------------------------
 | Authentification (public + connecté)
 |--------------------------------------------------------------------------
 | Routes existantes conservées telles quelles : inscription ménage,
 | connexion (API mobile), déconnexion, profil et changement de mot de passe.
 */
Route::prefix('auth')->group(function () {
    Route::post('register', [AuthController::class, 'register'])->middleware('throttle:register');
    Route::post('login', [AuthController::class, 'login'])->middleware('throttle:login');
    Route::post('forgot-password', [\App\Http\Controllers\Api\PasswordResetController::class, 'forgot'])
        ->middleware('throttle:password-forgot');
    Route::post('reset-password', [\App\Http\Controllers\Api\PasswordResetController::class, 'reset'])
        ->middleware('throttle:password-reset');

    Route::middleware(['auth:sanctum', 'active'])->group(function () {
        Route::post('logout', [AuthController::class, 'logout']);
        Route::get('me', [AuthController::class, 'me']);
        Route::post('change-password', [AuthController::class, 'changePassword']);
    });
});

/*
 |--------------------------------------------------------------------------
 | Routes métier : tout utilisateur authentifié, actif, ayant changé son mot de passe
 |--------------------------------------------------------------------------
 | Chaque groupe est cloisonné par le middleware `role`, les requêtes Eloquent
 | assurant ensuite le cloisonnement par secteur.
 */
Route::middleware(['auth:sanctum', 'active', 'password.changed'])->group(function () {
    // --- Ménage -------------------------------------------------------------
    Route::prefix('household')->middleware('role:household')->name('household.')->group(function () {
        Route::post('reports', [Household\ReportController::class, 'store'])->name('reports.store');
        Route::get('reports', [Household\ReportController::class, 'index'])->name('reports.index');
        Route::get('reports/{report}', [Household\ReportController::class, 'show'])
            ->whereNumber('report')->name('reports.show');
        Route::patch('reports/{report}/cancel', [Household\ReportController::class, 'cancel'])
            ->whereNumber('report')->name('reports.cancel');

        // État de l'écran d'accueil : signalement en attente ou null.
        Route::get('status', [Household\ReportController::class, 'status'])->name('status');

        // Position du ménage (re-détecte le secteur via SectorLocator).
        Route::patch('location', [Household\LocationController::class, 'update'])->name('location.update');
    });

    // --- Éboueur ------------------------------------------------------------
    Route::prefix('collector')->middleware('role:collector')->name('collector.')->group(function () {
        Route::get('reports', [Collector\ReportController::class, 'index'])->name('reports.index');
        Route::post('reports/{report}/collect', [Collector\ReportController::class, 'collect'])
            ->whereNumber('report')->name('reports.collect');

        // Tournée « plus proche voisin enchaîné ».
        Route::get('route', [Collector\RouteController::class, 'index'])->name('route.index');

        // Position en direct (cache 10 minutes, pas de colonne dédiée).
        Route::post('location', [Collector\ReportController::class, 'updateLocation'])->name('location.store');

        // Secteurs disponibles pour une demande de changement (hors le sien).
        Route::get('sectors', [Collector\SectorController::class, 'index'])->name('sectors.index');

        // Demandes de changement de secteur.
        Route::get('sector-change-requests', [Collector\SectorChangeRequestController::class, 'index'])
            ->name('sector-change-requests.index');
        Route::post('sector-change-requests', [Collector\SectorChangeRequestController::class, 'store'])
            ->name('sector-change-requests.store');

        // Carte des ménages du secteur.
        Route::get('map', [MapController::class, 'index'])->name('map');
    });

    // --- Administration -----------------------------------------------------
    Route::prefix('admin')->middleware('role:super_admin,sector_admin')->name('admin.')->group(function () {
        // Tableau de bord et lecture (cloisonnés par secteur dans les contrôleurs).
        Route::get('stats', [Admin\StatsController::class, 'index'])->name('stats');
        Route::get('reports', [Admin\ReportController::class, 'index'])->name('reports.index');

        // Série quotidienne : déclarée AVANT toute route paramétrée `reports/{...}`
        // pour éviter qu'un identifiant ne soit interprété comme « series ».
        Route::get('reports/series', [Admin\ReportController::class, 'series'])->name('reports.series');
        Route::get('households', [Admin\HouseholdController::class, 'index'])->name('households.index');
        Route::get('households/{household}', [Admin\HouseholdController::class, 'show'])
            ->whereNumber('household')->name('households.show');
        Route::get('map', [MapController::class, 'index'])->name('map');

        // Comptes : le sector_admin est limité aux éboueurs de son secteur.
        Route::get('users', [Admin\UserController::class, 'index'])->name('users.index');
        Route::post('users', [Admin\UserController::class, 'store'])->name('users.store');
        Route::get('users/{user}', [Admin\UserController::class, 'show'])->whereNumber('user')->name('users.show');
        Route::put('users/{user}', [Admin\UserController::class, 'update'])->whereNumber('user')->name('users.update');
        Route::patch('users/{user}/activate', [Admin\UserController::class, 'activate'])
            ->whereNumber('user')->name('users.activate');
        Route::patch('users/{user}/deactivate', [Admin\UserController::class, 'deactivate'])
            ->whereNumber('user')->name('users.deactivate');
        Route::delete('users/{user}', [Admin\UserController::class, 'destroy'])
            ->whereNumber('user')->name('users.destroy');
        Route::post('users/{user}/reset-password', [Admin\UserController::class, 'resetPassword'])
            ->whereNumber('user')->name('users.reset-password');

        // Secteurs : lecture pour les deux rôles, écriture réservée au super_admin.
        Route::get('sectors', [Admin\SectorController::class, 'index'])->name('sectors.index');
        Route::get('sectors/{sector}', [Admin\SectorController::class, 'show'])
            ->whereNumber('sector')->name('sectors.show');

        // Sous-groupe réservé au super_admin.
        Route::middleware('role:super_admin')->group(function () {
            Route::post('sectors', [Admin\SectorController::class, 'store'])->name('sectors.store');
            Route::put('sectors/{sector}', [Admin\SectorController::class, 'update'])
                ->whereNumber('sector')->name('sectors.update');
            Route::delete('sectors/{sector}', [Admin\SectorController::class, 'destroy'])
                ->whereNumber('sector')->name('sectors.destroy');

            Route::get('sector-change-requests', [Admin\SectorChangeRequestController::class, 'index'])
                ->name('sector-change-requests.index');
            Route::patch('sector-change-requests/{sectorChangeRequest}/approve', [Admin\SectorChangeRequestController::class, 'approve'])
                ->whereNumber('sectorChangeRequest')->name('sector-change-requests.approve');
            Route::patch('sector-change-requests/{sectorChangeRequest}/reject', [Admin\SectorChangeRequestController::class, 'reject'])
                ->whereNumber('sectorChangeRequest')->name('sector-change-requests.reject');

            Route::get('audit-logs', [Admin\AuditLogController::class, 'index'])->name('audit-logs.index');
        });
    });

    // --- Commun -------------------------------------------------------------

    // Secteur de l'utilisateur connecté (pas besoin de rôle).
    Route::get('sector', [Admin\SectorController::class, 'mine'])->name('sector.mine');

    // Modification du profil de l'utilisateur connecté (nom, téléphone, repère d'adresse).
    Route::patch('auth/me', [\App\Http\Controllers\Api\ProfileController::class, 'update'])->name('auth.profile.update');

    // --- Jetons d'appareil (tous rôles) -------------------------------------
    Route::post('device-tokens', [DeviceTokenController::class, 'store'])->name('device-tokens.store');
    Route::delete('device-tokens/{token}', [DeviceTokenController::class, 'destroy'])
        ->where('token', '.*')->name('device-tokens.destroy');
});
