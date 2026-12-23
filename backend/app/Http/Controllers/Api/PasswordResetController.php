<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\ForgotPasswordRequest;
use App\Http\Requests\Auth\ResetPasswordWithCodeRequest;
use App\Mail\PasswordResetCodeMail;
use App\Models\PasswordResetCode;
use App\Models\User;
use App\Services\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Validation\ValidationException;

class PasswordResetController extends Controller
{
    private const TTL_MINUTES = 15;

    private const MAX_ATTEMPTS = 5;

    private const MAX_DAILY_REQUESTS = 5;

    private const DAILY_WINDOW_SECONDS = 86400;

    private const GENERIC_SENT_MESSAGE = "Si un compte actif correspond à cette adresse, un code à 6 chiffres vient d'être envoyé.";

    public function __construct(private readonly AuditLogger $auditLogger) {}

    public function forgot(ForgotPasswordRequest $request): JsonResponse
    {
        $email = mb_strtolower(trim($request->validated('email')));
        $dailyKey = 'password-forgot-daily|'.$email;

        if (RateLimiter::tooManyAttempts($dailyKey, self::MAX_DAILY_REQUESTS)) {
            return response()->json(['message' => self::GENERIC_SENT_MESSAGE]);
        }

        RateLimiter::hit($dailyKey, self::DAILY_WINDOW_SECONDS);

        $dailyCount = PasswordResetCode::where('email', $email)
            ->where('created_at', '>=', now()->subDay())
            ->count();

        if ($dailyCount >= self::MAX_DAILY_REQUESTS) {
            return response()->json(['message' => self::GENERIC_SENT_MESSAGE]);
        }

        $user = User::where('email', $email)->where('is_active', true)->first();

        if ($user !== null) {
            $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

            DB::transaction(function () use ($email, $code) {
                PasswordResetCode::where('email', $email)
                    ->whereNull('used_at')
                    ->update(['used_at' => now()]);

                PasswordResetCode::create([
                    'email' => $email,
                    'code_hash' => Hash::make($code),
                    'attempts' => 0,
                    'expires_at' => now()->addMinutes(self::TTL_MINUTES),
                    'created_at' => now(),
                ]);
            });

            Mail::to($user->email)->send(new PasswordResetCodeMail($code, self::TTL_MINUTES));

            $this->auditLogger->log(
                'auth.password.reset_requested',
                $user,
                User::class,
                $user->id,
                null,
                ['email' => $user->email],
                $request,
            );
        }

        return response()->json(['message' => self::GENERIC_SENT_MESSAGE]);
    }

    public function reset(ResetPasswordWithCodeRequest $request): JsonResponse
    {
        $data = $request->validated();
        $email = mb_strtolower(trim($data['email']));

        $invalid = ValidationException::withMessages([
            'code' => 'Code invalide ou expiré.',
        ]);

        $record = PasswordResetCode::where('email', $email)
            ->whereNull('used_at')
            ->where('expires_at', '>', now())
            ->orderByDesc('id')
            ->first();

        if ($record === null || $record->attempts >= self::MAX_ATTEMPTS) {
            throw $invalid;
        }

        $record->increment('attempts');

        if (! Hash::check($data['code'], $record->code_hash)) {
            if ($record->attempts >= self::MAX_ATTEMPTS) {
                $record->forceFill(['used_at' => now()])->save();
            }

            throw $invalid;
        }

        $user = User::where('email', $email)->where('is_active', true)->first();

        if ($user === null) {
            $record->forceFill(['used_at' => now()])->save();
            throw $invalid;
        }

        DB::transaction(function () use ($record, $user, $data) {
            $record->forceFill(['used_at' => now()])->save();

            $user->forceFill([
                'password' => $data['password'],
                'must_change_password' => false,
                'failed_login_attempts' => 0,
                'locked_until' => null,
            ])->save();

            $user->tokens()->delete();
        });

        $this->auditLogger->log(
            'auth.password.reset_by_code',
            $user,
            User::class,
            $user->id,
            null,
            ['email' => $user->email, 'sessions_revoked' => true],
            $request,
        );

        return response()->json([
            'message' => 'Mot de passe réinitialisé. Vous pouvez vous connecter.',
        ]);
    }
}
