<?php

namespace App\Models;

use App\Models\Concerns\StoresUtc;
use Illuminate\Database\Eloquent\Model;

class VolcanoStatus extends Model
{
    use StoresUtc;

    protected $guarded = ['id'];

    protected $casts = ['valid_from' => 'date'];
}
