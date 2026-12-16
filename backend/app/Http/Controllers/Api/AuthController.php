<?php

namespace App\Http\Controllers\Api;

use App\Enums\Role as RoleEnum;
use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\ChangePasswordRequest;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Resources\UserResource;
use App\Enums\LoginStatus;
use App\Models\Role;
use App\Models\User;
use App\Services\AuditLogger;
use App\Services\LoginService;
use App\Services\SectorLocator;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\PersonalAccessToken;

class AuthController extends Controller
{
    public function __construct(
        private readonly SectorLocator $sectorLocator,
        private readonly AuditLogger $auditLogger,
        private readonly LoginService $loginService,
    ) {}

    public function register(RegisterRequest $request): JsonResponse
    {
        $data = $request->validated();

        $sector = $this->sectorLocator->find((float) $data['latitude'], (float) $data['longitude']);

        if ($sector === null) {
            throw ValidationException::withMessages([
                'latitude' => 'Votre position est hors des secteurs couverts.',
            ]);
        }

        $household = Role::where('name', RoleEnum::Household->value)->firstOrFail();

        $user = User::create([
            'name' => $data['name'],
            'email' => $data['email'],
            'phone' => $data['phone'] ?? null,
            'password' => $data['password'],
            'role_id' => $household->id,
            'sector_id' => $sector->id,
            'latitude' => $data['latitude'],
            'longitude' => $data['longitude'],
            'address_note' => $data['address_note'] ?? null,
        ]);

        // Relecture : is_active / must_change_password sont des défauts SQL absents de l'instance créée.
        $user->refresh();

        $token = $user->createToken($data['device_name'] ?? 'mobile')->plainTextToken;

        $this->auditLogger->log(
            'auth.register',
            $user,
            User::class,
            $user->id,
            null,
            ['email' => $user->email, 'role' => 'household', 'sector_id' => $sector->id],
            $request,
        );

        return response()->json([
            'token' => $token,
            'token_type' => 'Bearer',
            'user' => new UserResource($user->load('role', 'sector')),
        ], 201);
    }

    public function login(LoginRequest $request): JsonResponse
    {
        $data = $request->validated();

        $result = $this->loginService->attempt($data['email'], $data['password'], $request);

        switch ($result->status) {
            case LoginStatus::Locked:
                return response()->json([
                    'message' => 'Compte temporairement verrouillé.',
                    'code' => 'account_locked',
                    'locked_until' => $result->lockedUntil?->toIso8601String(),
                ], 423);

            case LoginStatus::Disabled:
                return response()->json([
                    'message' => 'Compte désactivé.',
                    'code' => 'account_disabled',
                ], 403);

            case LoginStatus::Forbidden:
                return response()->json([
                    'message' => 'Accès réservé aux administrateurs.',
                    'code' => 'forbidden_role',
                ], 403);

            case LoginStatus::Invalid:
                return $this->invalidCredentials();

            case LoginStatus::Success:
                $user = $result->user;

                $token = $user->createToken($data['device_name'] ?? 'mobile')->plainTextToken;

                return response()->json([
                    'token' => $token,
                    'token_type' => 'Bearer',
                    'user' => new UserResource($user->load('role', 'sector')),
                    'must_change_password' => (bool) $user->must_change_password,
                ]);
        }

        return $this->invalidCredentials();
    }

    public function logout(Request $request): Response
    {
        /** @var PersonalAccessToken|null $token */
        $token = $request->user()->currentAccessToken();

        $token?->delete();

        return response()->noContent();
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json([
            'user' => new UserResource($request->user()->load('role', 'sector')),
        ]);
    }

    public function changePassword(ChangePasswordRequest $request): JsonResponse
    {
        $user = $request->user();

        if (! Hash::check((string) $request->validated('current_password'), $user->password)) {
            throw ValidationException::withMessages([
                'current_password' => 'Le mot de passe actuel est incorrect.',
            ]);
        }

        $user->forceFill([
            'password' => $request->validated('password'),
            'must_change_password' => false,
        ])->save();

        $currentTokenId = $user->currentAccessToken()?->getKey();

        $user->tokens()
            ->when($currentTokenId !== null, fn ($query) => $query->whereKeyNot($currentTokenId))
            ->delete();

        $this->auditLogger->log('auth.password.changed', $user, User::class, $user->id, null, [
            'email' => $user->email,
            'sessions_revoked' => true,
        ], $request);

        return response()->json([
            'message' => 'Mot de passe mis à jour.',
            'user' => new UserResource($user->load('role', 'sector')),
        ]);
    }

    private function invalidCredentials(): JsonResponse
    {
        return response()->json(['message' => 'Identifiants invalides.'], 401);
    }
}
