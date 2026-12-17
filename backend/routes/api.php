<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\Collector;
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
    Route::post('register', [AuthController::class, 'register'])->middleware('throttle:10,1');
    Route::post('login', [AuthController::class, 'login'])->middleware('throttle:login');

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
        // cf. phase 4 (routes communes + sous-groupe role:super_admin)
    });

    // --- Jetons d'appareil (tous rôles) -------------------------------------
    // cf. phase 5
});
