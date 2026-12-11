<?php

namespace App\Services\Magma;

use Illuminate\Http\Client\PendingRequest;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\RateLimiter;
use Throwable;

// The only gateway to the MAGMA API. Server-side only (Technical Provisions 2-3):
// one login per hour at most, token reused from cache, local quotas, Retry-After honoured.
class MagmaClient
{
    private const TOKEN_KEY = 'magma:token';

    private const LOGIN_KEY = 'magma:login-at';

    private const BLOCKED_KEY = 'magma:blocked-until';

    private const MINUTE_KEY = 'magma:minute';

    /**
     * GET a documented MAGMA endpoint and return the decoded JSON body.
     *
     * @throws MagmaException
     */
    public function get(string $path, array $query = []): array
    {
        $response = $this->send($path, $query);

        if ($response->status() === 401) {
            // Token rejected: drop it; token() only logs in again if the hourly slot is free.
            Cache::forget(self::TOKEN_KEY);
            $response = $this->send($path, $query);
        }

        if ($response->status() === 429) {
            // Only delta-seconds is handled; an HTTP-date falls back to 60 s.
            $wait = max(1, (int) $response->header('Retry-After') ?: 60);
            Cache::put(self::BLOCKED_KEY, time() + $wait, $wait);

            throw new MagmaException("MAGMA rate limit reached; retry after {$wait}s", $wait);
        }

        if (! $response->successful()) {
            throw new MagmaException("MAGMA request failed: HTTP {$response->status()} on {$path}");
        }

        $json = $response->json();
        if (! is_array($json)) {
            throw new MagmaException("MAGMA returned a non-JSON body on {$path}");
        }

        return $json;
    }

    private function send(string $path, array $query): Response
    {
        $token = $this->token();
        $this->consumeQuota();

        try {
            return $this->http()->withToken($token)->get(ltrim($path, '/'), $query);
        } catch (Throwable $e) {
            throw new MagmaException("MAGMA unreachable on {$path}".self::curlCode($e));
        }
    }

    private function token(): string
    {
        $cached = Cache::get(self::TOKEN_KEY);
        if (is_string($cached)) {
            return Crypt::decryptString($cached);
        }

        // Reserve the hourly login slot before trying, so failed attempts count too (3.2).
        if (! Cache::add(self::LOGIN_KEY, time(), 3600)) {
            $wait = max(1, 3600 - (time() - (int) Cache::get(self::LOGIN_KEY)));

            throw new MagmaException("MAGMA token unavailable; next login allowed in {$wait}s", $wait);
        }

        $this->consumeQuota();

        try {
            $response = $this->http()
                ->withQueryParameters([
                    'app_id' => config('magma.app_id'),
                    'secret_key' => config('magma.secret_key'),
                ])
                ->post('api/login/stakeholder');
        } catch (Throwable $e) {
            // The original exception is dropped on purpose: its message holds the URL with credentials.
            throw new MagmaException('MAGMA login failed: connection error'.self::curlCode($e));
        }

        $token = $response->json('token');
        if (! $response->successful() || ! is_string($token) || $token === '') {
            throw new MagmaException("MAGMA login rejected: HTTP {$response->status()}");
        }

        $expiresAt = rescue(fn () => Carbon::parse($response->json('expired_at')), now()->addDay(), false);
        Cache::put(self::TOKEN_KEY, Crypt::encryptString($token), $expiresAt);

        return $token;
    }

    private function consumeQuota(): void
    {
        $blockedUntil = (int) Cache::get(self::BLOCKED_KEY);
        if ($blockedUntil > time()) {
            throw new MagmaException('MAGMA rate limit active', $blockedUntil - time());
        }

        $limits = config('magma.limits');

        // shortcut: fixed 60 s window, could burst across a window edge; real polling stays far below the limit.
        if (! RateLimiter::attempt(self::MINUTE_KEY, $limits['per_minute'], fn () => true, 60)) {
            throw new MagmaException('Local MAGMA per-minute quota reached', RateLimiter::availableIn(self::MINUTE_KEY));
        }

        // The official daily quota resets at 07:00 WIB.
        $dayKey = 'magma:day:'.now('Asia/Jakarta')->subHours(7)->toDateString();
        Cache::add($dayKey, 0, now()->addDays(2));
        if (Cache::increment($dayKey) > $limits['per_day']) {
            throw new MagmaException('Local MAGMA daily quota reached');
        }
    }

    /** Only the numeric cURL error code (e.g. 28 = timeout) is kept; the rest of the message may contain the URL. */
    private static function curlCode(Throwable $e): string
    {
        return preg_match('/cURL error (\d+)/', $e->getMessage(), $m) ? " (cURL {$m[1]})" : ' ('.class_basename($e).')';
    }

    private function http(): PendingRequest
    {
        return Http::baseUrl(config('magma.base_url'))
            ->timeout(config('magma.timeout'))
            ->acceptJson();
    }
}
