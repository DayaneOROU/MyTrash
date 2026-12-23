<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\UpdateProfileRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\AuditLogger;
use Illuminate\Http\JsonResponse;

class ProfileController extends Controller
{
    private const ALLOWED_FIELDS = ['name', 'phone', 'address_note'];

    public function __construct(private readonly AuditLogger $auditLogger) {}

    public function update(UpdateProfileRequest $request): JsonResponse
    {
        $user = $request->user();
        $data = array_intersect_key($request->validated(), array_flip(self::ALLOWED_FIELDS));

        if ($data !== []) {
            $oldValues = array_intersect_key($user->only(self::ALLOWED_FIELDS), $data);
            $user->forceFill($data)->save();

            $this->auditLogger->log(
                'auth.profile.updated',
                $user,
                User::class,
                $user->id,
                $oldValues,
                $user->only(array_keys($data)),
                $request,
            );
        }

        return response()->json([
            'message' => 'Profil mis à jour.',
            'user' => new UserResource($user->load('role', 'sector')),
        ]);
    }
}
