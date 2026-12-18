@extends('layouts.admin')

@section('title', $title)

@section('content')
@php
    // Rôle de l'utilisateur connecté, fourni par le serveur (session authentifiée),
    // sur le même modèle que la page « Comptes / Éboueurs ». Le JS s'en sert pour
    // n'afficher le sélecteur de secteur qu'au super_admin ; les droits réels
    // restent contrôlés par l'API.
    $roleSlug = auth()->user()->role?->name;
    $isSuperAdmin = $roleSlug === 'super_admin';
@endphp

    {{-- Feuille de style Leaflet 1.9.4, versionnée dans public/vendor/leaflet/ --}}
    <link rel="stylesheet" href="{{ asset('vendor/leaflet/leaflet.css') }}">

    {{-- Conteneur racine : le JS lit le rôle dans l'attribut data-role --}}
    <div id="map-page" data-role="{{ $roleSlug }}">
        <div class="card">
            <div class="card-header flex-wrap gap-2">
                <h3 class="card-title">Carte des ménages</h3>
                <div class="card-actions flex-wrap gap-2">
                    {{-- Sélecteur de secteur : super_admin uniquement (l'API borne le sector_admin à son secteur) --}}
                    @if($isSuperAdmin)
                        <div class="d-flex align-items-center gap-2">
                            <label class="form-label mb-0" for="map-sector-select">Secteur</label>
                            <select id="map-sector-select" class="form-select" style="min-width: 210px;" aria-label="Filtrer par secteur">
                                <option value="">Tous les secteurs</option>
                            </select>
                        </div>
                    @endif

                    {{-- Bouton Actualiser : seul déclencheur d'un rechargement (aucun polling) --}}
                    <button type="button" id="map-refresh-btn" class="btn btn-primary">
                        <i class="ti ti-refresh me-1" aria-hidden="true"></i>
                        <span id="map-refresh-label">Actualiser</span>
                    </button>
                </div>
            </div>

            <div class="card-body">
                {{-- Zone de message : chargement, vide, erreur (remplie par textContent dans le JS) --}}
                <div id="map-status" class="alert d-none mb-3" role="status" aria-live="polite"></div>

                {{-- Conteneur de la carte Leaflet --}}
                <div id="admin-map" class="admin-map" aria-label="Carte des ménages géolocalisés"></div>
            </div>

            <div class="card-footer d-flex flex-wrap align-items-center justify-content-between gap-2">
                {{-- Légende : le vert signifie « aucun signalement en attente », pas « ramassé » --}}
                <div class="map-legend">
                    <span class="map-legend-item">
                        <span class="map-legend-dot is-red" aria-hidden="true"></span>
                        Signalement en attente
                    </span>
                    <span class="map-legend-item">
                        <span class="map-legend-dot is-green" aria-hidden="true"></span>
                        Aucun signalement en attente
                    </span>
                </div>
                {{-- Compteur des ménages affichés sur la carte --}}
                <div id="map-count" class="text-muted small">0 ménage affiché</div>
            </div>
        </div>
    </div>

    {{-- Bibliothèque Leaflet puis script de la page (réutilise public/js/api.js chargé par le layout) --}}
    <script src="{{ asset('vendor/leaflet/leaflet.js') }}"></script>
    <script src="{{ asset('js/admin-map.js') }}"></script>
@endsection
