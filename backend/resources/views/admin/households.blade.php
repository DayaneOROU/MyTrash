@extends('layouts.admin')

@section('title', 'Ménages')

@section('content')
@php
    // Le rôle conditionne les actions affichées : l'API autorise le super_admin
    // à modifier/désactiver n'importe quel compte, un sector_admin seulement les
    // éboueurs de son secteur (donc aucune action sur cette page pour lui).
    $roleSlug = auth()->user()->role?->name;
    $isSuperAdmin = $roleSlug === 'super_admin';
@endphp

    <div id="households-page" data-role="{{ $roleSlug }}">

        <section class="mt-panel">
            <div class="mt-panel-head">
                <h2 class="mt-panel-title">Ménages</h2>
                <span class="mt-hint" id="households-total" aria-live="polite"></span>
            </div>

            {{-- Filtres exposés par GET /api/admin/households : search, sector_id --}}
            <form class="mt-toolbar" id="households-filters">
                <label class="mt-field" style="min-width: 240px;">
                    <span class="mt-field-label">Recherche</span>
                    <input type="search" data-filter="search" placeholder="Nom, e-mail ou téléphone" maxlength="100">
                </label>

                @if($isSuperAdmin)
                    <label class="mt-field">
                        <span class="mt-field-label">Secteur</span>
                        <select data-filter="sector_id" id="households-sector">
                            <option value="">Tous les secteurs</option>
                        </select>
                    </label>
                @endif

                <div class="mt-toolbar-actions">
                    <button type="submit" class="mt-btn is-primary">Filtrer</button>
                    <button type="button" class="mt-btn" data-table-reset>Réinitialiser</button>
                </div>
            </form>

            <div class="mt-panel-body is-flush">
                <div id="households-empty" class="mt-empty d-none">
                    <p class="mb-2">Aucun ménage ne correspond à ces filtres.</p>
                    <button type="button" class="mt-btn" data-table-reset>Réinitialiser les filtres</button>
                </div>

                <div id="households-error" class="mt-alert d-none m-3" role="alert">
                    <i class="ti ti-alert-triangle" aria-hidden="true"></i>
                    <span>Impossible de charger les ménages.</span>
                    <button type="button" class="mt-btn is-small ms-auto" data-table-retry>Réessayer</button>
                </div>

                <div class="mt-table-wrap">
                    <table class="mt-table">
                        <thead>
                            <tr>
                                <th>Ménage</th>
                                <th>Téléphone</th>
                                <th>Adresse</th>
                                <th>Secteur</th>
                                <th>Statut</th>
                                <th class="text-end">Actions</th>
                            </tr>
                        </thead>
                        <tbody id="households-body">
                            @for($i = 0; $i < 6; $i++)
                                <tr class="mt-skeleton-row">
                                    <td colspan="6">
                                        <span class="skeleton-loading" style="display:block;height:16px;width:100%;"></span>
                                    </td>
                                </tr>
                            @endfor
                        </tbody>
                    </table>
                </div>

                <div class="mt-pagination" id="households-pagination"></div>
            </div>
        </section>
    </div>

    <script src="{{ asset('js/pages/households.js') }}"></script>
@endsection
