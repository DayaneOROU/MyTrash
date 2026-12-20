{{-- Page de connexion du panneau MyTrash (super_admin et sector_admin uniquement). --}}
<x-guest-layout title="Connexion — MyTrash">
    <div class="mt-auth">

        {{-- Colonne de gauche : aplat vert profond, logo, accroche et motif décoratif --}}
        <section class="mt-auth-brand" aria-label="MyTrash">
            <div>
                <div class="mt-auth-brand-head">
                    <img class="mt-auth-brand-logo" src="{{ asset('images/logo_white.png') }}" alt="" width="52">
                    <p class="mt-auth-brand-name">MyTrash</p>
                </div>

                <h1 class="mt-auth-brand-title">Gérez les collectes de votre secteur.</h1>
                <p class="mt-auth-brand-text">
                    Signalements, tournées, secteurs : tout votre quartier propre, en un coup d'œil.
                </p>
            </div>

            {{-- Motif décoratif : contour de secteur irrégulier + points de collecte --}}
            <svg class="mt-auth-motif" viewBox="0 0 420 250" role="img"
                 aria-label="Schéma d'un secteur de collecte et de ses points de signalement">
                {{-- Contour de secteur : angles irréguliers, trait blanc plein --}}
                <polygon points="26,196 10,96 92,30 214,14 332,46 408,120 394,206 268,244 126,236"
                         fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linejoin="round" />
                {{-- Signalements en attente (rouge) et ménages sans signalement (vert) --}}
                <circle cx="96" cy="122" r="7" fill="#DC2626" stroke="#FFFFFF" stroke-width="2" />
                <circle cx="262" cy="84" r="7" fill="#DC2626" stroke="#FFFFFF" stroke-width="2" />
                <circle cx="176" cy="196" r="7" fill="#DC2626" stroke="#FFFFFF" stroke-width="2" />
                <circle cx="204" cy="128" r="7" fill="#16A34A" stroke="#FFFFFF" stroke-width="2" />
                <circle cx="330" cy="168" r="7" fill="#16A34A" stroke="#FFFFFF" stroke-width="2" />
            </svg>
        </section>

        {{-- Colonne de droite : carte blanche avec le formulaire --}}
        <section class="mt-auth-form-side">
            <div class="mt-auth-card">
                <h2 class="mt-auth-card-title">Connexion</h2>
                <p class="mt-auth-card-sub">
                    Espace réservé aux administrateurs. Les ménages et les éboueurs utilisent
                    l'application mobile.
                </p>

                {{-- Statut de session (ex. mot de passe réinitialisé) : aplat opaque --}}
                <x-auth-session-status :status="session('status')" class="mt-auth-alert is-success" />

                @php
                    // Les messages de limitation et de verrouillage sont mis en avant dans un
                    // bandeau orange ; les autres erreurs d'e-mail restent sous le champ.
                    // Aucune durée n'est inventée : le contrôleur ne fournit que son texte.
                    $lockMessage = null;
                    $emailErrors = [];

                    foreach ($errors->get('email') as $message) {
                        if (str_contains($message, 'Trop de tentatives') || str_contains($message, 'verrouillé')) {
                            $lockMessage = $message;
                        } else {
                            $emailErrors[] = $message;
                        }
                    }
                @endphp

                @if ($lockMessage)
                    <p class="mt-auth-alert" role="alert">
                        <i class="ti ti-alert-triangle" aria-hidden="true"></i>
                        {{ $lockMessage }}
                    </p>
                @endif

                <form method="POST" action="{{ route('login') }}">
                    @csrf

                    <div class="mt-auth-field">
                        <x-input-label for="email" value="Adresse e-mail" class="mt-auth-label" />
                        <x-text-input id="email" name="email" type="email"
                                      class="mt-auth-input"
                                      :value="old('email')"
                                      required autofocus autocomplete="username"
                                      aria-describedby="{{ $errors->has('email') ? 'email-error' : '' }}" />
                        <x-input-error :messages="$emailErrors" />
                    </div>

                    <div class="mt-auth-field">
                        <x-input-label for="password" value="Mot de passe" class="mt-auth-label" />
                        <div class="mt-auth-input-wrap">
                            <x-text-input id="password" name="password" type="password"
                                          class="mt-auth-input"
                                          required autocomplete="current-password" />
                            {{-- Bouton afficher / masquer : type du champ basculé en JS, sans dépendance --}}
                            <button type="button" class="mt-auth-toggle" id="toggle-password"
                                    aria-pressed="false" aria-controls="password"
                                    aria-label="Afficher le mot de passe">Afficher</button>
                        </div>
                        <x-input-error :messages="$errors->get('password')" class="mt-auth-error" />
                    </div>

                    <div class="mt-auth-row">
                        {{-- Le contrôleur Breeze gère « remember » : la case est donc utile --}}
                        <label class="mt-auth-check" for="remember_me">
                            <input type="checkbox" id="remember_me" name="remember">
                            Se souvenir de moi
                        </label>

                        {{-- Lien « mot de passe oublié » : aucune route de réinitialisation n'existe
                             et MAIL_MAILER=log, donc il n'est pas affiché (voir rapport). --}}
                    </div>

                    <button type="submit" class="mt-auth-submit">Se connecter</button>
                </form>

                <p class="mt-auth-foot">© MyTrash — Gestion des collectes urbaines</p>
            </div>
        </section>
    </div>

    <script>
        // Afficher / masquer le mot de passe : bascule le type du champ et l'état ARIA.
        document.addEventListener('DOMContentLoaded', function () {
            var button = document.getElementById('toggle-password');
            var field = document.getElementById('password');
            if (!button || !field) return;

            button.addEventListener('click', function () {
                var revealed = field.type === 'text';
                field.type = revealed ? 'password' : 'text';
                button.textContent = revealed ? 'Afficher' : 'Masquer';
                button.setAttribute('aria-pressed', revealed ? 'false' : 'true');
                button.setAttribute('aria-label', (revealed ? 'Afficher' : 'Masquer') + ' le mot de passe');
                field.focus();
            });
        });
    </script>
</x-guest-layout>
