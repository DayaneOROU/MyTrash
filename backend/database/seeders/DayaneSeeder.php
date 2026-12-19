<?php

namespace Database\Seeders;

use App\Models\Role;                       // Modèle de la table roles
use App\Models\User;                       // Modèle de la table users
use Illuminate\Database\Seeder;            // Classe de base d'un seeder
use Illuminate\Support\Facades\Schema;     // Pour tester l'existence des colonnes

class DayaneSeeder extends Seeder
{
    public function run(): void
    {
        // Sécurité : ce compte au mot de passe trivial ne doit jamais exister en production
        if (app()->environment('production')) {
            $this->command->warn('DayaneSeeder ignoré en production.');
            return; // On sort sans rien créer
        }

        // Récupère le rôle par son nom (jamais par un id en dur) ; échoue clairement s'il manque
        $role = Role::where('name', 'super_admin')->firstOrFail();

        // Valeurs candidates : seules celles dont la colonne existe seront gardées
        $candidates = [
            'name'                 => 'OROU SIME Dayane',  // Nom affiché
            'password'             => 'password',          // Haché plus bas
            'role_id'              => $role->id,           // Clé étrangère vers roles
            'sector_id'            => null,                // Le super_admin n'a pas de secteur
            'is_active'            => true,                // Compte actif
            'must_change_password' => false,               // Évite la redirection vers /profile
            'email_verified_at'    => now(),               // Email considéré comme vérifié
        ];

        // Ne garde que les colonnes réellement présentes dans la table users
        $attributes = array_filter(
            $candidates,
            fn ($value, $column) => Schema::hasColumn('users', $column),
            ARRAY_FILTER_USE_BOTH
        );

        // Hachage manuel du mot de passe SEULEMENT si le modèle n'a pas le cast 'hashed'
        // (sinon il serait haché deux fois et la connexion échouerait)
        if (isset($attributes['password'])
            && ! (new User)->hasCast('password', ['hashed'])) {
            $attributes['password'] = bcrypt($attributes['password']);
        }

        // Idempotent : crée le compte, ou le met à jour s'il existe déjà (pas de doublon)
        User::updateOrCreate(
            ['email' => 'dayaneorou123@gmail.com'], // Clé de recherche
            $attributes                             // Valeurs à écrire
        );

        $this->command->info('Compte super_admin dayaneorou123@gmail.com prêt.');
    }
}