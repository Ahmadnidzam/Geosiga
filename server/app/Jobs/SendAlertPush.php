<?php

namespace App\Jobs;

use App\Models\Device;
use App\Models\HazardAlert;
use App\Services\Hazard\AlertTargeting;
use App\Services\Push\InvalidPushToken;
use App\Services\Push\PushChannel;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\Log;
use RuntimeException;

// Push one alert to every device it concerns (MB-04). Status text is passed verbatim.
class SendAlertPush implements ShouldQueue
{
    use Queueable;

    public function __construct(public int $alertId) {}

    public function handle(AlertTargeting $targeting, PushChannel $push): void
    {
        $alert = HazardAlert::find($this->alertId);
        if ($alert === null || $alert->tier === null) {
            return;
        }

        $data = array_map('strval', array_filter([
            'alert_id' => $alert->id,
            'kind' => $alert->kind,
            'tier' => $alert->tier,
            'title' => $alert->title,
            'official_level' => $alert->official_level,
            'area' => $alert->area,
            'source' => $alert->source,
            'published_at' => $alert->published_at->toIso8601String(),
        ], fn ($v) => $v !== null));

        $failed = 0;
        foreach ($targeting->recipients($alert) as $device) {
            try {
                $push->send($device->fcm_token, $data);
            } catch (InvalidPushToken) {
                // Decision "Data pribadi warga": data is deleted when the push provider drops the token.
                Device::whereKey($device->id)->delete();
            } catch (RuntimeException $e) {
                $failed++;
                Log::warning('Alert push failed', ['alert' => $alert->id, 'error' => $e->getMessage()]);
            }
        }
        if ($failed > 0) {
            Log::warning('Alert push incomplete', ['alert' => $alert->id, 'failed' => $failed]);
        }
    }
}
