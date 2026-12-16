<?php

namespace Database\Seeders;

use App\Enums\Role as RoleEnum;
use App\Models\Role;
use Illuminate\Database\Seeder;

class RoleSeeder extends Seeder
{
    public function run(): void
    {
        $roles = [
            RoleEnum::SuperAdmin->value => 'Super administrateur',
            RoleEnum::SectorAdmin->value => 'Administrateur de secteur',
            RoleEnum::Collector->value => 'Éboueur',
            RoleEnum::Household->value => 'Ménage',
        ];

        foreach ($roles as $name => $label) {
            Role::updateOrCreate(['name' => $name], ['label' => $label]);
        }
    }
}
