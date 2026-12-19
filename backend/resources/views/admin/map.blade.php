@extends('layouts.admin')

@section('title', 'Carte')

{{-- Classe de page : neutralise les marges du contenu pour une carte plein cadre --}}
@section('body-class', 'mt-page-map')

@section('content')
@php
    // Rôle et secteur fournis par le serveur (session). Le sélecteur de secteur
    // n'est affiché qu'au super_admin ; les droits réels restent contrôlés par l'API.
    $roleSlug = auth()->user()->role?->name;
    $isSuperAdmin = $roleSlug === 'super_admin';
    $sectorName = auth()->user()->sector?->name;
@endphp

    {{-- Feuille de style Leaflet 1.9.4, versionnée dans public/vendor/leaflet/ --}}
    <link rel="stylesheet" href="{{ asset('vendor/leaflet/leaflet.css') }}">

    {{-- Conteneur racine : le JS lit le rôle dans data-role --}}
    <div id="map-page" class="mt-map-page" data-role="{{ $roleSlug }}">

        {{-- La carte remplit toute la zone de contenu --}}
        <div id="admin-map" class="mt-map-canvas" aria-label="Carte des ménages géolocalisés"></div>

        {{-- Commandes flottantes, en haut à gauche : secteur + actualiser --}}
        <div class="mt-map-controls mt-map-controls-top" id="map-top-controls">
            @if($isSuperAdmin)
                <label class="mt-map-field" for="map-sector-select">
                    <span class="mt-field-label">Secteur</span>
                    <select id="map-sector-select" aria-label="Filtrer par secteur">
                        <option value="">Tous les secteurs</option>
                    </select>
                </label>
            @else
                {{-- sector_admin : l'API ne renvoie déjà que son secteur, aucun sélecteur --}}
                <div class="mt-map-field">
                    <span class="mt-field-label">Secteur</span>
                    <span class="mt-map-sector-name">{{ $sectorName ?? 'Aucun secteur' }}</span>
                </div>
            @endif

            <button type="button" id="map-refresh-btn" class="mt-btn is-primary">
                <i class="ti ti-refresh" aria-hidden="true"></i>
                <span id="map-refresh-label">Actualiser</span>
            </button>
        </div>

        {{-- Légende et compteur, en bas à gauche --}}
        <div class="mt-map-controls mt-map-controls-bottom" id="map-legend">
            <span class="map-legend-item">
                <span class="map-legend-dot is-red" aria-hidden="true"></span>
                Signalement en attente
            </span>
            <span class="map-legend-item">
                <span class="map-legend-dot is-green" aria-hidden="true"></span>
                Aucun signalement en attente
            </span>
            {{-- Mention affichée uniquement en mode « points » (sous le seuil de zoom) --}}
            <span class="mt-map-zoom-hint d-none" id="map-zoom-hint">Zoomez pour voir les pins</span>
            <span class="mt-map-count" id="map-count">0 ménage affiché</span>
        </div>

        {{-- Indicateur de chargement discret (au-dessus de la carte) --}}
        <div id="map-status" class="mt-map-status d-none" role="status" aria-live="polite"></div>

        {{-- Erreur avec bouton « Réessayer » --}}
        <div id="map-error" class="mt-map-error d-none" role="alert">
            <i class="ti ti-alert-triangle" aria-hidden="true"></i>
            <span>Impossible de charger la carte.</span>
            <button type="button" class="mt-btn is-small is-primary" id="map-retry">Réessayer</button>
        </div>
    </div>

    {{-- Leaflet, puis le module de carte partagé, puis le script de la page --}}
    <script src="{{ asset('vendor/leaflet/leaflet.js') }}"></script>
    <script src="{{ asset('js/mt-map.js') }}"></script>
    <script src="{{ asset('js/admin-map.js') }}"></script>
@endsection
