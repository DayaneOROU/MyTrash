<?php

use App\Http\Controllers\ProfileController;
use Illuminate\Support\Facades\Route;

Route::redirect('/', '/login');

Route::middleware(['auth', 'active', 'password.changed', 'role:super_admin,sector_admin'])->group(function () {
    Route::get('/dashboard', fn () => view('dashboard'))->name('dashboard');
    // Nom distinct de la route API « admin.map » (/api/admin/map) pour éviter la collision.
    Route::get('/admin/map', fn () => view('admin.map', ['title' => 'Carte']))->name('admin.map.page');
    Route::get('/admin/reports', fn () => view('admin.placeholder', ['title' => 'Signalements']))->name('admin.reports');
    Route::get('/admin/households', fn () => view('admin.placeholder', ['title' => 'Ménages']))->name('admin.households');
    Route::get('/admin/users', fn () => view('admin.users', [
        'title' => auth()->user()->role?->name === 'sector_admin' ? 'Éboueurs' : 'Comptes',
    ]))->name('admin.users');

    // Routes réservées au super_admin
    Route::middleware('role:super_admin')->group(function () {
        Route::get('/admin/sectors', fn () => view('admin.placeholder', ['title' => 'Secteurs']))->name('admin.sectors');
        Route::get('/admin/sector-change-requests', fn () => view('admin.placeholder', ['title' => 'Demandes de secteur']))->name('admin.sector-change-requests');
        Route::get('/admin/audit-logs', fn () => view('admin.placeholder', ['title' => 'Journal d\'audit']))->name('admin.audit-logs');
    });
});

Route::middleware(['auth', 'active'])->group(function () {
    Route::get('/profile', [ProfileController::class, 'edit'])->name('profile.edit');
    Route::put('/password', [ProfileController::class, 'updatePassword'])->name('password.update');
});

require __DIR__.'/auth.php';
