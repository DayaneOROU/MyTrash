<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AuditLogController extends Controller
{
    use ApiResponse;

    /**
     * Journal d'audit filtrable (utilisateur, action, période), paginé.
     */
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'user_id' => ['nullable', 'integer', 'exists:users,id'],
            'action' => ['nullable', 'string', 'max:60'],
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date', 'after_or_equal:from'],
        ]);

        $logs = AuditLog::with('user:id,name,email,role_id')
            ->when($data['user_id'] ?? null, fn ($query, $userId) => $query->where('user_id', $userId))
            // `action` correspond au champ `event` (ex. report.collected).
            ->when($data['action'] ?? null, fn ($query, $action) => $query->where('event', 'like', "%{$action}%"))
            ->when($data['from'] ?? null, fn ($query, $from) => $query->whereDate('created_at', '>=', $from))
            ->when($data['to'] ?? null, fn ($query, $to) => $query->whereDate('created_at', '<=', $to))
            ->orderByDesc('id')
            ->paginate(15);

        return $this->paginated('Journal d\'audit.', $logs, fn (AuditLog $log) => [
            'id' => $log->id,
            'event' => $log->event,
            'actor' => $log->user === null ? null : [
                'id' => $log->user->id,
                'name' => $log->user->name,
                'email' => $log->user->email,
            ],
            'actor_role' => $log->actor_role,
            'auditable_type' => $log->auditable_type,
            'auditable_id' => $log->auditable_id,
            'old_values' => $log->old_values,
            'new_values' => $log->new_values,
            'ip_address' => $log->ip_address,
            // Champ ajouté pour le panneau web (additif : les clients existants l'ignorent).
            'user_agent' => $log->user_agent,
            'created_at' => $log->created_at?->toIso8601String(),
        ]);
    }
}
