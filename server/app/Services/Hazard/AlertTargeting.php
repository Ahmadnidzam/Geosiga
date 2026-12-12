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
        $at = $alert->point();
        if ($radius && $at !== null && self::distanceKm($lat, $lng, ...$at) <= $radius) {
            return true;
        }
        // BMKG publishes the exact districts as polygons; only older rows fall back to the province name.
        if ($alert->polygons() !== []) {
            return collect($alert->polygons())->contains(fn (array $ring) => self::inRing($ring, $lat, $lng));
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

    /** @param list<array{float, float}> $ring [lat, lng] points */
    private static function inRing(array $ring, float $lat, float $lng): bool
    {
        $inside = false;
        for ($i = 0, $j = count($ring) - 1; $i < count($ring); $j = $i++) {
            [$yi, $xi] = $ring[$i];
            [$yj, $xj] = $ring[$j];
            if (($yi > $lat) !== ($yj > $lat) && $lng < ($xj - $xi) * ($lat - $yi) / ($yj - $yi) + $xi) {
                $inside = ! $inside;
            }
        }

        return $inside;
    }

    public static function distanceKm(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);
        $a = sin($dLat / 2) ** 2 + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLng / 2) ** 2;

        return 6371 * 2 * asin(min(1, sqrt($a)));
    }
}
