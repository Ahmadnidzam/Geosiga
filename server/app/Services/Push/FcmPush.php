<?php

namespace App\Services\Push;

use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\Http;
use RuntimeException;

// FCM HTTP v1 with a service-account JWT. The key file lives outside the repo (FCM_CREDENTIALS path).
class FcmPush implements PushChannel
{
    public function send(string $token, array $data): void
    {
        $res = Http::withToken($this->accessToken())->timeout(15)
            ->post('https://fcm.googleapis.com/v1/projects/'.config('services.fcm.project_id').'/messages:send', [
                'message' => [
                    'token' => $token,
                    'data' => $data, // data-only: the app renders tiered sound/vibration itself
                    'android' => ['priority' => 'HIGH', 'ttl' => '3600s'],
                ],
            ]);

        if ($res->successful()) {
            return;
        }
        $code = $res->json('error.details.0.errorCode') ?? $res->json('error.status');
        if ($res->status() === 404 || $code === 'UNREGISTERED') {
            throw new InvalidPushToken('FCM token unregistered');
        }
        throw new RuntimeException("FCM send failed (HTTP {$res->status()} {$code})");
    }

    private function accessToken(): string
    {
        $cached = Cache::get('fcm:access-token');
        if ($cached) {
            return Crypt::decryptString($cached);
        }

        $path = (string) config('services.fcm.credentials');
        $key = is_file($path) ? json_decode((string) file_get_contents($path), true) : null;
        if (! isset($key['client_email'], $key['private_key'], $key['token_uri'])) {
            throw new RuntimeException('FCM is not configured');
        }

        $b64 = fn (string $s) => rtrim(strtr(base64_encode($s), '+/', '-_'), '=');
        $now = time();
        $unsigned = $b64(json_encode(['alg' => 'RS256', 'typ' => 'JWT'])).'.'.$b64(json_encode([
            'iss' => $key['client_email'],
            'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
            'aud' => $key['token_uri'],
            'iat' => $now,
            'exp' => $now + 3600,
        ]));
        if (! openssl_sign($unsigned, $signature, $key['private_key'], OPENSSL_ALGO_SHA256)) {
            throw new RuntimeException('FCM key could not sign');
        }

        $res = Http::asForm()->timeout(15)->post($key['token_uri'], [
            'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            'assertion' => $unsigned.'.'.$b64($signature),
        ]);
        if (! $res->successful() || ! $res->json('access_token')) {
            throw new RuntimeException("FCM auth failed (HTTP {$res->status()})");
        }

        $ttl = max(60, (int) $res->json('expires_in', 3600) - 120);
        Cache::put('fcm:access-token', Crypt::encryptString($res->json('access_token')), $ttl);

        return $res->json('access_token');
    }
}
