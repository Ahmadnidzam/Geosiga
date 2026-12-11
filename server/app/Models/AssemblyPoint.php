<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AssemblyPoint extends Model
{
    protected $guarded = ['id'];

    protected $casts = ['latitude' => 'float', 'longitude' => 'float', 'capacity' => 'integer'];
}
