<?php

namespace App\Jobs;

use App\Services\Hazard\AreaPack;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\Cache;
use Throwable;

// Own queue: a slow road download must never hold up alert pushes.
class BuildArea implements ShouldQueue
{
    use Queueable;

    public int $tries = 1;

    public int $timeout = 540;

    public function __construct(public string $key)
    {
        $this->onQueue('maps');
    }

    public function handle(AreaPack $areas): void
    {
        $areas->build($this->key);
        Cache::forget("area:building:{$this->key}");
    }

    public function failed(?Throwable $e): void
    {
        Cache::forget("area:building:{$this->key}");
        Cache::put("area:failed:{$this->key}", true, now()->addMinutes(10)); // no retry storm on Overpass
    }
}
