<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class HelpRequest extends Model
{
    protected $guarded = ['id'];

    protected $casts = ['latitude' => 'float', 'longitude' => 'float', 'resolved_at' => 'datetime'];
}
