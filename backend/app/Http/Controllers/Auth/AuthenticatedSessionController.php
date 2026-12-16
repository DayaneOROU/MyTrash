<?php

namespace App\Http\Controllers\Auth;

use App\Enums\LoginStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Models\User;
use App\Services\AuditLogger;
use App\Services\LoginService;
use Illuminate\Cache\RateLimiter;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Validation\ValidationException;
use Illuminate\View\View;

class AuthenticatedSessionController extends Controller
{
    /** Le panneau web est réservé à l'administration. */
    private const ALLOWED_ROLES = ['super_admin', 'sector_admin'];

    private const MAX_ATTEMPTS_PER_MINUTE = 10;

    public function __construct(
        private readonly LoginService $loginService,
        private readonly AuditLogger $auditLogger,
        private readonly RateLimiter $rateLimiter,
    ) {}

    public function create(): View
    {
        return view('auth.login');
    }

    public function store(LoginRequest $request): RedirectResponse
    {
        $data = $request->validated();

        $this->ensureIsNotRateLimited($request, (string) $data['email']);

        $result = $this->loginService->attempt(
            (string) $data['email'],
            (string) $data['password'],
            $request,
            'auth.web',
            self::ALLOWED_ROLES,
            checkDisabledAfterPassword: true,
        );

        if ($result->status === LoginStatus::Success) {
            $this->rateLimiter->clear($this->throttleKey($request, (string) $data['email']));

            Auth::guard('web')->login($result->user);

            $request->session()->regenerate();

            if ($result->user->must_change_password) {
                return redirect()->route('profile.edit')
                    ->with('status', 'Vous devez changer votre mot de passe avant de continuer.');
            }

            return redirect()->intended(route('dashboard', absolute: false));
        }

        $this->rateLimiter->hit($this->throttleKey($request, (string) $data['email']), 60);

        throw ValidationException::withMessages([
            'email' => match ($result->status) {
                LoginStatus::Locked => 'Compte temporairement verrouillé suite à plusieurs échecs de connexion. Réessayez plus tard.',
                LoginStatus::Disabled => 'Ce compte est désactivé.',
                LoginStatus::Forbidden => 'Accès réservé aux administrateurs.',
                default => 'Identifiants invalides.',
            },
        ]);
    }

    public function destroy(Request $request): RedirectResponse
    {
        $user = $request->user();

        if ($user !== null) {
            $this->auditLogger->log('auth.web.logout', $user, User::class, $user->id, null, [
                'email' => $user->email,
            ], $request);
        }

        Auth::guard('web')->logout();

        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('login');
    }

    /**
     * Même règle que le limiteur nommé « login » de l'API (e-mail + IP), rendue ici en erreur de formulaire.
     */
    private function ensureIsNotRateLimited(Request $request, string $email): void
    {
        if ($this->rateLimiter->tooManyAttempts($this->throttleKey($request, $email), self::MAX_ATTEMPTS_PER_MINUTE)) {
            throw ValidationException::withMessages([
                'email' => 'Trop de tentatives de connexion. Réessayez dans une minute.',
            ]);
        }
    }

    private function throttleKey(Request $request, string $email): string
    {
        return 'web-login:'.LoginService::throttleKey($email, $request->ip());
    }
}
