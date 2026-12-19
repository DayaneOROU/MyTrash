<?php

namespace Database\Seeders;

use App\Enums\Role as RoleEnum;
use App\Models\Role;
use App\Models\User;
use Illuminate\Database\Seeder;
use RuntimeException;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call(RoleSeeder::class);

        $superAdminEmail = env('SUPER_ADMIN_EMAIL');
        $superAdminPassword = env('SUPER_ADMIN_PASSWORD');

        if (blank($superAdminEmail) || blank($superAdminPassword)) {
            $missing = array_keys(array_filter([
                'SUPER_ADMIN_EMAIL' => blank($superAdminEmail),
                'SUPER_ADMIN_PASSWORD' => blank($superAdminPassword),
            ]));

            throw new RuntimeException(
                'Variables manquantes dans .env : '.implode(', ', $missing)
                .'. Renseignez-les avant de lancer le seeder.'
            );
        }

        // Administrateur principal : compte réel, jamais écrasé par les données de démo
        User::updateOrCreate(
            ['email' => $superAdminEmail],
            [
                'name' => 'Super Admin',
                'password' => $superAdminPassword,
                'role_id' => $this->roleId(RoleEnum::SuperAdmin),
                'sector_id' => null,
            ]
        );

        // Compte de développement personnel (ignoré en production)
        $this->call(DayaneSeeder::class);

        // Données de démonstration : secteurs de Cotonou, comptes, signalements,
        // demandes de secteur et journal d'audit (hors production uniquement).
        $this->call(DemoDataSeeder::class);
    }

    private function roleId(RoleEnum $role): int
    {
        $id = Role::where('name', $role->value)->value('id');

        if ($id === null) {
            throw new RuntimeException("Rôle introuvable en base : {$role->value}");
        }

        return $id;
    }
}
