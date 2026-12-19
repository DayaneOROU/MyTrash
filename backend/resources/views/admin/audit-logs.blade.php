@extends('layouts.admin')

@section('title', 'Journal d\'audit')

@section('content')
    <div id="audit-page">

        <section class="mt-panel">
            <div class="mt-panel-head">
                <h2 class="mt-panel-title">Journal d'audit</h2>
                <span class="mt-hint" id="audit-total" aria-live="polite"></span>
            </div>

            {{-- Filtres exposés par GET /api/admin/audit-logs : action, user_id, from, to --}}
            <form class="mt-toolbar" id="audit-filters">
                <label class="mt-field" style="min-width: 220px;">
                    <span class="mt-field-label">Action</span>
                    <input type="text" data-filter="action" placeholder="ex. report.collected" maxlength="60" list="audit-events">
                </label>

                {{-- Liste d'aide des événements réellement produits par l'application --}}
                <datalist id="audit-events">
                    <option value="report.created"></option>
                    <option value="report.collected"></option>
                    <option value="report.cancelled"></option>
                    <option value="household.location.updated"></option>
                    <option value="sector_change_request.created"></option>
                    <option value="sector_change_request.approved"></option>
                    <option value="sector_change_request.rejected"></option>
                    <option value="user.created"></option>
                    <option value="user.updated"></option>
                    <option value="user.activated"></option>
                    <option value="user.deactivated"></option>
                    <option value="user.deleted"></option>
                    <option value="user.password.reset"></option>
                    <option value="sector.created"></option>
                    <option value="sector.updated"></option>
                    <option value="sector.deleted"></option>
                    <option value="auth.login"></option>
                    <option value="auth.password.changed"></option>
                    <option value="auth.web.logout"></option>
                </datalist>

                {{-- Filtre utilisateur : renseigné en cliquant sur un acteur du tableau --}}
                <input type="hidden" data-filter="user_id" id="audit-user-filter">

                <div class="mt-field d-none" id="audit-user-chip">
                    <span class="mt-field-label">Auteur</span>
                    <span class="mt-btn is-small" id="audit-user-label" aria-live="polite"></span>
                </div>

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
                <div id="audit-empty" class="mt-empty d-none">
                    <p class="mb-2">Aucune entrée ne correspond à ces filtres.</p>
                    <button type="button" class="mt-btn" data-table-reset>Réinitialiser les filtres</button>
                </div>

                <div id="audit-error" class="mt-alert d-none m-3" role="alert">
                    <i class="ti ti-alert-triangle" aria-hidden="true"></i>
                    <span>Impossible de charger le journal d'audit.</span>
                    <button type="button" class="mt-btn is-small ms-auto" data-table-retry>Réessayer</button>
                </div>

                <div class="mt-table-wrap">
                    <table class="mt-table">
                        <thead>
                            <tr>
                                <th>Date</th>
                                <th>Utilisateur</th>
                                <th>Action</th>
                                <th>Cible</th>
                                <th>IP</th>
                                <th class="text-end">Détail</th>
                            </tr>
                        </thead>
                        <tbody id="audit-body">
                            @for($i = 0; $i < 8; $i++)
                                <tr class="mt-skeleton-row">
                                    <td colspan="6">
                                        <span class="skeleton-loading" style="display:block;height:16px;width:100%;"></span>
                                    </td>
                                </tr>
                            @endfor
                        </tbody>
                    </table>
                </div>

                <div class="mt-pagination" id="audit-pagination"></div>
            </div>
        </section>
    </div>

    <script src="{{ asset('js/pages/audit-logs.js') }}"></script>
@endsection
