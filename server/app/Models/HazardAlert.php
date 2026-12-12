<?php

namespace App\Models;

use App\Jobs\SendAlertPush;
use App\Models\Concerns\StoresUtc;
use App\Services\Hazard\Volcanoes;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;

class HazardAlert extends Model
{
    use StoresUtc;

    protected $guarded = ['id'];

    protected $hidden = ['raw'];

    protected $casts = [
        'published_at' => 'datetime',
        'expires_at' => 'datetime',
        'raw' => 'array',
        'latitude' => 'float',
        'longitude' => 'float',
    ];

    private const WINDOW_HOURS = 72;

    /** Alerts shown as active; raised volcano levels last until the level changes. */
    public function scopeActive(Builder $query): void
    {
        $since = now()->subHours(self::WINDOW_HOURS);
        $query->where(fn (Builder $q) => $q->whereNull('expires_at')->orWhere('expires_at', '>', now()))
            // One row per volcano, its latest level: a raised level stays active until it changes,
            // a return to normal (no tier) is shown for the normal window.
            ->where(fn (Builder $q) => $q->where('kind', '!=', 'volcano')->where('published_at', '>=', $since)
                ->orWhere(fn (Builder $q) => $q
                    ->whereIn('id', self::selectRaw('max(id)')->where('kind', 'volcano')->groupBy('area'))
                    ->where(fn (Builder $q) => $q->whereNotNull('tier')->orWhere('created_at', '>=', $since))));
    }

    /** Hazard whose steps apply: a quake reaches tier 3 only for tsunami potential (AlertRules::earthquake). */
    public function guidanceKind(): string
    {
        return $this->kind === 'earthquake' && $this->tier >= 3 ? 'tsunami' : $this->kind;
    }

    /** @return array{float, float}|null event location; volcanoes use the mountain's own coordinates */
    public function point(): ?array
    {
        if ($this->latitude !== null && $this->longitude !== null) {
            return [$this->latitude, $this->longitude];
        }

        return $this->kind === 'volcano' ? Volcanoes::point($this->area) : null;
    }

    /** @return list<list<array{float, float}>> official BMKG CAP polygons as [lat, lng] rings */
    public function polygons(): array
    {
        return $this->raw['polygons'] ?? [];
    }

    protected static function booted(): void
    {
        // Push new alerts and alerts whose tier went up (BMKG quake merge), MB-04.
        static::created(fn (self $a) => $a->tier !== null && SendAlertPush::dispatch($a->id));
        static::updated(fn (self $a) => $a->wasChanged('tier') && $a->tier > (int) $a->getOriginal('tier') && SendAlertPush::dispatch($a->id));
    }
}
