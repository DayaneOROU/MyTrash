<?php

return [

    'login' => [
        'max_attempts' => (int) env('MYTRASH_LOGIN_MAX_ATTEMPTS', 5),
        'lock_minutes' => (int) env('MYTRASH_LOGIN_LOCK_MINUTES', 15),
    ],

    'sectors' => [
        'tolerance_meters' => (float) env('BOUNDARY_TOLERANCE_METERS', 50),
    ],

];
