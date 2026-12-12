<?php

namespace App\Services\Bmkg;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\RateLimiter;
use RuntimeException;
use Throwable;

// BMKG open data (https://data.bmkg.go.id): earthquakes (JSON) and weather nowcast (RSS of CAP alerts).
// Values are passed through as published; BMKG must be shown as the source.
class BmkgClient
{
    private const MINUTE_KEY = 'bmkg:minute';

    /** Latest earthquake (autogempa.json). */
    public function latestQuake(): array
    {
        $gempa = $this->json('autogempa.json')['Infogempa']['gempa'] ?? null;

        return is_array($gempa) ? $gempa : throw new RuntimeException('BMKG autogempa: unexpected shape');
    }

    /** Up to 15 recent felt earthquakes (gempadirasakan.json). */
    public function feltQuakes(): array
    {
        $gempa = $this->json('gempadirasakan.json')['Infogempa']['gempa'] ?? null;

        return is_array($gempa) ? $gempa : throw new RuntimeException('BMKG gempadirasakan: unexpected shape');
    }

    /**
     * Active province-level weather warnings from the nowcast RSS feed.
     *
     * @return list<array{title: string, link: string, description: string, guid: string, published_at: string}>
     */
    public function weatherWarnings(): array
    {
        $rss = rescue(fn () => simplexml_load_string($this->get(config('services.bmkg.nowcast_url')), options: LIBXML_NONET), false, false);
        if ($rss === false || ! isset($rss->channel)) {
            throw new RuntimeException('BMKG nowcast: invalid RSS');
        }

        $items = [];
        foreach ($rss->channel->item as $item) {
            $items[] = [
                'title' => trim((string) $item->title),
                'link' => trim((string) $item->link),
                'description' => trim((string) $item->description),
                'guid' => trim((string) $item->guid),
                'published_at' => trim((string) $item->pubDate),
            ];
        }

        return $items;
    }

    /**
     * One CAP alert linked from the nowcast feed; only BMKG nowcast URLs are fetched.
     *
     * @return array{event: string, severity: string, urgency: string, certainty: string, effective: string, expires: string, areas: list<string>, polygons: list<list<array{float, float}>>}
     */
    public function capAlert(string $url): array
    {
        if (! str_starts_with($url, config('services.bmkg.nowcast_url').'/')) {
            throw new RuntimeException('BMKG CAP: unexpected URL');
        }

        $cap = rescue(fn () => simplexml_load_string($this->get($url), options: LIBXML_NONET), false, false);
        $info = $cap === false ? null : $cap->info;
        if ($info === null || ! isset($info->severity)) {
            throw new RuntimeException('BMKG CAP: invalid XML');
        }

        $areas = $polygons = [];
        foreach ($info->area as $area) {
            $areas[] = trim((string) $area->areaDesc);
            foreach ($area->polygon as $ring) {
                // CAP 1.2: "lat,lng lat,lng ..."
                $points = array_map(fn ($p) => array_map('floatval', explode(',', $p)), preg_split('/\s+/', trim((string) $ring)));
                if (count($points) >= 4 && ! array_filter($points, fn ($p) => count($p) !== 2)) {
                    $polygons[] = $points;
                }
            }
        }

        return [
            'event' => trim((string) $info->event),
            'severity' => trim((string) $info->severity),
            'urgency' => trim((string) $info->urgency),
            'certainty' => trim((string) $info->certainty),
            'effective' => trim((string) $info->effective),
            'expires' => trim((string) $info->expires),
            'areas' => $areas,
            'polygons' => $polygons,
        ];
    }

    private function json(string $file): array
    {
        $json = json_decode($this->get(config('services.bmkg.quake_url').'/'.$file), true);

        return is_array($json) ? $json : throw new RuntimeException("BMKG {$file}: non-JSON body");
    }

    private function get(string $url): string
    {
        if (! RateLimiter::attempt(self::MINUTE_KEY, config('services.bmkg.per_minute'), fn () => true, 60)) {
            throw new RuntimeException('Local BMKG per-minute quota reached');
        }

        try {
            return Http::timeout(config('services.bmkg.timeout'))->get($url)->throw()->body();
        } catch (Throwable $e) {
            throw new RuntimeException("BMKG request failed: {$url}", previous: $e);
        }
    }
}
