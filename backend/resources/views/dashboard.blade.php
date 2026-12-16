<x-app-layout>
    <x-slot name="header">
        <h2 class="font-semibold text-xl text-gray-800 leading-tight">
            Tableau de bord
        </h2>
    </x-slot>

    <div class="py-12">
        <div class="max-w-7xl mx-auto sm:px-6 lg:px-8">
            <x-auth-session-status class="mb-4" :status="session('status')" />

            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                <div class="p-6 text-gray-900 space-y-3">
                    <p><span class="font-medium">Nom :</span> {{ $user->name }}</p>
                    <p><span class="font-medium">Rôle :</span> {{ $user->role?->label ?? '—' }}</p>
                    <p><span class="font-medium">Secteur :</span> {{ $user->sector?->name ?? 'Tous les secteurs' }}</p>
                </div>
            </div>
        </div>
    </div>
</x-app-layout>
