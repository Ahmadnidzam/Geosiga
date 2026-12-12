<?php

namespace App\Services\Citizen;

use Illuminate\Support\Facades\Http;
use RuntimeException;
use Throwable;

// SMS Gateway for Android (https://docs.sms-gate.app), local or cloud mode: POST {url}/messages (cloud base: https://api.sms-gate.app/3rdparty/v1).
class SmsGateway
{
    public function send(string $phone, string $text): void
    {
        $config = config('services.sms_gateway');
        if (blank($config['url']) || blank($config['username']) || blank($config['password'])) {
            throw new RuntimeException('SMS gateway is not configured');
        }

        try {
            Http::timeout($config['timeout'])
                ->withBasicAuth($config['username'], $config['password'])
                ->acceptJson()
                ->post(rtrim($config['url'], '/').'/messages', [
                    'textMessage' => ['text' => $text],
                    'phoneNumbers' => [$phone],
                ])
                ->throw();
        } catch (Throwable $e) {
            // No phone number or response body in the message: logs must not collect personal data.
            $status = $e->getCode() ? " (HTTP {$e->getCode()})" : '';

            throw new RuntimeException('SMS gateway request failed'.$status);
        }
    }
}
