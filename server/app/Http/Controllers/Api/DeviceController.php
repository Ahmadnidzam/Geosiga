<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ConsentRecord;
use App\Models\Device;
use App\Models\HelpRequest;
use App\Services\Citizen\PhoneVerifier;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use RuntimeException;

// Citizen device data (BE-12). No accounts: consent issues a device token (UU PDP Pasal 20-25).
class DeviceController extends Controller
{
    public function register(Request $request): JsonResponse
    {
        $data = $request->validate([
            'consent_alerts' => ['accepted'],
            'adult_confirmed' => ['accepted'],
            'consent_pemda' => ['required', 'boolean'],
            // Pemda consent stays optional; when given, a name comes with it (MB-16).
            'name' => ['nullable', 'required_if_accepted:consent_pemda', 'string', 'max:100'],
            'policy_version' => ['required', 'string', 'in:'.config('geosiga.privacy_policy_version')],
            'fcm_token' => ['nullable', 'string', 'max:4096'],
            'latitude' => ['nullable', 'required_with:longitude', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'required_with:latitude', 'numeric', 'between:-180,180'],
        ]);

        $token = Str::random(64);
        DB::transaction(function () use ($data, $token) {
            $device = Device::create([
                'token_hash' => Device::hashToken($token),
                'name' => $data['consent_pemda'] ? trim($data['name']) : null,
                'fcm_token' => $data['fcm_token'] ?? null,
                'latitude' => $data['latitude'] ?? null,
                'longitude' => $data['longitude'] ?? null,
                'location_at' => isset($data['latitude']) ? now() : null,
                'consent_alerts_at' => now(),
                'consent_pemda_at' => $data['consent_pemda'] ? now() : null,
                'policy_version' => $data['policy_version'],
            ]);
            $this->recordConsent($device, 'alerts', true);
            $this->recordConsent($device, 'pemda', (bool) $data['consent_pemda']);
        });

        // The token is shown once; the app keeps it on the device.
        return response()->json(['device_token' => $token], 201);
    }

    public function update(Request $request): JsonResponse
    {
        $device = $this->device($request);
        $data = $request->validate([
            'fcm_token' => ['sometimes', 'nullable', 'string', 'max:4096'],
            'latitude' => ['sometimes', 'required_with:longitude', 'numeric', 'between:-90,90'],
            'longitude' => ['sometimes', 'required_with:latitude', 'numeric', 'between:-180,180'],
            'consent_pemda' => ['sometimes', 'boolean'],
            'name' => ['sometimes', 'string', 'max:100'],
        ]);
        $pemda = $data['consent_pemda'] ?? ($device->consent_pemda_at !== null);
        if ($pemda && ! isset($data['name']) && $device->name === null) {
            throw ValidationException::withMessages(['name' => 'Isi nama untuk berbagi data ke pemda.']);
        }

        if (array_key_exists('fcm_token', $data)) {
            $device->fcm_token = $data['fcm_token'];
        }
        if (isset($data['latitude'])) {
            $device->fill(['latitude' => $data['latitude'], 'longitude' => $data['longitude'], 'location_at' => now()]);
        }
        if (array_key_exists('consent_pemda', $data) && $data['consent_pemda'] !== ($device->consent_pemda_at !== null)) {
            $this->recordConsent($device, 'pemda', $data['consent_pemda']);
            $device->consent_pemda_at = $data['consent_pemda'] ? now() : null;
            if (! $data['consent_pemda']) {
                // Withdrawing pemda consent deletes the identity shared for that purpose (Pasal 9).
                $device->fill(['name' => null, 'phone' => null, 'phone_verified_at' => null]);
            }
        }
        if ($pemda && isset($data['name'])) {
            $device->name = trim($data['name']);
        }
        $device->save();

        return response()->json($this->summary($device));
    }

    public function startPhone(Request $request, PhoneVerifier $verifier): JsonResponse
    {
        $device = $this->device($request);
        abort_if($device->consent_pemda_at === null, 403, 'Persetujuan berbagi data dengan pemda belum diberikan.');
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:100'],
            'phone' => ['required', 'string', 'max:20'],
        ]);

        try {
            $verifier->start($device, $data['name'] ?? (string) $device->name, $data['phone']);
        } catch (RuntimeException $e) {
            report($e);

            return response()->json(['message' => 'Kode verifikasi belum bisa dikirim. Coba lagi nanti.'], 503);
        }

        return response()->json(['message' => 'Kode verifikasi dikirim lewat SMS.']);
    }

    public function verifyPhone(Request $request, PhoneVerifier $verifier): JsonResponse
    {
        $device = $this->device($request);
        $data = $request->validate(['code' => ['required', 'digits:6']]);
        $verifier->verify($device, $data['code']);

        return response()->json($this->summary($device->refresh()));
    }

    public function help(Request $request): JsonResponse
    {
        $device = $this->device($request);
        $data = $request->validate([
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
        ]);

        // One open request per device; pressing again only refreshes its location.
        $help = HelpRequest::updateOrCreate(
            ['device_id' => $device->id, 'resolved_at' => null],
            ['latitude' => $data['latitude'], 'longitude' => $data['longitude']],
        );

        return response()->json([
            'id' => $help->id,
            'message' => 'Permintaan bantuan tercatat. Bantuan tidak dijamin dan GEOSIGA bukan kanal resmi: segera hubungi 112 atau BPBD setempat.',
        ], 201);
    }

    /** Withdraw all consent and delete the device's personal data (Pasal 9). */
    public function destroy(Request $request): Response
    {
        $device = $this->device($request);
        DB::transaction(function () use ($device) {
            $this->recordConsent($device, 'alerts', false);
            if ($device->consent_pemda_at !== null) {
                $this->recordConsent($device, 'pemda', false);
            }
            $device->delete(); // cascades to verifications and help requests; consent records keep no identity
        });

        return response()->noContent();
    }

    private function device(Request $request): Device
    {
        return $request->attributes->get('device');
    }

    private function recordConsent(Device $device, string $purpose, bool $granted): void
    {
        ConsentRecord::create([
            'device_id' => $device->id,
            'purpose' => $purpose,
            'granted' => $granted,
            'policy_version' => config('geosiga.privacy_policy_version'),
        ]);
    }

    private function summary(Device $device): array
    {
        return [
            'consent_pemda' => $device->consent_pemda_at !== null,
            'phone_verified' => $device->phone_verified_at !== null,
            'location_at' => $device->location_at?->toIso8601String(),
        ];
    }
}
