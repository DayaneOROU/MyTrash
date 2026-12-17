<x-app-layout>
    <x-slot name="header">
        <h2 class="font-semibold text-xl text-gray-800 leading-tight">
            Mon profil
        </h2>
    </x-slot>

    <div class="py-12">
        <div class="max-w-7xl mx-auto sm:px-6 lg:px-8 space-y-6">
            <x-auth-session-status class="mb-0" :status="session('status')" />

            @if (request('status') === 'password_change_required')
                <div class="p-4 bg-yellow-50 border border-yellow-200 text-yellow-800 rounded-lg text-sm">
                    Vous devez changer votre mot de passe avant d'accéder au reste du panneau.
                </div>
            @endif

            @if ($user->must_change_password)
                <div class="p-4 bg-yellow-50 border border-yellow-200 text-yellow-800 rounded-lg text-sm">
                    Vous devez changer votre mot de passe avant d'accéder au reste du panneau.
                </div>
            @endif

            <div class="p-4 sm:p-8 bg-white shadow sm:rounded-lg">
                <div class="max-w-xl">
                    @include('profile.partials.update-password-form')
                </div>
            </div>
        </div>
    </div>
</x-app-layout>
