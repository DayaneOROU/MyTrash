<?php

namespace App\Services;

use App\Enums\LoginStatus;
use App\Models\User;
use Illuminate\Support\Carbon;

final class LoginResult
{
    private function __construct(
        public readonly LoginStatus $status,
        public readonly ?User $user = null,
        public readonly ?Carbon $lockedUntil = null,
    ) {}

    public static function success(User $user): self
    {
        return new self(LoginStatus::Success, $user);
    }

    public static function invalid(?User $user = null): self
    {
        return new self(LoginStatus::Invalid, $user);
    }

    public static function locked(User $user, Carbon $lockedUntil): self
    {
        return new self(LoginStatus::Locked, $user, $lockedUntil);
    }

    public static function disabled(User $user): self
    {
        return new self(LoginStatus::Disabled, $user);
    }

    public static function forbidden(User $user): self
    {
        return new self(LoginStatus::Forbidden, $user);
    }
}
