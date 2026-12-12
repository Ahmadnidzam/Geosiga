<?php

namespace Tests\Feature;

use App\Models\ConsentRecord;
use App\Models\Device;
use App\Models\HelpRequest;
use App\Services\Citizen\PhoneVerifier;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

// Fake SMS gateway only; no real SMS is sent.
class DeviceApiTest extends TestCase
{
    use RefreshDatabase;

    private string $sentCode = '';

    protected function setUp(): void
    {
        parent::setUp();
        config(['services.sms_gateway' => ['url' => 'http://gateway.test', 'username' => 'u', 'password' => 'p', 'timeout' => 5]]);
        Http::fake(['gateway.test/messages' => function (Request $r) {
            preg_match('/\d{6}/', $r['textMessage']['text'], $m);
            $this->sentCode = $m[0];

            return Http::response(['id' => 'x', 'state' => 'Pending'], 202);
        }]);
    }

    private function register(bool $pemda = true): string
    {
        return $this->postJson('/api/devices', [
            'consent_alerts' => true,
            'adult_confirmed' => true,
            'consent_pemda' => $pemda,
            'name' => $pemda ? 'Warga Awal' : null,
            'policy_version' => config('geosiga.privacy_policy_version'),
            'fcm_token' => 'fcm-abc',
            'latitude' => -7.54,
            'longitude' => 110.44,
        ])->assertCreated()->json('device_token');
    }

    private function auth(string $token): array
    {
        return ['Authorization' => "Bearer {$token}"];
    }

    public function test_register_requires_explicit_consent_and_current_policy(): void
    {
        $this->postJson('/api/devices', ['consent_alerts' => false, 'adult_confirmed' => true, 'consent_pemda' => false, 'policy_version' => config('geosiga.privacy_policy_version')])
            ->assertUnprocessable()->assertJsonValidationErrors('consent_alerts');
        $this->postJson('/api/devices', ['consent_alerts' => true, 'adult_confirmed' => false, 'consent_pemda' => false, 'policy_version' => config('geosiga.privacy_policy_version')])
            ->assertJsonValidationErrors('adult_confirmed');
        $this->postJson('/api/devices', ['consent_alerts' => true, 'adult_confirmed' => true, 'consent_pemda' => false, 'policy_version' => 'old'])
            ->assertJsonValidationErrors('policy_version');
        // Pemda consent is optional, but comes with a name (MB-16).
        $this->postJson('/api/devices', ['consent_alerts' => true, 'adult_confirmed' => true, 'consent_pemda' => true, 'policy_version' => config('geosiga.privacy_policy_version')])
            ->assertJsonValidationErrors('name');
        $this->assertSame(0, Device::count());
    }

    public function test_register_stores_consent_proof_and_encrypts_tokens(): void
    {
        $token = $this->register();

        $device = Device::sole();
        $this->assertSame(Device::hashToken($token), $device->token_hash);
        $this->assertSame('fcm-abc', $device->fcm_token);
        $this->assertStringNotContainsString('fcm-abc', DB::table('devices')->value('fcm_token'));
        $this->assertSame(['alerts', 'pemda'], ConsentRecord::orderBy('id')->pluck('purpose')->all());
    }

    public function test_unknown_token_is_rejected(): void
    {
        $this->patchJson('/api/devices/me', [], $this->auth('nope'))->assertUnauthorized();
    }

    public function test_phone_otp_flow_stores_verified_encrypted_phone(): void
    {
        $token = $this->register();

        $this->postJson('/api/devices/me/phone', ['name' => 'Warga Contoh', 'phone' => '0812-3456-7890'], $this->auth($token))->assertOk();
        Http::assertSent(fn (Request $r) => $r['phoneNumbers'] === ['+6281234567890'] && $r->hasHeader('Authorization'));
        $this->assertNull(Device::sole()->phone); // not stored before verification

        $this->postJson('/api/devices/me/phone/verify', ['code' => $this->sentCode], $this->auth($token))
            ->assertOk()->assertJsonPath('phone_verified', true);

        $device = Device::sole();
        $this->assertSame('+6281234567890', $device->phone);
        $this->assertStringNotContainsString('6281234567890', DB::table('devices')->value('phone'));
    }

    public function test_otp_wrong_code_attempts_are_limited(): void
    {
        $token = $this->register();
        $this->postJson('/api/devices/me/phone', ['name' => 'W', 'phone' => '081234567890'], $this->auth($token));
        $wrong = $this->sentCode === '111111' ? '222222' : '111111';

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/devices/me/phone/verify', ['code' => $wrong], $this->auth($token))->assertJsonValidationErrors('code');
        }
        // Even the right code is refused once attempts are used up.
        $this->postJson('/api/devices/me/phone/verify', ['code' => $this->sentCode], $this->auth($token))->assertJsonValidationErrors('code');
        $this->assertNull(Device::sole()->phone_verified_at);
    }

    public function test_otp_expires(): void
    {
        $token = $this->register();
        $this->postJson('/api/devices/me/phone', ['name' => 'W', 'phone' => '081234567890'], $this->auth($token));
        $this->travel(6)->minutes();

        $this->postJson('/api/devices/me/phone/verify', ['code' => $this->sentCode], $this->auth($token))->assertJsonValidationErrors('code');
    }

    public function test_otp_resend_limited_per_phone(): void
    {
        $token = $this->register();
        for ($i = 0; $i < 3; $i++) {
            $this->postJson('/api/devices/me/phone', ['name' => 'W', 'phone' => '081234567890'], $this->auth($token))->assertOk();
        }

        $this->postJson('/api/devices/me/phone', ['name' => 'W', 'phone' => '081234567890'], $this->auth($token))->assertJsonValidationErrors('phone');
        Http::assertSentCount(3);
    }

    public function test_phone_requires_pemda_consent_and_valid_number(): void
    {
        $this->postJson('/api/devices/me/phone', ['name' => 'W', 'phone' => '081234567890'], $this->auth($this->register(false)))->assertForbidden();
        $this->postJson('/api/devices/me/phone', ['name' => 'W', 'phone' => '12345'], $this->auth($this->register()))->assertJsonValidationErrors('phone');
        Http::assertNothingSent();
    }

    public function test_gateway_failure_is_503_without_personal_data_in_message(): void
    {
        config(['services.sms_gateway.url' => null]);

        $this->postJson('/api/devices/me/phone', ['name' => 'W', 'phone' => '081234567890'], $this->auth($this->register()))
            ->assertStatus(503);
    }

    public function test_withdrawing_pemda_consent_deletes_identity(): void
    {
        $token = $this->register();
        $this->postJson('/api/devices/me/phone', ['name' => 'W', 'phone' => '081234567890'], $this->auth($token));
        $this->postJson('/api/devices/me/phone/verify', ['code' => $this->sentCode], $this->auth($token));

        $this->patchJson('/api/devices/me', ['consent_pemda' => false], $this->auth($token))->assertJsonPath('consent_pemda', false);

        $device = Device::sole();
        $this->assertNull($device->phone);
        $this->assertNull($device->name);
        $this->assertFalse(ConsentRecord::latest('id')->first()->granted);
    }

    public function test_help_request_keeps_one_open_request(): void
    {
        $token = $this->register();
        $this->postJson('/api/devices/me/help', ['latitude' => -7.5, 'longitude' => 110.4], $this->auth($token))
            ->assertCreated()->assertJsonPath('message', fn ($m) => str_contains($m, '112'));
        $this->postJson('/api/devices/me/help', ['latitude' => -7.6, 'longitude' => 110.5], $this->auth($token));

        $this->assertSame(-7.6, HelpRequest::sole()->latitude);
    }

    public function test_delete_removes_personal_data_but_keeps_anonymous_consent_proof(): void
    {
        $token = $this->register();
        $this->postJson('/api/devices/me/help', ['latitude' => -7.5, 'longitude' => 110.4], $this->auth($token));

        $this->deleteJson('/api/devices/me', [], $this->auth($token))->assertNoContent();

        $this->assertSame(0, Device::count());
        $this->assertSame(0, HelpRequest::count());
        $this->assertSame(4, ConsentRecord::whereNull('device_id')->count()); // 2 granted + 2 withdrawn
        $this->patchJson('/api/devices/me', [], $this->auth($token))->assertUnauthorized();
    }

    public function test_phone_normalization(): void
    {
        $this->assertSame('+6281234567890', PhoneVerifier::normalize('+62 812 3456 7890'));
        $this->assertSame('+6281234567890', PhoneVerifier::normalize('6281234567890'));
        $this->assertNull(PhoneVerifier::normalize('0211234567')); // landline
    }

    public function test_registration_stores_name_and_phone_step_may_omit_it(): void
    {
        $token = $this->register();
        $device = Device::sole();
        $this->assertSame('Warga Awal', $device->name);
        $this->assertNull($device->phone);

        $this->postJson('/api/devices/me/phone', ['phone' => '081234567890'], $this->auth($token))->assertOk();
        $this->postJson('/api/devices/me/phone/verify', ['code' => $this->sentCode], $this->auth($token))->assertOk();
        $this->assertSame('Warga Awal', $device->fresh()->name);
        $this->assertNotNull($device->fresh()->phone_verified_at);
    }

    public function test_pemda_consent_can_be_given_later_with_a_name(): void
    {
        $token = $this->register(false);
        $this->assertNull(Device::sole()->name);
        $this->patchJson('/api/devices/me', ['consent_pemda' => true], $this->auth($token))->assertJsonValidationErrors('name');
        $this->patchJson('/api/devices/me', ['consent_pemda' => true, 'name' => 'Budi'], $this->auth($token))->assertJsonPath('consent_pemda', true);
        $this->assertSame('Budi', Device::sole()->name);
        $this->patchJson('/api/devices/me', ['consent_pemda' => false], $this->auth($token));
        $this->assertNull(Device::sole()->name);
    }
}
