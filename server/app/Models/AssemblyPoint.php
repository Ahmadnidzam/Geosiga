<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AssemblyPoint extends Model
{
    protected $guarded = ['id'];

    public function region(): BelongsTo
    {
        return $this->belongsTo(Region::class);
    }

    protected $casts = ['latitude' => 'float', 'longitude' => 'float', 'capacity' => 'integer'];
}
