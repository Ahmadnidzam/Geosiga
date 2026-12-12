<?php

return [
    // Bump when the privacy policy text (DOC-03) changes; stored with every consent (UU PDP Pasal 24).
    'privacy_policy_version' => '2026-12-13',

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
        // GEOSIGA's own notification radius around a raised volcano, not an official zone (13 Des 2026).
        'volcano' => 30,
    ],

    // Online AI: guidance (BE-07) and assistant (BE-14). Event history may be sent to z.ai
    // (keputusan "Data MAGMA untuk AI", 11 Des 2026); never credentials or personal data.
    'ai' => [
        'enabled' => (bool) env('GEOSIGA_AI_ENABLED', false),
        // Steps are kept until their material changes; a failed call is tried again soon.
        'guidance_days' => 7,
        'retry_minutes' => 10,
    ],

    // Roads and zones around an affected user outside the bundled Magelang map (BE-17).
    // New areas are only built for points an active alert concerns, so this never becomes a bulk download.
    'area' => [
        'python' => env('GEOSIGA_PYTHON', 'python3'),
        'builds_per_day' => 40,
        'road_days' => 30,
    ],

    // PVMBG hazard map layers (BE-15, keputusan "Lapisan peta PVMBG"). Public WMS, no token.
    // Agreed with the organisers: 256x256 EPSG:3857 tiles at one zoom over each region, once a day,
    // cached on the server; the app downloads them from GEOSIGA, never from PVMBG.
    // role: avoid = routes go around it, penalty = routes prefer other roads, show = display only.
    'hazard_map' => [
        'wms_url' => env('MAGMA_WMS_URL', 'https://vsi.esdm.go.id/data/api/public/geohazard/map-layer/wms'),
        'zoom' => 12,
        'max_age_hours' => 48,
        // National map: tiles are fetched only when someone looks at them, then kept for a day.
        'live' => ['min_zoom' => 4, 'max_zoom' => 13, 'per_minute' => 120, 'per_day' => 5000],
        'layers' => [
            'krb' => ['layer' => 'pmbgi:KRB_GA_2023_KSP', 'label' => 'KRB Gunung Api', 'role' => 'avoid'],
            'rekomendasi' => ['layer' => 'pmbgi:ga_rek', 'label' => 'Zona Rekomendasi Gunung Api', 'role' => 'avoid'],
            'zkgt' => ['layer' => 'pmbgi:zkgt_indonesia', 'label' => 'Zona Kerentanan Gerakan Tanah', 'role' => 'penalty'],
            // {year}/{month} are filled with the current month (WIB), no leading zero.
            'prakiraan' => ['layer' => 'pmbgi:prakiraan_{year}_{month}', 'label' => 'Prakiraan Gerakan Tanah PVMBG', 'role' => 'show'],
            'krb_gempa' => ['layer' => 'pmbgi:krb_gempa_bumi_indonesia', 'label' => 'KRB Gempa Bumi', 'role' => 'show'],
        ],
    ],
];
