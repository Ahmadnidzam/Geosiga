<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Resend, Postmark, AWS, and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'zai' => [
        'key' => env('ZAI_API_KEY'),
        'base_url' => env('ZAI_BASE_URL', 'https://api.z.ai/api/paas/v4'),
        'model' => env('ZAI_MODEL', 'glm-5.3-flash'),
        // glm-5.x always reasons; "low" keeps guidance at ~6-8 s instead of ~70 s (measured 11 Dec 2026).
        'reasoning_effort' => env('ZAI_REASONING_EFFORT', 'low'),
        'timeout' => (int) env('ZAI_TIMEOUT', 20),
    ],

    // BMKG open data (public, no key). Limit: 60 requests/minute/IP; BMKG must be credited as source.
    'bmkg' => [
        'quake_url' => env('BMKG_QUAKE_URL', 'https://data.bmkg.go.id/DataMKG/TEWS'),
        'nowcast_url' => env('BMKG_NOWCAST_URL', 'https://www.bmkg.go.id/alerts/nowcast/id'),
        'timeout' => (int) env('BMKG_TIMEOUT', 20),
        'per_minute' => 60,
    ],

    // SMS Gateway for Android (capcom6, Apache-2.0) for phone OTP. URL is the local server
    // (http://<phone-ip>:8080) or the cloud API base https://api.sms-gate.app/3rdparty/v1; credentials come from env only.
    'sms_gateway' => [
        'url' => env('SMS_GATEWAY_URL'),
        'username' => env('SMS_GATEWAY_USERNAME'),
        'password' => env('SMS_GATEWAY_PASSWORD'),
        'timeout' => (int) env('SMS_GATEWAY_TIMEOUT', 15),
    ],

    'fcm' => [
        'project_id' => env('FCM_PROJECT_ID'),
        'credentials' => env('FCM_CREDENTIALS'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

];
