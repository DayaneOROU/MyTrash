<?php

namespace Tests\Feature\Auth;

use App\Mail\PasswordResetCodeMail;
use App\Models\PasswordResetCode;
use App\Models\Role;
use App\Models\Sector;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class PasswordResetCodeTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();

        $sector = Sector::create(['name' => 'Gbégamey', 'code' => 'GBG-01']);
        $role = Role::create(['name' => 'household', 'label' => 'Ménage']);

        $this->user = User::create([
            'name' => 'Alice',
            'email' => 'alice@example.test',
            'password' => 'OldPass123',
            'role_id' => $role->id,
            'sector_id' => $sector->id,
            'is_active' => true,
        ]);
    }

    public function test_returns_same_response_whether_account_exists_or_not(): void
    {
        Mail::fake();

        $existing = $this->postJson('/api/auth/forgot-password', [
            'email' => 'alice@example.test',
        ]);
        $unknown = $this->postJson('/api/auth/forgot-password', [
            'email' => 'unknown@example.test',
        ]);

        $existing->assertOk();
        $unknown->assertOk();
        $this->assertSame($existing->json('message'), $unknown->json('message'));

        Mail::assertSent(PasswordResetCodeMail::class, 1);
        Mail::assertSent(PasswordResetCodeMail::class, function (PasswordResetCodeMail $mail) {
            return $mail->hasTo('alice@example.test') && preg_match('/^\d{6}$/', $mail->code) === 1;
        });
    }

    public function test_resets_password_and_revokes_tokens_once(): void
    {
        Mail::fake();
        $this->user->createToken('mobile');

        $this->postJson('/api/auth/forgot-password', [
            'email' => 'alice@example.test',
        ])->assertOk();

        $sentCode = null;
        Mail::assertSent(PasswordResetCodeMail::class, function (PasswordResetCodeMail $mail) use (&$sentCode) {
            $sentCode = $mail->code;

            return true;
        });

        $this->postJson('/api/auth/reset-password', [
            'email' => 'alice@example.test',
            'code' => $sentCode,
            'password' => 'NewPass456',
            'password_confirmation' => 'NewPass456',
        ])->assertOk();

        $this->user->refresh();
        $this->assertTrue(Hash::check('NewPass456', $this->user->password));
        $this->assertSame(0, $this->user->tokens()->count());

        $this->postJson('/api/auth/reset-password', [
            'email' => 'alice@example.test',
            'code' => $sentCode,
            'password' => 'OtherPass789',
            'password_confirmation' => 'OtherPass789',
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['code']);
    }

    public function test_rejects_expired_code(): void
    {
        PasswordResetCode::create([
            'email' => 'alice@example.test',
            'code_hash' => Hash::make('123456'),
            'attempts' => 0,
            'expires_at' => now()->subMinute(),
            'created_at' => now()->subMinutes(16),
        ]);

        $this->postJson('/api/auth/reset-password', [
            'email' => 'alice@example.test',
            'code' => '123456',
            'password' => 'NewPass456',
            'password_confirmation' => 'NewPass456',
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['code']);
    }

    public function test_invalidates_code_after_five_failed_attempts(): void
    {
        PasswordResetCode::create([
            'email' => 'alice@example.test',
            'code_hash' => Hash::make('654321'),
            'attempts' => 0,
            'expires_at' => now()->addMinutes(15),
            'created_at' => now(),
        ]);

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/auth/reset-password', [
                'email' => 'alice@example.test',
                'code' => '000000',
                'password' => 'NewPass456',
                'password_confirmation' => 'NewPass456',
            ])->assertUnprocessable();
        }

        $this->postJson('/api/auth/reset-password', [
            'email' => 'alice@example.test',
            'code' => '654321',
            'password' => 'NewPass456',
            'password_confirmation' => 'NewPass456',
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['code']);
    }

    public function test_limits_daily_code_requests_to_five_with_same_response(): void
    {
        Mail::fake();

        $firstMessage = null;
        for ($i = 0; $i < 5; $i++) {
            $response = $this->postJson('/api/auth/forgot-password', [
                'email' => 'alice@example.test',
            ])->assertOk();
            $firstMessage ??= $response->json('message');
        }

        Mail::assertSent(PasswordResetCodeMail::class, 5);
        $this->assertSame(5, PasswordResetCode::where('email', 'alice@example.test')->count());

        $this->travel(2)->minutes();

        $blockedExisting = $this->postJson('/api/auth/forgot-password', [
            'email' => 'alice@example.test',
        ])->assertOk();

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/auth/forgot-password', [
                'email' => 'unknown@example.test',
            ])->assertOk();
        }

        $this->travel(2)->minutes();

        $blockedUnknown = $this->postJson('/api/auth/forgot-password', [
            'email' => 'unknown@example.test',
        ])->assertOk();

        $this->assertSame($firstMessage, $blockedExisting->json('message'));
        $this->assertSame($firstMessage, $blockedUnknown->json('message'));
        Mail::assertSent(PasswordResetCodeMail::class, 5);
        $this->assertSame(5, PasswordResetCode::where('email', 'alice@example.test')->count());

        $this->travel(24)->hours();

        $this->postJson('/api/auth/forgot-password', [
            'email' => 'alice@example.test',
        ])->assertOk();

        Mail::assertSent(PasswordResetCodeMail::class, 6);
        $this->assertSame(6, PasswordResetCode::where('email', 'alice@example.test')->count());
    }
}
