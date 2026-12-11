<?php

namespace App\Models;

use App\Jobs\SendAlertPush;
use App\Models\Concerns\StoresUtc;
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

    protected static function booted(): void
    {
        // Push new alerts and alerts whose tier went up (BMKG quake merge), MB-04.
        static::created(fn (self $a) => $a->tier !== null && SendAlertPush::dispatch($a->id));
        static::updated(fn (self $a) => $a->wasChanged('tier') && $a->tier > (int) $a->getOriginal('tier') && SendAlertPush::dispatch($a->id));
    }
}
