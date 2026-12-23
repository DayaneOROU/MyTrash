# MyTrash

Application de gestion de collecte des poubelles pleines — entre les ménages qui signalent et les éboueurs qui collectent.

Un projet de cours réalisé en 4 à 5 jours par une équipe de 5.

## Architecture

- **Backend** : Laravel 13 (API REST + Sanctum), MySQL 8.4, panneau d'administration web (Blade + Breeze + Tabler).
- **Mobile** : Flutter (Android/iOS), cartes OpenStreetMap, notifications push.

## Prérequis

- PHP 8.x
- Composer
- MySQL 8.4
- Flutter SDK
- Android SDK (pour l'émulateur ou le développement mobile)

## Installation backend

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
# Configurer la base de données dans .env
php artisan migrate --seed
php artisan serve
```

Le serveur API est accessible sur `http://127.0.0.1:8000` (ou `http://10.0.2.2:8000` depuis l'émulateur Android).

## Installation mobile

```bash
cd mobile
flutter pub get
flutter run
```

## Structure du dépôt

```text
├── backend/          # API Laravel + panneau admin web
│   ├── app/          # Contrôleurs, modèles, middlewares
│   ├── database/     # Migrations et seeders
│   ├── docs/         # Documentation de l'API (backend/docs/API.md)
│   ├── routes/       # routes/api.php
│   └── ...
├── mobile/           # Application Flutter
│   ├── lib/          # Source Dart (models, features, services)
│   ├── assets/       # Images et ressources
│   └── ...
├── docs/             # Livrable (docs/LIVRABLE.md)
└── README.md
```

## Documentation

- **[Livrable complet](docs/LIVRABLE.md)** — contexte, rôles, fonctionnement de l'API.
- **[Documentation de l'API](backend/docs/API.md)** — contrat d'API détaillé (endpoints, modèles, erreurs).
