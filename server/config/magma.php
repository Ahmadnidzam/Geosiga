<?php

// MAGMA Indonesia API. Credentials are read from env only and must never
// be sent to the mobile app or the browser (Technical Provisions 2.5-2.6).
return [
    'base_url' => rtrim(env('MAGMA_BASE_URL', 'https://vsi.esdm.go.id/data'), '/'),
    'app_id' => env('MAGMA_APP_ID'),
    'secret_key' => env('MAGMA_SECRET_KEY'),
    'timeout' => (int) env('MAGMA_TIMEOUT', 30),
    // Store for the login slot, token and quota counters (see config/cache.php 'magma').
    'cache_store' => env('MAGMA_CACHE_STORE', 'magma'),

    // Volcanoes whose activity reports (VAR) are collected as news. Demo area: Magelang (Merapi).
    'report_volcanoes' => array_filter(explode(',', env('MAGMA_REPORT_VOLCANOES', 'MER'))),

    // Official limits: 1 successful login per hour, 60 requests/minute,
    // 5000 requests/day; polling no faster than once per 3 s per endpoint.
    'limits' => [
        'per_minute' => 60,
        'per_day' => 5000,
        'min_poll_seconds' => 3,
    ],
];
