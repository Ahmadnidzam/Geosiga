<?php

namespace App\Services\Hazard;

// Summit coordinates by MAGMA volcano name (the status feed has none). From Wikidata (CC0), Kelud from the
// Smithsonian Global Volcanism Program.
// Only used to place markers and to find who is nearby; never to draw or change a hazard zone.
final class Volcanoes
{
    /** @return array{float, float}|null latitude, longitude */
    public static function point(?string $name): ?array
    {
        static $points;
        $points ??= json_decode(file_get_contents(database_path('data/volcanoes.json')), true, flags: JSON_THROW_ON_ERROR);

        return $points[$name] ?? null;
    }
}
