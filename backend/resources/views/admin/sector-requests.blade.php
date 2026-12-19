@extends('layouts.admin')

@section('title', 'Demandes de secteur')

@section('content')
    <div id="requests-page">

        <section class="mt-panel">
            <div class="mt-panel-head">
                <h2 class="mt-panel-title">Demandes de changement de secteur</h2>
                <span class="mt-hint" id="requests-total" aria-live="polite"></span>
            </div>

            {{-- Filtre exposé par GET /api/admin/sector-change-requests : status --}}
            <form class="mt-toolbar" id="requests-filters">
                <label class="mt-field">
                    <span class="mt-field-label">Statut</span>
                    <select data-filter="status">
                        <option value="">Tous les statuts</option>
                        <option value="pending">En attente</option>
                        <option value="approved">Approuvée</option>
                        <option value="rejected">Refusée</option>
                    </select>
                </label>

                <div class="mt-toolbar-actions">
                    <button type="submit" class="mt-btn is-primary">Filtrer</button>
                    <button type="button" class="mt-btn" data-table-reset>Réinitialiser</button>
                </div>
            </form>

            <div class="mt-panel-body is-flush">
                <div id="requests-empty" class="mt-empty d-none">
                    <p class="mb-2">Aucune demande ne correspond à ces filtres.</p>
                    <button type="button" class="mt-btn" data-table-reset>Réinitialiser les filtres</button>
                </div>

                <div id="requests-error" class="mt-alert d-none m-3" role="alert">
                    <i class="ti ti-alert-triangle" aria-hidden="true"></i>
                    <span>Impossible de charger les demandes.</span>
                    <button type="button" class="mt-btn is-small ms-auto" data-table-retry>Réessayer</button>
                </div>

                <div class="mt-table-wrap">
                    <table class="mt-table">
                        <thead>
                            <tr>
                                <th>Demandeur</th>
                                <th>Secteur actuel</th>
                                <th>Secteur demandé</th>
                                <th>Date</th>
                                <th>Statut</th>
                                <th>Motif</th>
                                <th class="text-end">Actions</th>
                            </tr>
                        </thead>
                        <tbody id="requests-body">
                            @for($i = 0; $i < 4; $i++)
                                <tr class="mt-skeleton-row">
                                    <td colspan="7">
                                        <span class="skeleton-loading" style="display:block;height:16px;width:100%;"></span>
                                    </td>
                                </tr>
                            @endfor
                        </tbody>
                    </table>
                </div>

                <div class="mt-pagination" id="requests-pagination"></div>
            </div>
        </section>
    </div>

    <script src="{{ asset('js/pages/sector-requests.js') }}"></script>
@endsection
