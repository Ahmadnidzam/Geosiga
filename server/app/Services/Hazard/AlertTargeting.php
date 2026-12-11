<?php

namespace App\Services\Hazard;

use App\Models\Device;
use App\Models\HazardAlert;
use App\Models\Region;
use Illuminate\Support\Collection;

// Who should be warned about an alert (BE-12, MB-04): devices inside a region the alert
// concerns, or within the configured radius of a point event.
class AlertTargeting
{
    public function concernsPoint(HazardAlert $alert, float $lat, float $lng, ?Collection $regions = null): bool
    {
        $radius = config('geosiga.alert_radius_km.'.$alert->kind);
        if ($radius && $alert->latitude !== null && self::distanceKm($lat, $lng, $alert->latitude, $alert->longitude) <= $radius) {
            return true;
        }

        return ($regions ?? Region::all())->contains(fn (Region $r) => $r->contains($lat, $lng) && $r->concerns($alert));
    }

    /** @return Collection<int, Device> devices with a push token that should receive the alert */
    public function recipients(HazardAlert $alert): Collection
    {
        $regions = Region::all();

        return Device::whereNotNull('fcm_token')->whereNotNull('latitude')->get()
            ->filter(fn (Device $d) => $this->concernsPoint($alert, $d->latitude, $d->longitude, $regions))->values();
    }

    public static function distanceKm(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);
        $a = sin($dLat / 2) ** 2 + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLng / 2) ** 2;

        return 6371 * 2 * asin(min(1, sqrt($a)));
    }
}
