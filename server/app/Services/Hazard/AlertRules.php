<?php

namespace App\Services\Hazard;

// Fixed rules mapping official values to GEOSIGA alert tiers (plan/draft-fitur-peringatan-dan-asisten-ai.md).
// Tiers only decide how loudly to notify; official levels are always shown as published.
// null = informational, no notification.
final class AlertRules
{
    /** MAGMA volcano activity level (1-4): II -> 1, III -> 2, IV -> 3. */
    public static function volcano(int $level): ?int
    {
        return match ($level) {
            2 => 1,
            3 => 2,
            4 => 3,
            default => null,
        };
    }

    /** BMKG earthquake: tsunami potential -> 3 (users in tsunami zone), felt -> 1. */
    public static function earthquake(string $potensi, string $dirasakan): ?int
    {
        if (self::tsunamiPotential($potensi)) {
            return 3;
        }

        return trim($dirasakan) !== '' ? 1 : null;
    }

    public static function tsunamiPotential(string $potensi): bool
    {
        $p = mb_strtolower($potensi);

        return str_contains($p, 'berpotensi tsunami') && ! str_contains($p, 'tidak berpotensi');
    }

    /** BMKG CAP severity: Moderate -> 1, Severe/Extreme -> 2. */
    public static function weather(string $severity): ?int
    {
        return match (strtolower($severity)) {
            'moderate' => 1,
            'severe', 'extreme' => 2,
            default => null,
        };
    }

    /** MAGMA ground movement response in the user's area -> 2. */
    public static function groundMovement(): int
    {
        return 2;
    }
}
