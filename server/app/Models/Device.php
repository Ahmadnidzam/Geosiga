<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Device extends Model
{
    protected $guarded = ['id'];

    protected $hidden = ['token_hash', 'fcm_token', 'name', 'phone'];

    protected $casts = [
        'fcm_token' => 'encrypted',
        'name' => 'encrypted',
        'phone' => 'encrypted',
        'latitude' => 'float',
        'longitude' => 'float',
        'location_at' => 'datetime',
        'phone_verified_at' => 'datetime',
        'consent_alerts_at' => 'datetime',
        'consent_pemda_at' => 'datetime',
    ];

    public static function hashToken(string $token): string
    {
        return hash('sha256', $token);
    }

    public function helpRequests(): HasMany
    {
        return $this->hasMany(HelpRequest::class);
    }
}
