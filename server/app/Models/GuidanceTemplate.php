<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class GuidanceTemplate extends Model
{
    protected $guarded = ['id'];

    protected $casts = ['steps' => 'array', 'is_example' => 'boolean'];
}
