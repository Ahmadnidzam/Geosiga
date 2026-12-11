<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PhoneVerification extends Model
{
    protected $guarded = ['id'];

    protected $hidden = ['name', 'phone', 'code_hash'];

    protected $casts = ['name' => 'encrypted', 'phone' => 'encrypted', 'expires_at' => 'datetime'];
}
