<?php

namespace App\Http\Controllers\Api;

use App\Enums\Platform;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\DeviceToken;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class DeviceTokenController extends Controller
{
    use ApiResponse;

    /**
     * Enregistre (ou réassigne) un jeton d'appareil pour l'utilisateur courant.
     */
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'token' => ['required', 'string', 'max:255'],
            'platform' => ['required', 'string', Rule::enum(Platform::class)],
        ], [
            'token.required' => "Le jeton de l'appareil est obligatoire.",
            'platform.required' => 'La plateforme est obligatoire.',
            'platform.enum' => 'Plateforme inconnue (android ou ios).',
        ]);

        // Upsert sur le jeton : un appareil partagé est rattaché au dernier compte connecté.
        $deviceToken = DeviceToken::updateOrCreate(
            ['token' => $data['token']],
            [
                'user_id' => $request->user()->id,
                'platform' => $data['platform'],
                'last_used_at' => now(),
            ]
        );

        return $this->created('Jeton enregistré.', [
            'id' => $deviceToken->id,
            'platform' => $deviceToken->platform->value,
            'last_used_at' => $deviceToken->last_used_at?->toIso8601String(),
        ]);
    }

    /**
     * Supprime un jeton d'appareil (à appeler à la déconnexion).
     */
    public function destroy(Request $request, string $token): JsonResponse
    {
        $deleted = DeviceToken::where('user_id', $request->user()->id)
            ->where('token', $token)
            ->delete();

        if ($deleted === 0) {
            return $this->ok('Jeton introuvable.', null, 404);
        }

        return $this->ok('Jeton supprimé.', null);
    }
}
