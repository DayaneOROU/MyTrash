<?php

namespace App\Services;

use App\Models\AuditLog;
use App\Models\User;
use Illuminate\Http\Request;

class AuditLogger
{
    /**
     * Les clés sensibles sont retirées des instantanés avant écriture.
     */
    private const SENSITIVE_KEYS = ['password', 'password_confirmation', 'token', 'access_token', 'secret'];

    public function log(
        string $event,
        ?User $user,
        ?string $auditableType = null,
        ?int $auditableId = null,
        ?array $oldValues = null,
        ?array $newValues = null,
        ?Request $request = null,
    ): AuditLog {
        return AuditLog::create([
            'user_id' => $user?->id,
            'actor_role' => $user?->role?->name,
            'event' => $event,
            'auditable_type' => $auditableType,
            'auditable_id' => $auditableId,
            'old_values' => $this->sanitize($oldValues),
            'new_values' => $this->sanitize($newValues),
            'ip_address' => $request?->ip(),
            'user_agent' => $request?->userAgent() !== null
                ? mb_substr((string) $request->userAgent(), 0, 512)
                : null,
        ]);
    }

    private function sanitize(?array $values): ?array
    {
        if ($values === null) {
            return null;
        }

        foreach (array_keys($values) as $key) {
            foreach (self::SENSITIVE_KEYS as $sensitive) {
                if (stripos((string) $key, $sensitive) !== false) {
                    unset($values[$key]);

                    break;
                }
            }
        }

        return $values;
    }
}
