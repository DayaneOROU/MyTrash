<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

/**
 * Logique de connexion partagée entre l'API et le panneau web.
 * Le préfixe d'événement distingue les deux canaux dans audit_logs.
 */
class LoginService
{
    public function __construct(private readonly AuditLogger $auditLogger) {}

    public static function throttleKey(string $email, ?string $ip): string
    {
        return mb_strtolower($email).'|'.$ip;
    }

    /**
     * @param  array<int, string>|null  $allowedRoles  Rôles autorisés (null = pas de restriction).
     * @param  bool  $checkDisabledAfterPassword  Le web ne révèle « compte désactivé » qu'avec un mot de passe correct.
     */
    public function attempt(
        string $email,
        string $password,
        Request $request,
        string $eventPrefix = 'auth',
        ?array $allowedRoles = null,
        bool $checkDisabledAfterPassword = false,
    ): LoginResult {
        $user = User::withTrashed()->where('email', $email)->first();

        if ($user !== null && $user->locked_until !== null && $user->locked_until->isFuture()) {
            $this->auditLogger->log("{$eventPrefix}.login.locked", $user, User::class, $user->id, null, [
                'email' => $user->email,
                'locked_until' => $user->locked_until->toIso8601String(),
            ], $request);

            return LoginResult::locked($user, $user->locked_until);
        }

        if ($user === null) {
            $this->auditLogger->log("{$eventPrefix}.login.failed", null, User::class, null, null, [
                'email' => mb_strtolower($email),
            ], $request);

            return LoginResult::invalid();
        }

        if (! $checkDisabledAfterPassword && $this->isDisabled($user)) {
            return LoginResult::disabled($user);
        }

        if (! Hash::check($password, $user->password)) {
            return $this->registerFailure($user, $request, $eventPrefix);
        }

        if ($checkDisabledAfterPassword && $this->isDisabled($user)) {
            return LoginResult::disabled($user);
        }

        if ($allowedRoles !== null && ! in_array($user->role?->name, $allowedRoles, true)) {
            $this->auditLogger->log("{$eventPrefix}.login.failed", $user, User::class, $user->id, null, [
                'email' => $user->email,
                'reason' => 'role_not_allowed',
            ], $request);

            return LoginResult::forbidden($user);
        }

        $user->forceFill([
            'failed_login_attempts' => 0,
            'locked_until' => null,
            'last_login_at' => now(),
        ])->save();

        $this->auditLogger->log("{$eventPrefix}.login.success", $user, User::class, $user->id, null, [
            'email' => $user->email,
        ], $request);

        return LoginResult::success($user);
    }

    private function registerFailure(User $user, Request $request, string $eventPrefix): LoginResult
    {
        $attempts = $user->failed_login_attempts + 1;
        $maxAttempts = (int) config('mytrash.login.max_attempts', 5);

        if ($attempts >= $maxAttempts) {
            $lockedUntil = now()->addMinutes((int) config('mytrash.login.lock_minutes', 15));

            $user->forceFill(['failed_login_attempts' => 0, 'locked_until' => $lockedUntil])->save();

            $this->auditLogger->log("{$eventPrefix}.login.locked", $user, User::class, $user->id, null, [
                'email' => $user->email,
                'locked_until' => $lockedUntil->toIso8601String(),
            ], $request);

            return LoginResult::locked($user, $lockedUntil);
        }

        $user->forceFill(['failed_login_attempts' => $attempts])->save();

        $this->auditLogger->log("{$eventPrefix}.login.failed", $user, User::class, $user->id, null, [
            'email' => $user->email,
            'failed_login_attempts' => $attempts,
        ], $request);

        return LoginResult::invalid($user);
    }

    private function isDisabled(User $user): bool
    {
        return $user->trashed() || ! $user->is_active;
    }
}
