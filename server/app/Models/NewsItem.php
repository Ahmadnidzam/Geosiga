<?php

namespace App\Models;

use App\Models\Concerns\StoresUtc;
use Illuminate\Database\Eloquent\Model;

class NewsItem extends Model
{
    use StoresUtc;

    protected $guarded = ['id'];

    protected $casts = ['published_at' => 'datetime', 'content' => 'array'];
}
