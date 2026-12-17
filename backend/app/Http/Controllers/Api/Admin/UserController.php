<?php

namespace App\Http\Controllers\Api\Admin;

use App\Enums\Role as RoleEnum;
use App\Http\Controllers\Api\Concerns\AdminScope;
use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Role;
use App\Models\User;
use App\Services\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class UserController extends Controller
{
    use AdminScope, ApiResponse;

    /** Rôles que l'administration peut créer (jamais super_admin ni household). */
    private const MANAGEABLE_ROLES = ['sector_admin', 'collector'];

    public function __construct(private readonly AuditLogger $auditLogger) {}

    /**
     * Liste des comptes du périmètre, filtrable.
     */
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'role' => ['nullable', Rule::enum(RoleEnum::class)],
            'sector_id' => ['nullable', 'integer', 'exists:sectors,id'],
            'is_active' => ['nullable', 'boolean'],
            'search' => ['nullable', 'string', 'max:100'],
        ]);

        $sectorId = $this->actingSectorId($request) ?? ($data['sector_id'] ?? null);

        $users = User::with(['role:id,name,label', 'sector:id,name,code', 'creator:id,name'])
            ->when($data['role'] ?? null, fn ($query, $role) => $query->whereHas('role', fn ($inner) => $inner->where('name', $role)))
            ->when($sectorId !== null, fn ($query) => $query->where('sector_id', $sectorId))
            ->when(isset($data['is_active']), fn ($query) => $query->where('is_active', (bool) $data['is_active']))
            ->when($data['search'] ?? null, function ($query, $search) {
                $query->where(fn ($inner) => $inner
                    ->where('name', 'like', "%{$search}%")
                    ->orWhere('email', 'like', "%{$search}%")
                    ->orWhere('phone', 'like', "%{$search}%"));
            })
            ->orderBy('name')
            ->paginate(15);

        return $this->paginated('Comptes.', $users, fn (User $user) => $this->serialize($user));
    }

    /**
     * Création d'un compte avec mot de passe provisoire (renvoyé une seule fois).
     */
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'string', 'email', 'max:255', 'unique:users,email'],
            'phone' => ['nullable', 'string', 'max:30'],
            'role' => ['required', 'string', Rule::in(self::MANAGEABLE_ROLES)],
            'sector_id' => ['nullable', 'integer', 'exists:sectors,id'],
        ], [
            'name.required' => 'Le nom est obligatoire.',
            'email.required' => "L'adresse e-mail est obligatoire.",
            'email.unique' => 'Cette adresse e-mail est déjà utilisée.',
            'role.in' => 'Rôle non autorisé à la création.',
        ]);

        $actor = $request->user();
        $isSuperAdmin = $this->isSuperAdmin($request);

        // Un sector_admin ne crée que des éboueurs, dans son propre secteur.
        if (! $isSuperAdmin) {
            if ($data['role'] !== RoleEnum::Collector->value) {
                return response()->json(['message' => 'Vous ne pouvez créer que des éboueurs.'], 403);
            }

            if ($actor->sector_id === null) {
                return $this->invalid('Aucun secteur associé à votre compte.', [], 422);
            }

            $data['sector_id'] = $actor->sector_id;
        } elseif (($data['sector_id'] ?? null) === null) {
            // Le super_admin doit préciser le secteur pour ces deux rôles.
            return $this->invalid('Le secteur est obligatoire pour ce rôle.', [
                'sector_id' => ['Le secteur est obligatoire pour ce rôle.'],
            ], 422);
        }

        $roleId = Role::where('name', $data['role'])->value('id');
        $plainPassword = $this->temporaryPassword();

        $user = User::create([
            'name' => $data['name'],
            'email' => $data['email'],
            'phone' => $data['phone'] ?? null,
            'password' => $plainPassword,
            'role_id' => $roleId,
            'sector_id' => $data['sector_id'],
            'must_change_password' => true,
            'created_by' => $actor->id,
        ]);

        // Relecture : is_active est un défaut SQL absent de l'instance créée.
        $user->refresh();

        $this->auditLogger->log('user.created', $actor, User::class, $user->id, null, [
            'email' => $user->email,
            'role' => $data['role'],
            'sector_id' => $user->sector_id,
        ], $request);

        return $this->created('Compte créé.', [
            'user' => $this->serialize($user->load(['role:id,name,label', 'sector:id,name,code'])),
            // Mot de passe en clair communiqué une seule fois (aucun e-mail envoyé).
            'temporary_password' => $plainPassword,
        ]);
    }

    public function show(Request $request, int $user): JsonResponse
    {
        $model = $this->findScopedUser($request, $user);

        if ($denied = $this->denyUnlessManageable($request, $model)) {
            return $denied;
        }

        return $this->ok('Compte.', $this->serialize($model));
    }

    /**
     * Mise à jour du nom et du téléphone ; le secteur n'est modifiable que par le super_admin.
     */
    public function update(Request $request, int $user): JsonResponse
    {
        $target = $this->findScopedUser($request, $user);

        if ($denied = $this->denyUnlessManageable($request, $target)) {
            return $denied;
        }

        $rules = [
            'name' => ['sometimes', 'string', 'max:255'],
            'phone' => ['sometimes', 'nullable', 'string', 'max:30'],
        ];

        if ($this->isSuperAdmin($request)) {
            $rules['sector_id'] = ['sometimes', 'nullable', 'integer', 'exists:sectors,id'];
        }

        $data = $request->validate($rules);
        $old = ['name' => $target->name, 'phone' => $target->phone, 'sector_id' => $target->sector_id];

        $target->fill($data)->save();

        $this->auditLogger->log('user.updated', $request->user(), User::class, $target->id, $old, $data, $request);

        return $this->ok('Compte mis à jour.', $this->serialize($target->load(['role:id,name,label', 'sector:id,name,code'])));
    }

    /**
     * Réactivation d'un compte.
     */
    public function activate(Request $request, int $user): JsonResponse
    {
        $target = $this->findScopedUser($request, $user);

        if ($denied = $this->denyUnlessManageable($request, $target)) {
            return $denied;
        }

        $target->forceFill(['is_active' => true])->save();

        $this->auditLogger->log('user.activated', $request->user(), User::class, $target->id, ['is_active' => false], ['is_active' => true], $request);

        return $this->ok('Compte activé.', $this->serialize($target));
    }

    /**
     * Désactivation : les jetons Sanctum sont révoqués immédiatement.
     */
    public function deactivate(Request $request, int $user): JsonResponse
    {
        $target = $this->findScopedUser($request, $user);

        if ($request->user()->id === $target->id) {
            return response()->json(['message' => 'Vous ne pouvez pas désactiver votre propre compte.'], 403);
        }

        if ($denied = $this->denyUnlessManageable($request, $target)) {
            return $denied;
        }

        DB::transaction(function () use ($target, $request) {
            $target->forceFill(['is_active' => false])->save();
            // Coupe immédiatement toutes les sessions API de l'utilisateur.
            $target->tokens()->delete();

            $this->auditLogger->log('user.deactivated', $request->user(), User::class, $target->id, ['is_active' => true], ['is_active' => false], $request);
        });

        return $this->ok('Compte désactivé.', $this->serialize($target));
    }

    /**
     * Suppression logique + révocation des jetons.
     */
    public function destroy(Request $request, int $user): JsonResponse
    {
        $target = $this->findScopedUser($request, $user);

        if ($request->user()->id === $target->id) {
            return response()->json(['message' => 'Vous ne pouvez pas supprimer votre propre compte.'], 403);
        }

        if ($denied = $this->denyUnlessManageable($request, $target)) {
            return $denied;
        }

        DB::transaction(function () use ($target, $request) {
            $target->tokens()->delete();
            $target->delete();

            $this->auditLogger->log('user.deleted', $request->user(), User::class, $target->id, [
                'email' => $target->email,
            ], null, $request);
        });

        return $this->ok('Compte supprimé.', null);
    }

    /**
     * Réinitialisation : nouveau mot de passe provisoire renvoyé une seule fois.
     */
    public function resetPassword(Request $request, int $user): JsonResponse
    {
        $target = $this->findScopedUser($request, $user);

        if ($denied = $this->denyUnlessManageable($request, $target)) {
            return $denied;
        }

        $plainPassword = $this->temporaryPassword();

        DB::transaction(function () use ($target, $plainPassword, $request) {
            $target->forceFill([
                'password' => $plainPassword,
                'must_change_password' => true,
                'failed_login_attempts' => 0,
                'locked_until' => null,
            ])->save();

            // Les sessions ouvertes avec l'ancien mot de passe sont révoquées.
            $target->tokens()->delete();

            $this->auditLogger->log('user.password.reset', $request->user(), User::class, $target->id, null, [
                'email' => $target->email,
            ], $request);
        });

        return $this->ok('Mot de passe réinitialisé.', [
            'user' => $this->serialize($target),
            'temporary_password' => $plainPassword,
        ]);
    }

    /**
     * Récupère un compte (404 s'il n'existe pas) ; le cloisonnement est
     * appliqué juste après par denyUnlessManageable() pour renvoyer un 403 explicite.
     */
    private function findScopedUser(Request $request, int $userId): User
    {
        return User::with(['role:id,name,label', 'sector:id,name,code', 'creator:id,name'])
            ->findOrFail($userId);
    }

    /**
     * Un sector_admin ne touche que des éboueurs de son secteur.
     */
    private function denyUnlessManageable(Request $request, User $target): ?JsonResponse
    {
        if ($this->isSuperAdmin($request)) {
            return null;
        }

        if ($target->role?->name !== RoleEnum::Collector->value || $target->sector_id !== $request->user()->sector_id) {
            return response()->json(['message' => 'Compte hors de votre périmètre.'], 403);
        }

        return null;
    }

    /**
     * Mot de passe provisoire de 12 caractères, avec au moins une lettre et un chiffre.
     */
    private function temporaryPassword(): string
    {
        do {
            $password = Str::random(12);
        } while (! preg_match('/[A-Za-z]/', $password) || ! preg_match('/\d/', $password));

        return $password;
    }

    private function serialize(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'role' => $user->role?->name,
            'sector' => $user->sector === null ? null : [
                'id' => $user->sector->id,
                'name' => $user->sector->name,
                'code' => $user->sector->code,
            ],
            'is_active' => (bool) $user->is_active,
            'must_change_password' => (bool) $user->must_change_password,
            'created_by' => $user->creator?->name,
            'last_login_at' => $user->last_login_at?->toIso8601String(),
            'created_at' => $user->created_at?->toIso8601String(),
        ];
    }
}
