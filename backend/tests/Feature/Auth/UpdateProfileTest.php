<?php

namespace Tests\Feature\Auth;

use App\Models\Role;
use App\Models\Sector;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class UpdateProfileTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private Sector $sector;

    private Role $role;

    protected function setUp(): void
    {
        parent::setUp();

        $this->sector = Sector::create(['name' => 'Gbégamey', 'code' => 'GBG-01']);
        $this->role = Role::create(['name' => 'household', 'label' => 'Ménage']);

        $this->user = User::create([
            'name' => 'Alice',
            'email' => 'alice@example.test',
            'phone' => '01020304',
            'address_note' => 'Portail vert',
            'password' => 'Password123',
            'role_id' => $this->role->id,
            'sector_id' => $this->sector->id,
            'latitude' => 6.3703,
            'longitude' => 2.3912,
            'is_active' => true,
            'must_change_password' => false,
        ]);
    }

    public function test_requires_authentication(): void
    {
        $this->patchJson('/api/auth/me', ['name' => 'Bob'])->assertUnauthorized();
    }

    public function test_updates_allowed_fields_and_ignores_others(): void
    {
        $otherSector = Sector::create(['name' => 'Cadjehoun', 'code' => 'CDJ-01']);
        $adminRole = Role::create(['name' => 'super_admin', 'label' => 'Super Admin']);

        Sanctum::actingAs($this->user);

        $response = $this->patchJson('/api/auth/me', [
            'name' => 'Alice Modifiée',
            'phone' => '99887766',
            'address_note' => 'Face à la pharmacie',
            'email' => 'hacked@example.test',
            'role_id' => $adminRole->id,
            'sector_id' => $otherSector->id,
            'is_active' => false,
            'latitude' => 0,
            'longitude' => 0,
            'must_change_password' => true,
        ]);

        $response->assertOk()
            ->assertJsonPath('message', 'Profil mis à jour.')
            ->assertJsonPath('user.name', 'Alice Modifiée')
            ->assertJsonPath('user.phone', '99887766')
            ->assertJsonPath('user.address_note', 'Face à la pharmacie')
            ->assertJsonPath('user.email', 'alice@example.test')
            ->assertJsonPath('user.role', 'household')
            ->assertJsonPath('user.sector.id', $this->sector->id);

        $this->user->refresh();
        $this->assertSame('Alice Modifiée', $this->user->name);
        $this->assertSame('alice@example.test', $this->user->email);
        $this->assertSame($this->role->id, $this->user->role_id);
        $this->assertSame($this->sector->id, $this->user->sector_id);
        $this->assertTrue($this->user->is_active);
        $this->assertFalse($this->user->must_change_password);
        $this->assertDatabaseHas('audit_logs', [
            'event' => 'auth.profile.updated',
            'user_id' => $this->user->id,
        ]);
    }

    public function test_partial_update_and_nullable_clearing(): void
    {
        Sanctum::actingAs($this->user);

        $this->patchJson('/api/auth/me', [
            'phone' => null,
        ])->assertOk()
            ->assertJsonPath('user.name', 'Alice')
            ->assertJsonPath('user.phone', null)
            ->assertJsonPath('user.address_note', 'Portail vert');
    }

    public function test_validates_fields(): void
    {
        Sanctum::actingAs($this->user);

        $this->patchJson('/api/auth/me', [
            'name' => '',
            'phone' => str_repeat('1', 31),
            'address_note' => str_repeat('a', 256),
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['name', 'phone', 'address_note']);
    }

    public function test_blocked_when_password_change_required(): void
    {
        $this->user->forceFill(['must_change_password' => true])->save();
        Sanctum::actingAs($this->user);

        $this->patchJson('/api/auth/me', ['name' => 'Bob'])->assertForbidden();
    }
}
