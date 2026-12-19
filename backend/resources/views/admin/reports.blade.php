@extends('layouts.admin')

@section('title', 'Signalements')

@section('content')
@php
    // Le rôle sert uniquement à afficher le filtre « secteur » : le cloisonnement
    // réel est fait par l'API (un sector_admin ne voit que son secteur).
    $roleSlug = auth()->user()->role?->name;
    $isSuperAdmin = $roleSlug === 'super_admin';
@endphp

    <div id="reports-page" data-role="{{ $roleSlug }}">

        <section class="mt-panel">
            {{-- En-tête : titre et total renvoyé par l'API --}}
            <div class="mt-panel-head">
                <h2 class="mt-panel-title">Signalements</h2>
                <span class="mt-hint" id="reports-total" aria-live="polite"></span>
            </div>

            {{-- Filtres : uniquement ceux exposés par GET /api/admin/reports --}}
            <form class="mt-toolbar" id="reports-filters">
                <label class="mt-field">
                    <span class="mt-field-label">Statut</span>
                    <select data-filter="status">
                        <option value="">Tous les statuts</option>
                        <option value="pending">En attente</option>
                        <option value="collected">Ramassé</option>
                        <option value="cancelled">Annulé</option>
                    </select>
                </label>

                @if($isSuperAdmin)
                    <label class="mt-field">
                        <span class="mt-field-label">Secteur</span>
                        {{-- Options chargées depuis GET /api/admin/sectors --}}
                        <select data-filter="sector_id" id="reports-sector">
                            <option value="">Tous les secteurs</option>
                        </select>
                    </label>
                @endif

                <label class="mt-field">
                    <span class="mt-field-label">Du</span>
                    <input type="date" data-filter="from">
                </label>

                <label class="mt-field">
                    <span class="mt-field-label">Au</span>
                    <input type="date" data-filter="to">
                </label>

                <div class="mt-toolbar-actions">
                    <button type="submit" class="mt-btn is-primary">Filtrer</button>
                    <button type="button" class="mt-btn" data-table-reset>Réinitialiser</button>
                </div>
            </form>

            <div class="mt-panel-body is-flush">
                {{-- État vide --}}
                <div id="reports-empty" class="mt-empty d-none">
                    <p class="mb-2">Aucun signalement ne correspond à ces filtres.</p>
                    <button type="button" class="mt-btn" data-table-reset>Réinitialiser les filtres</button>
                </div>

                {{-- État d'erreur --}}
                <div id="reports-error" class="mt-alert d-none m-3" role="alert">
                    <i class="ti ti-alert-triangle" aria-hidden="true"></i>
                    <span>Impossible de charger les signalements.</span>
                    <button type="button" class="mt-btn is-small ms-auto" data-table-retry>Réessayer</button>
                </div>

                <div class="mt-table-wrap">
                    <table class="mt-table">
                        <thead>
                            <tr>
                                <th>Ménage</th>
                                <th>Secteur</th>
                                <th>Date</th>
                                <th>Statut</th>
                                <th>Éboueur</th>
                                <th class="text-end">Détail</th>
                            </tr>
                        </thead>
                        <tbody id="reports-body">
                            {{-- Squelette de chargement remplacé par les lignes réelles --}}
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

                {{-- Conteneur de pagination rempli par renderPagination() --}}
                <div class="mt-pagination" id="reports-pagination"></div>
            </div>
        </section>
    </div>

    {{-- Script de la page --}}
    <script src="{{ asset('js/pages/reports.js') }}"></script>
@endsection
