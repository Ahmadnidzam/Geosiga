<?php

namespace App\Models\Concerns;

// External sources give times in WIB/WITA/WIT or with an offset; Eloquent stores the wall-clock
// digits as-is, so they must become UTC (app timezone) first or published times shift 7-9 hours.
trait StoresUtc
{
    public function fromDateTime($value)
    {
        return $value === null || $value === '' ? $value : parent::fromDateTime($this->asDateTime($value)->utc());
    }
}
