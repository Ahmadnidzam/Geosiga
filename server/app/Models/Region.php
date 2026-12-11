<?php

namespace App\Models;

use App\Services\Hazard\AlertRules;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Region extends Model
{
    /** Point events (quakes, ground movement) count as active this long after publication. */
    private const POINT_EVENT_HOURS = 24;

    protected $guarded = ['id'];

    protected $casts = ['boundary' => 'array', 'volcanoes' => 'array'];

    public function assemblyPoints(): HasMany
    {
        return $this->hasMany(AssemblyPoint::class);
    }

    public function localGuides(): HasMany
    {
        return $this->hasMany(LocalGuide::class);
    }

    /** Even-odd ray casting over every ring, so holes (e.g. Kota Magelang) are excluded. */
    public function contains(?float $lat, ?float $lng): bool
    {
        if ($lat === null || $lng === null) {
            return false;
        }
        $polygons = $this->boundary['type'] === 'MultiPolygon' ? $this->boundary['coordinates'] : [$this->boundary['coordinates']];
        $inside = false;
        foreach ($polygons as $rings) {
            foreach ($rings as $ring) {
                for ($i = 0, $j = count($ring) - 1; $i < count($ring); $j = $i++) {
                    [$xi, $yi] = $ring[$i];
                    [$xj, $yj] = $ring[$j];
                    if (($yi > $lat) !== ($yj > $lat) && $lng < ($xj - $xi) * ($lat - $yi) / ($yj - $yi) + $xi) {
                        $inside = ! $inside;
                    }
                }
            }
        }

        return $inside;
    }

    /**
     * Reasons this region is affected now: tier >= 2 per BE-05 rules (keputusan "Wilayah terdampak").
     *
     * @return list<string>
     */
    public function activeThreats(): array
    {
        $threats = [];
        foreach (VolcanoStatus::whereIn('name', $this->volcanoes)->get() as $volcano) {
            if ((AlertRules::volcano($volcano->level) ?? 0) >= 2) {
                $threats[] = "{$volcano->name}: {$volcano->status}";
            }
        }

        $alerts = HazardAlert::where('tier', '>=', 2)->where('kind', '!=', 'volcano')
            ->where(fn ($q) => $q->whereNull('expires_at')->orWhere('expires_at', '>', now()))
            ->where(fn ($q) => $q->whereNotNull('expires_at')->orWhere('published_at', '>=', now()->subHours(self::POINT_EVENT_HOURS)))
            ->get();
        foreach ($alerts as $alert) {
            if ($this->concerns($alert)) {
                $threats[] = "{$alert->title} ({$alert->official_level})";
            }
        }

        return $threats;
    }

    /** Whether an alert is about this region (also decides push recipients, MB-04). */
    public function concerns(HazardAlert $alert): bool
    {
        return match (true) {
            // external_id is "{name}:{level}:{date}" for volcano alerts.
            $alert->kind === 'volcano' => in_array(explode(':', $alert->external_id)[0], $this->volcanoes, true),
            $alert->latitude !== null => $this->contains($alert->latitude, $alert->longitude),
            // shortcut: weather CAP area is province-level and ground movement has no coordinates;
            // match by province/region name until per-district parsing is added.
            $alert->kind === 'weather' => str_contains((string) $alert->area, $this->province),
            default => str_contains(mb_strtolower($alert->title.' '.$alert->area), mb_strtolower($this->name)),
        };
    }

    /** Devices whose owners consented to sharing with pemda and are inside this region. */
    public function consentingDevices(): Collection
    {
        return Device::whereNotNull('consent_pemda_at')->whereNotNull('latitude')->get()
            ->filter(fn (Device $d) => $this->contains($d->latitude, $d->longitude))->values();
    }
}
