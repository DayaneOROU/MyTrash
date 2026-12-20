@php($user = auth()->user())

{{--
    Formulaire de changement de mot de passe (route PUT /password, contrôleur inchangé).
    Les règles de complexité affichées sont celles de ChangePasswordRequest :
    minimum 8 caractères, au moins une lettre et un chiffre, différent de l'actuel.
--}}

<form method="POST" action="{{ route('password.update') }}" class="mt-profile-form">
    @csrf
    @method('put')

    <div class="mt-profile-field">
        <x-input-label for="current_password" value="Mot de passe actuel" />
        <x-text-input id="current_password" name="current_password" type="password"
                      autocomplete="current-password" required />
        <x-input-error :messages="$errors->get('current_password')" />
    </div>

    <div class="mt-profile-field">
        <x-input-label for="password" value="Nouveau mot de passe" />
        <x-text-input id="password" name="password" type="password"
                      autocomplete="new-password" required />
        @error('password')
            <x-input-error :messages="$errors->get('password')" />
        @enderror
        <p class="mt-hint mb-0">
            Minimum 8 caractères, avec au moins une lettre et un chiffre, différent du mot de passe actuel.
        </p>
    </div>

    <div class="mt-profile-field">
        <x-input-label for="password_confirmation" value="Confirmer le nouveau mot de passe" />
        <x-text-input id="password_confirmation" name="password_confirmation" type="password"
                      autocomplete="new-password" required />
        <x-input-error :messages="$errors->get('password_confirmation')" />
    </div>

    <div class="mt-profile-actions">
        <button type="submit" class="mt-btn-submit">Enregistrer</button>
        <span class="mt-hint">
            Mot de passe du compte {{ $user->email }}.
        </span>
    </div>
</form>
