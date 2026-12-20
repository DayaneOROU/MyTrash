{{--
    Layout des pages hors panneau (connexion) — version MyTrash du layout « guest » de Breeze.

    Remplace l'ancien layout Tailwind/Vite : plus aucun @vite, plus aucune dépendance à
    public/build. Le thème public/css/mytrash.css apporte les polices versionnées
    (Fraunces + Inter, servies depuis public/vendor/fonts/) et les variables de couleur.

    Le composant App\View\Components\GuestLayout rend toujours « layouts.guest » :
    c'est ce fichier qui fournit le rendu, sans toucher à app/.
--}}
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">

    {{-- Titre fourni via <x-guest-layout title="…"> (chaîne brute, échappée une seule fois) --}}
    <title>{{ $attributes['title'] ?? 'MyTrash' }}</title>

    {{-- Favicon : même logo que le panneau --}}
    <link rel="icon" type="image/png" href="{{ asset('images/logo.png') }}">

    {{-- Polices locales : préchargement des deux fichiers latins les plus utilisés --}}
    <link rel="preload" href="{{ asset('vendor/fonts/inter-var-latin.woff2') }}" as="font" type="font/woff2" crossorigin>
    <link rel="preload" href="{{ asset('vendor/fonts/fraunces-var-latin.woff2') }}" as="font" type="font/woff2" crossorigin>

    {{-- Thème MyTrash (variables, polices, composants) et icônes Tabler --}}
    <link rel="stylesheet" href="{{ asset('vendor/tabler/css/tabler-icons.css') }}">
    <link rel="stylesheet" href="{{ asset('css/mytrash.css') }}">
</head>
<body class="mt-auth-body">
    {{ $slot }}
</body>
</html>
