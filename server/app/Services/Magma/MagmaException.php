<?php

namespace App\Services\Magma;

use RuntimeException;

// Messages must never contain credentials or tokens (Technical Provisions 2.5).
class MagmaException extends RuntimeException
{
    public function __construct(string $message, public readonly ?int $retryAfter = null)
    {
        parent::__construct($message);
    }
}
