<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SourceState extends Model
{
    public $timestamps = false;

    public $incrementing = false;

    protected $primaryKey = 'key';

    protected $keyType = 'string';

    protected $guarded = [];

    protected $casts = ['fetched_at' => 'datetime', 'error_at' => 'datetime'];
}
