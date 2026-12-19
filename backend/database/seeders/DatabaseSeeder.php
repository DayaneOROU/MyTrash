<?php

namespace Database\Seeders;

use App\Enums\Role as RoleEnum;
use App\Models\Role;
use App\Models\Sector;
use App\Models\User;
use Illuminate\Database\Seeder;
use RuntimeException;

class DatabaseSeeder extends Seeder
{
    private const DEFAULT_PASSWORD = 'ChangeMe-123';

    public function run(): void
    {
        $this->call(RoleSeeder::class);

        $centre = Sector::updateOrCreate(
            ['code' => 'CTR-01'],
            [
                'name' => 'Secteur Centre',
                'boundary' => [
                    'type' => 'Polygon',
                    'coordinates' => [
                        [
                            [2.380, 6.360],
                            [2.400, 6.360],
                            [2.400, 6.380],
                            [2.380, 6.380],
                            [2.380, 6.360],
                        ],
                    ],
                ],
            ]
        );

        $nord = Sector::updateOrCreate(
            ['code' => 'NRD-01'],
            [
                'name' => 'Secteur Nord',
                'boundary' => [
                    'type' => 'Polygon',
                    'coordinates' => [
                        [
                            [2.380, 6.380],
                            [2.400, 6.380],
                            [2.400, 6.400],
                            [2.380, 6.400],
                            [2.380, 6.380],
                        ],
                    ],
                ],
            ]
        );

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

        User::updateOrCreate(
            ['email' => $superAdminEmail],
            [
                'name' => 'Super Admin',
                'password' => $superAdminPassword,
                'role_id' => $this->roleId(RoleEnum::SuperAdmin),
                'sector_id' => null,
            ]
        );

        User::updateOrCreate(
            ['email' => 'admin.centre@example.test'],
            [
                'name' => 'Admin Centre',
                'password' => self::DEFAULT_PASSWORD,
                'role_id' => $this->roleId(RoleEnum::SectorAdmin),
                'sector_id' => $centre->id,
                'must_change_password' => true,
            ]
        );

        User::updateOrCreate(
            ['email' => 'eboueur1@example.test'],
            [
                'name' => 'Éboueur Centre 1',
                'password' => self::DEFAULT_PASSWORD,
                'role_id' => $this->roleId(RoleEnum::Collector),
                'sector_id' => $centre->id,
                'must_change_password' => true,
            ]
        );

        User::updateOrCreate(
            ['email' => 'menage1@example.test'],
            [
                'name' => 'Ménage Test 1',
                'password' => self::DEFAULT_PASSWORD,
                'role_id' => $this->roleId(RoleEnum::Household),
                'sector_id' => $centre->id,
                'latitude' => 6.3703000,
                'longitude' => 2.3912000,
            ]
        );

        $this->call(DayaneSeeder::class);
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
