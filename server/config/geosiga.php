<?php

return [
    // Bump when the privacy policy text (DOC-03) changes; stored with every consent (UU PDP Pasal 24).
    'privacy_policy_version' => '2026-12-11',

    'otp' => [
        'ttl_minutes' => 5,
        'max_attempts' => 5,
        'per_phone_per_hour' => 3,
        'per_device_per_hour' => 5,
    ],

    // Point alerts reach devices within this distance of the epicentre/location (MB-04).
    'alert_radius_km' => [
        'earthquake' => 100,
        'tsunami' => 300,
        'ground_movement' => 20,
    ],

    // Online AI guidance (BE-07). Off until the organisers allow sending MAGMA content to z.ai
    // (PVMBG information may not be shared with third parties without written consent).
    'ai' => [
        'enabled' => (bool) env('GEOSIGA_AI_ENABLED', false),
        'cache_minutes' => 60,
    ],
];
