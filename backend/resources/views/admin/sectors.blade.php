@extends('layouts.admin')

@section('title', 'Secteurs')

@section('content')
@php
    // Page réservée au super_admin (la route l'impose déjà). Les écritures sont
    // contrôlées une seconde fois par l'API (role:super_admin sur POST/PUT/DELETE).
    $roleSlug = auth()->user()->role?->name;
@endphp

    {{-- Leaflet 1.9.4, déjà versionné pour la page Carte (phase D1) : réutilisé
         ici pour la mini-carte du détail d'un secteur. --}}
    <link rel="stylesheet" href="{{ asset('vendor/leaflet/leaflet.css') }}">

    <div id="sectors-page" data-role="{{ $roleSlug }}">

        <section class="mt-panel">
            <div class="mt-panel-head">
                <h2 class="mt-panel-title">Secteurs</h2>
                <div class="d-flex align-items-center gap-2">
                    <span class="mt-hint" id="sectors-total" aria-live="polite"></span>
                    <button type="button" class="mt-btn is-primary" id="sectors-create">
                        <i class="ti ti-plus" aria-hidden="true"></i>
                        Nouveau secteur
                    </button>
                </div>
            </div>

            {{-- Aucun filtre : GET /api/admin/sectors n'expose aucun paramètre de recherche --}}

            <div class="mt-panel-body is-flush">
                <div id="sectors-empty" class="mt-empty d-none">
                    <p class="mb-2">Aucun secteur enregistré.</p>
                    <button type="button" class="mt-btn" data-table-reset>Réactualiser</button>
                </div>

                <div id="sectors-error" class="mt-alert d-none m-3" role="alert">
                    <i class="ti ti-alert-triangle" aria-hidden="true"></i>
                    <span>Impossible de charger les secteurs.</span>
                    <button type="button" class="mt-btn is-small ms-auto" data-table-retry>Réessayer</button>
                </div>

                <div class="mt-table-wrap">
                    <table class="mt-table">
                        <thead>
                            <tr>
                                <th>Secteur</th>
                                <th>Code</th>
                                <th>Description</th>
                                <th class="is-num">Comptes</th>
                                <th class="is-num">Signalements</th>
                                <th class="is-num">Sommets</th>
                                <th class="text-end">Actions</th>
                            </tr>
                        </thead>
                        <tbody id="sectors-body">
                            @for($i = 0; $i < 5; $i++)
                                <tr class="mt-skeleton-row">
                                    <td colspan="7">
                                        <span class="skeleton-loading" style="display:block;height:16px;width:100%;"></span>
                                    </td>
                                </tr>
                            @endfor
                        </tbody>
                    </table>
                </div>

                <div class="mt-pagination" id="sectors-pagination"></div>
            </div>
        </section>
    </div>

    {{-- Leaflet est chargé avant le script de la page --}}
    <script src="{{ asset('vendor/leaflet/leaflet.js') }}"></script>
    <script src="{{ asset('js/pages/sectors.js') }}"></script>
@endsection
