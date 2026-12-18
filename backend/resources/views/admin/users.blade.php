@extends('layouts.admin')

@section('title', $title)

@section('content')
@php
    // Rôle de l'utilisateur connecté : la vue est partagée entre « Comptes » (super_admin)
    // et « Éboueurs » (sector_admin). Les droits réels restent contrôlés par l'API.
    $roleSlug = auth()->user()->role?->name;
    $isSuperAdmin = $roleSlug === 'super_admin';
@endphp

    {{-- Conteneur de la page : le JS lit le rôle et l'id courant dans ses data-* --}}
    <div id="users-page"
         data-role="{{ $roleSlug }}"
         data-current-user-id="{{ auth()->id() }}"
         data-sector-name="{{ auth()->user()->sector?->name ?? '' }}">

        {{-- En-tête : titre et bouton de création --}}
        <div class="d-flex justify-content-between align-items-center flex-wrap gap-2 mb-3">
            <div>
                <h2 class="mb-0">{{ $title }}</h2>
                <div class="text-muted small">
                    @if($isSuperAdmin)
                        Gérez les administrateurs de secteur et les éboueurs.
                    @else
                        Éboueurs affectés à votre secteur : {{ auth()->user()->sector?->name ?? '—' }}.
                    @endif
                </div>
            </div>
            <button type="button" id="user-create-btn" class="btn btn-primary">
                <i class="ti ti-plus me-1" aria-hidden="true"></i>
                {{ $isSuperAdmin ? 'Nouveau compte' : 'Nouvel éboueur' }}
            </button>
        </div>

        {{-- Filtres : uniquement les paramètres acceptés par GET /api/admin/users --}}
        <div class="card mb-3">
            <div class="card-body">
                <div class="user-filters">
                    <div class="flex-grow-1" style="min-width: 220px;">
                        <label class="form-label" for="filter-search">Recherche</label>
                        <input type="search" id="filter-search" class="form-control"
                               placeholder="Nom, e-mail ou téléphone" maxlength="100" autocomplete="off">
                    </div>

                    @if($isSuperAdmin)
                        <div style="min-width: 180px;">
                            <label class="form-label" for="filter-role">Rôle</label>
                            <select id="filter-role" class="form-select">
                                <option value="">Tous les rôles</option>
                                <option value="super_admin">Super administrateur</option>
                                <option value="sector_admin">Admin de secteur</option>
                                <option value="collector">Éboueur</option>
                                <option value="household">Ménage</option>
                            </select>
                        </div>

                        <div style="min-width: 180px;">
                            <label class="form-label" for="filter-sector">Secteur</label>
                            <select id="filter-sector" class="form-select">
                                <option value="">Tous les secteurs</option>
                            </select>
                        </div>
                    @endif

                    <div style="min-width: 150px;">
                        <label class="form-label" for="filter-status">Statut</label>
                        <select id="filter-status" class="form-select">
                            <option value="">Tous</option>
                            <option value="1">Actif</option>
                            <option value="0">Désactivé</option>
                        </select>
                    </div>

                    <div>
                        <button type="button" id="filter-reset-btn" class="btn btn-outline-secondary">
                            <i class="ti ti-refresh me-1" aria-hidden="true"></i>
                            Réinitialiser
                        </button>
                    </div>
                </div>
            </div>
        </div>

        {{-- Tableau des comptes --}}
        <div class="card">
            <div class="table-responsive">
                <table class="table card-table table-vcenter text-nowrap">
                    <thead>
                        <tr>
                            <th>Nom</th>
                            <th>E-mail</th>
                            <th>Rôle</th>
                            <th>Secteur</th>
                            <th>Statut</th>
                            <th>Dernière connexion</th>
                            <th class="text-end">Actions</th>
                        </tr>
                    </thead>
                    <tbody id="users-body">
                        {{-- Squelette de chargement initial --}}
                        <tr>
                            <td colspan="7" class="table-state-cell">
                                <div class="skeleton-loading mx-auto" style="height: 18px; width: 60%;"></div>
                            </td>
                        </tr>
                        <tr>
                            <td colspan="7" class="table-state-cell">
                                <div class="skeleton-loading mx-auto" style="height: 18px; width: 80%;"></div>
                            </td>
                        </tr>
                        <tr>
                            <td colspan="7" class="table-state-cell">
                                <div class="skeleton-loading mx-auto" style="height: 18px; width: 70%;"></div>
                            </td>
                        </tr>
                    </tbody>
                </table>
            </div>
            <div class="card-footer">
                <div id="users-pagination"></div>
            </div>
        </div>
    </div>

    {{-- Modale de création / modification d'un compte --}}
    <div class="modal fade" id="user-form-modal" tabindex="-1" aria-hidden="true">
        <div class="modal-dialog modal-dialog-centered">
            <div class="modal-content">
                <form id="user-form" novalidate>
                    <div class="modal-header">
                        <h5 class="modal-title" id="user-form-title">Nouveau compte</h5>
                        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Fermer"></button>
                    </div>
                    <div class="modal-body">
                        {{-- Identifiant en cours de modification (vide en création) --}}
                        <input type="hidden" id="user-form-id" value="">

                        {{-- Nom --}}
                        <div class="mb-3" id="field-name">
                            <label class="form-label" for="user-name">Nom <span class="text-danger">*</span></label>
                            <input type="text" class="form-control" id="user-name" name="name" maxlength="255" required>
                            <div class="invalid-feedback" data-error-for="name"></div>
                        </div>

                        {{-- E-mail (création uniquement : non modifiable ensuite par l'API) --}}
                        <div class="mb-3" id="field-email">
                            <label class="form-label" for="user-email">E-mail <span class="text-danger">*</span></label>
                            <input type="email" class="form-control" id="user-email" name="email" maxlength="255" required>
                            <div class="invalid-feedback" data-error-for="email"></div>
                        </div>

                        {{-- Téléphone (facultatif) --}}
                        <div class="mb-3">
                            <label class="form-label" for="user-phone">Téléphone</label>
                            <input type="text" class="form-control" id="user-phone" name="phone" maxlength="30">
                            <div class="invalid-feedback" data-error-for="phone"></div>
                        </div>

                        @if($isSuperAdmin)
                            {{-- Rôle (création uniquement : non modifiable ensuite par l'API) --}}
                            <div class="mb-3" id="field-role">
                                <label class="form-label" for="user-role">Rôle <span class="text-danger">*</span></label>
                                <select class="form-select" id="user-role" name="role">
                                    <option value="collector">Éboueur</option>
                                    <option value="sector_admin">Admin de secteur</option>
                                </select>
                                <div class="invalid-feedback" data-error-for="role"></div>
                            </div>

                            {{-- Secteur (obligatoire pour admin de secteur et éboueur) --}}
                            <div class="mb-3" id="field-sector">
                                <label class="form-label" for="user-sector">Secteur <span class="text-danger">*</span></label>
                                <select class="form-select" id="user-sector" name="sector_id">
                                    <option value="">Choisir un secteur</option>
                                </select>
                                <div class="invalid-feedback" data-error-for="sector_id"></div>
                            </div>
                        @else
                            {{-- Admin de secteur : l'API force le rôle éboueur et son propre secteur --}}
                            <div class="alert alert-info mb-0">
                                Le compte sera créé comme éboueur de votre secteur
                                <strong>{{ auth()->user()->sector?->name ?? '—' }}</strong>.
                            </div>
                        @endif
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Annuler</button>
                        <button type="submit" class="btn btn-primary" id="user-form-submit">Enregistrer</button>
                    </div>
                </form>
            </div>
        </div>
    </div>

    {{-- Modale du mot de passe provisoire : affiché une seule fois, jamais conservé --}}
    <div class="modal fade" id="password-modal" tabindex="-1" aria-hidden="true">
        <div class="modal-dialog modal-dialog-centered">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title">Mot de passe provisoire</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Fermer"></button>
                </div>
                <div class="modal-body">
                    <p class="text-muted" id="password-modal-target"></p>
                    <div class="temp-password-box">
                        <span class="temp-password-value" id="temp-password"></span>
                        <button type="button" class="btn btn-primary btn-sm" id="copy-password-btn">
                            <i class="ti ti-copy me-1" aria-hidden="true"></i>
                            Copier
                        </button>
                    </div>
                    <div class="alert alert-warning mt-3 mb-0">
                        <i class="ti ti-alert-triangle me-1" aria-hidden="true"></i>
                        Il ne sera plus affiché. Transmettez-le maintenant à l'utilisateur.
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-primary" data-bs-dismiss="modal">J'ai noté le mot de passe</button>
                </div>
            </div>
        </div>
    </div>

    {{-- Script spécifique de la page (réutilise public/js/api.js) --}}
    <script src="{{ asset('js/pages/users.js') }}"></script>
@endsection
