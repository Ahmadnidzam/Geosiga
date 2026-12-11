<?php

namespace App\Services\Citizen;

use App\Models\Device;
use App\Models\PhoneVerification;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Validation\ValidationException;

// Phone OTP (BE-13): 6 digits, short-lived, hashed, limited attempts and resends.
class PhoneVerifier
{
    public function __construct(private SmsGateway $sms) {}

    /** Indonesian mobile numbers to E.164 (+628...); null when not a valid mobile number. */
    public static function normalize(string $phone): ?string
    {
        $digits = preg_replace('/[\s\-().]/', '', $phone);
        $digits = preg_replace('/^(\+62|62|0)/', '+62', $digits, 1);

        return preg_match('/^\+628\d{7,11}$/', $digits) ? $digits : null;
    }

    public function start(Device $device, string $name, string $phone): void
    {
        $normalized = self::normalize($phone) ?? throw ValidationException::withMessages(['phone' => 'Nomor HP tidak valid.']);
        $config = config('geosiga.otp');

        // Limits stop the endpoint from being used to flood someone else's phone with SMS.
        foreach (['otp:phone:'.hash('sha256', $normalized) => $config['per_phone_per_hour'], "otp:device:{$device->id}" => $config['per_device_per_hour']] as $key => $max) {
            if (RateLimiter::tooManyAttempts($key, $max)) {
                throw ValidationException::withMessages(['phone' => 'Terlalu sering meminta kode. Coba lagi dalam '.ceil(RateLimiter::availableIn($key) / 60).' menit.']);
            }
        }

        $code = (string) random_int(100000, 999999);
        PhoneVerification::where('device_id', $device->id)->delete();
        PhoneVerification::create([
            'device_id' => $device->id,
            'name' => $name,
            'phone' => $normalized,
            'code_hash' => $this->hash($device, $code),
            'expires_at' => now()->addMinutes($config['ttl_minutes']),
        ]);

        $this->sms->send($normalized, "Kode verifikasi GEOSIGA: {$code}. Berlaku {$config['ttl_minutes']} menit. Jangan berikan kode ini kepada siapa pun.");

        foreach (['otp:phone:'.hash('sha256', $normalized), "otp:device:{$device->id}"] as $key) {
            RateLimiter::hit($key, 3600);
        }
    }

    public function verify(Device $device, string $code): void
    {
        $pending = PhoneVerification::where('device_id', $device->id)->where('expires_at', '>', now())->latest('id')->first();
        if ($pending === null) {
            throw ValidationException::withMessages(['code' => 'Kode tidak berlaku. Minta kode baru.']);
        }
        if ($pending->attempts >= config('geosiga.otp.max_attempts')) {
            $pending->delete();

            throw ValidationException::withMessages(['code' => 'Terlalu banyak percobaan. Minta kode baru.']);
        }

        if (! hash_equals($pending->code_hash, $this->hash($device, $code))) {
            $pending->increment('attempts');

            throw ValidationException::withMessages(['code' => 'Kode salah.']);
        }

        $device->update(['name' => $pending->name, 'phone' => $pending->phone, 'phone_verified_at' => now()]);
        $pending->delete();
    }

    private function hash(Device $device, string $code): string
    {
        return hash_hmac('sha256', $device->id.':'.$code, config('app.key'));
    }
}
