<?php

namespace App\Enums;

enum ReportStatus: string
{
    case Pending = 'pending';
    case Collected = 'collected';
    case Cancelled = 'cancelled';
}
