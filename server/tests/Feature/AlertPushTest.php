<?php

namespace Tests\Feature;

use App\Jobs\SendAlertPush;
use App\Models\Device;
use App\Models\HazardAlert;
use App\Models\Region;
use App\Services\Hazard\AlertTargeting;
use App\Services\Push\FcmPush;
use App\Services\Push\InvalidPushToken;
use App\Services\Push\PushChannel;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use Tests\TestCase;

class AlertPushTest extends TestCase
{
    use RefreshDatabase;

    private function device(string $hash, float $lat, float $lng, ?string $fcm = 'tok'): Device
    {
        return Device::create(['token_hash' => $hash, 'fcm_token' => $fcm, 'latitude' => $lat, 'longitude' => $lng,
            'consent_alerts_at' => now(), 'policy_version' => 'v']);
    }

    private function quake(int $tier, float $lat = -7.5, float $lng = 110.3): HazardAlert
    {
        return HazardAlert::create(['kind' => 'earthquake', 'external_id' => uniqid(), 'source' => 'BMKG', 'tier' => $tier,
            'title' => 'Gempa M5', 'latitude' => $lat, 'longitude' => $lng, 'published_at' => now()]);
    }

    public function test_new_alert_and_tier_increase_queue_a_push(): void
    {
        Queue::fake();
        $alert = $this->quake(1);
        $alert->update(['title' => 'x']);   // no tier change
        $alert->update(['tier' => 3]);      // raised
        HazardAlert::create(['kind' => 'volcano', 'external_id' => 'M:1:d', 'source' => 'MAGMA', 'title' => 'Turun', 'published_at' => now()]);

        Queue::assertPushed(SendAlertPush::class, 2);
    }

    public function test_push_reaches_nearby_devices_and_drops_dead_tokens(): void
    {
        $sent = [];
        $this->app->instance(PushChannel::class, new class($sent) implements PushChannel
        {
            public function __construct(private array &$sent) {}

            public function send(string $token, array $data): void
            {
                if ($token === 'dead') {
                    throw new InvalidPushToken('gone');
                }
                $this->sent[] = [$token, $data];
            }
        });
        $this->device('near', -7.6, 110.3);           // ~11 km
        $this->device('far', -6.2, 106.8);            // Jakarta
        $this->device('dead', -7.5, 110.31, 'dead');
        $this->device('notoken', -7.5, 110.3, null);

        Queue::fake();
        $alert = $this->quake(2);
        (new SendAlertPush($alert->id))->handle(app(AlertTargeting::class), app(PushChannel::class));

        $this->assertCount(1, $sent);
        $this->assertSame('2', $sent[0][1]['tier']);
        $this->assertSame('Gempa M5', $sent[0][1]['title']);
        $this->assertNull(Device::firstWhere('token_hash', 'dead'));
    }

    public function test_volcano_alert_reaches_devices_in_threatened_region(): void
    {
        Region::create(['slug' => 'r', 'name' => 'Kabupaten R', 'province' => 'P', 'volcanoes' => ['Merapi'],
            'boundary' => ['type' => 'Polygon', 'coordinates' => [[[110, -8], [111, -8], [111, -7], [110, -7], [110, -8]]]]]);
        $this->device('in', -7.5, 110.5);
        $this->device('out', -6.0, 110.5);
        Queue::fake();
        $alert = HazardAlert::create(['kind' => 'volcano', 'external_id' => 'Merapi:3:2026-01-01', 'source' => 'MAGMA', 'tier' => 2,
            'title' => 'Merapi Level III', 'published_at' => now()]);

        $this->assertSame(['in'], app(AlertTargeting::class)->recipients($alert)->pluck('token_hash')->all());
        $this->getJson('/api/alerts?region=r')->assertJsonPath('alerts.0.for_you', true)->assertJsonMissingPath('alerts.0.external_id');
        $this->getJson('/api/alerts?lat=-6&lng=110.5')->assertJsonPath('alerts.0.for_you', false);
        $this->getJson('/api/alerts?region=nope')->assertUnprocessable();
    }

    public function test_fcm_signs_jwt_sends_data_message_and_detects_unregistered(): void
    {
        // Minimal config so key generation also works where PHP has no default openssl.cnf (XAMPP on Windows).
        $cnf = tempnam(sys_get_temp_dir(), 'cnf');
        file_put_contents($cnf, "[req]\ndistinguished_name=dn\n[dn]\n");
        $key = openssl_pkey_new(['private_key_bits' => 2048, 'config' => $cnf]);
        openssl_pkey_export($key, $pem, null, ['config' => $cnf]);
        unlink($cnf);
        $path = tempnam(sys_get_temp_dir(), 'fcm');
        file_put_contents($path, json_encode(['client_email' => 'svc@x.iam', 'private_key' => $pem, 'token_uri' => 'https://oauth.test/token']));
        config(['services.fcm.project_id' => 'proj', 'services.fcm.credentials' => $path]);

        Http::fake([
            'oauth.test/*' => Http::response(['access_token' => 'at', 'expires_in' => 3600]),
            'fcm.googleapis.com/*' => Http::sequence()
                ->push(['name' => 'ok'])
                ->push(['error' => ['status' => 'NOT_FOUND', 'details' => [['errorCode' => 'UNREGISTERED']]]], 404),
        ]);

        $fcm = new FcmPush;
        $fcm->send('device-token', ['tier' => '3']);
        try {
            $fcm->send('device-token', ['tier' => '3']);
            $this->fail('expected InvalidPushToken');
        } catch (InvalidPushToken) {
        }
        unlink($path);

        Http::assertSent(fn (Request $r) => $r->url() === 'https://oauth.test/token' && count(explode('.', $r['assertion'])) === 3);
        Http::assertSent(fn (Request $r) => str_contains($r->url(), 'projects/proj/messages:send')
            && $r->hasHeader('Authorization', 'Bearer at')
            && $r['message']['data'] === ['tier' => '3'] && $r['message']['android']['priority'] === 'HIGH');
        Http::assertSentCount(3); // token fetched once, then cached
    }
}
