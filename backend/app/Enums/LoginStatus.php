<?php

namespace App\Enums;

enum LoginStatus: string
{
    case Success = 'success';
    case Invalid = 'invalid';
    case Locked = 'locked';
    case Disabled = 'disabled';
    case Forbidden = 'forbidden';
}
