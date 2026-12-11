<?php

namespace App\Services\Push;

// Swappable push transport (keputusan "Notifikasi push"): FCM now; the app also polls as a fallback.
interface PushChannel
{
    /**
     * @param  array<string, string>  $data
     *
     * @throws InvalidPushToken when the provider says the token is no longer valid
     * @throws \RuntimeException on any other delivery failure
     */
    public function send(string $token, array $data): void;
}
