<?php

namespace App\Enums;

enum Role: string
{
    case SuperAdmin = 'super_admin';
    case SectorAdmin = 'sector_admin';
    case Collector = 'collector';
    case Household = 'household';
}
