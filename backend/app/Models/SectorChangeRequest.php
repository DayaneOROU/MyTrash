<?php

namespace App\Models;

use App\Enums\ChangeRequestStatus;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SectorChangeRequest extends Model
{
    protected $fillable = [
        'user_id',
        'from_sector_id',
        'to_sector_id',
        'reason',
        'status',
        'decided_by',
        'decided_at',
        'decision_note',
        'pending_user_id',
    ];

    protected function casts(): array
    {
        return [
            'status' => ChangeRequestStatus::class,
            'decided_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function fromSector(): BelongsTo
    {
        return $this->belongsTo(Sector::class, 'from_sector_id');
    }

    public function toSector(): BelongsTo
    {
        return $this->belongsTo(Sector::class, 'to_sector_id');
    }

    public function decider(): BelongsTo
    {
        return $this->belongsTo(User::class, 'decided_by');
    }
}
