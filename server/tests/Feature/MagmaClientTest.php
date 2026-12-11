<?php

namespace Tests\Feature;

use App\Services\Magma\MagmaClient;
use App\Services\Magma\MagmaException;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

// All responses below are synthetic test data, not copies of real MAGMA output.
class MagmaClientTest extends TestCase
{
    private const BASE = 'https://magma.test/data';

    protected function setUp(): void
    {
        parent::setUp();

        config([
            'magma.base_url' => self::BASE,
            'magma.app_id' => 'fake-app-id',
            'magma.secret_key' => 'fake-secret-key',
        ]);
    }

    private function fakeLogin(): array
    {
        return [self::BASE.'/api/login/stakeholder*' => Http::response([
            'token' => 'fake-token',
            'type' => 'Bearer',
            'expired_at' => now()->addDay()->toIso8601String(),
        ])];
    }

    private function loginCount(): int
    {
        return Http::recorded(fn (Request $r) => str_contains($r->url(), 'login'))->count();
    }

    public function test_logs_in_once_and_reuses_token(): void
    {
        Http::fake($this->fakeLogin() + [
            self::BASE.'/api/v2/volcano/var/TST' => Http::response(['data' => [['url' => 'x']]]),
        ]);

        $client = app(MagmaClient::class);
        $this->assertSame([['url' => 'x']], $client->get('api/v2/volcano/var/TST')['data']);
        $client->get('/api/v2/volcano/var/TST');

        $this->assertSame(1, $this->loginCount());
        Http::assertSent(fn (Request $r) => str_contains($r->url(), 'var/TST')
            && $r->hasHeader('Authorization', 'Bearer fake-token'));
    }

    public function test_token_is_encrypted_in_cache(): void
    {
        Http::fake($this->fakeLogin() + [self::BASE.'/*' => Http::response([])]);

        app(MagmaClient::class)->get('api/x');

        $this->assertStringNotContainsString('fake-token', Cache::get('magma:token'));
    }

    public function test_no_second_login_within_the_hour(): void
    {
        Http::fake($this->fakeLogin() + [self::BASE.'/*' => Http::response([], 401)]);

        try {
            app(MagmaClient::class)->get('api/x');
            $this->fail('Expected MagmaException');
        } catch (MagmaException $e) {
            $this->assertGreaterThan(3500, $e->retryAfter);
        }

        $this->assertSame(1, $this->loginCount());
    }

    public function test_clearing_the_app_cache_does_not_reopen_the_login_slot(): void
    {
        config(['cache.stores.magma_test' => ['driver' => 'array'], 'magma.cache_store' => 'magma_test']);
        Http::fake($this->fakeLogin() + [self::BASE.'/*' => Http::response([])]);
        $client = app(MagmaClient::class);

        $client->get('api/x');
        Cache::flush(); // what `php artisan cache:clear` does to the default store
        $client->get('api/x');

        $this->assertSame(1, $this->loginCount());
    }

    public function test_per_minute_quota_is_enforced_locally(): void
    {
        config(['magma.limits.per_minute' => 2]);
        Http::fake($this->fakeLogin() + [self::BASE.'/*' => Http::response([])]);
        $client = app(MagmaClient::class);

        $client->get('api/x'); // login + request = 2

        $this->expectExceptionMessage('per-minute quota');
        $client->get('api/x');
    }

    public function test_429_blocks_further_requests_until_retry_after(): void
    {
        Http::fake($this->fakeLogin() + [self::BASE.'/*' => Http::response([], 429, ['Retry-After' => '120'])]);
        $client = app(MagmaClient::class);

        try {
            $client->get('api/x');
            $this->fail('Expected MagmaException');
        } catch (MagmaException $e) {
            $this->assertSame(120, $e->retryAfter);
        }

        $sent = Http::recorded()->count();
        $this->expectException(MagmaException::class);
        try {
            $client->get('api/x');
        } finally {
            $this->assertSame($sent, Http::recorded()->count());
        }
    }

    public function test_daily_quota_is_enforced_locally(): void
    {
        config(['magma.limits.per_day' => 2]);
        Http::fake($this->fakeLogin() + [self::BASE.'/*' => Http::response([])]);
        $client = app(MagmaClient::class);

        $client->get('api/x'); // login + request = 2

        $this->expectExceptionMessage('daily quota');
        $client->get('api/x');
    }

    public function test_login_failure_does_not_leak_credentials(): void
    {
        Http::fake(fn () => throw new ConnectionException(
            'cURL error 28: timed out for '.self::BASE.'/api/login/stakeholder?app_id=fake-app-id&secret_key=fake-secret-key'
        ));

        try {
            app(MagmaClient::class)->get('api/x');
            $this->fail('Expected MagmaException');
        } catch (MagmaException $e) {
            $this->assertNull($e->getPrevious());
            $this->assertStringContainsString('(cURL 28)', $e->getMessage());
            $this->assertStringNotContainsString('fake-secret-key', $e->getMessage());
            $this->assertStringNotContainsString('fake-app-id', $e->getMessage());
        }
    }
}
