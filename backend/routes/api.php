<?php

use App\Http\Controllers\Api\AuthController;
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
        // cf. phase 2
    });

    // --- Éboueur ------------------------------------------------------------
    Route::prefix('collector')->middleware('role:collector')->name('collector.')->group(function () {
        // cf. phase 3
    });

    // --- Administration -----------------------------------------------------
    Route::prefix('admin')->middleware('role:super_admin,sector_admin')->name('admin.')->group(function () {
        // cf. phase 4 (routes communes + sous-groupe role:super_admin)
    });

    // --- Jetons d'appareil (tous rôles) -------------------------------------
    // cf. phase 5
});
