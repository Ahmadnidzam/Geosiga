<?php

namespace App\Services\Ai;

use App\Models\GuidanceTemplate;
use App\Models\HazardAlert;
use App\Models\Region;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Log;
use RuntimeException;

/*
 * Action steps for one alert in one region (BE-07, keputusan "Arahan AI").
 * The fixed template always exists; AI may only pick/reorder template steps and add
 * location detail. Anything else (new steps, other levels, predictions) falls back to the template.
 */
class GuidanceWriter
{
    private const FORBIDDEN = '/\b(prediksi|diprediksi|diperkirakan|akan meletus|akan terjadi|pasti)\b/iu';

    public function __construct(private ZaiClient $ai) {}

    /** @return array{title: string, steps: list<string>, mode: string, source: string, source_url: ?string, is_example: bool}|null */
    public function forAlert(HazardAlert $alert, ?Region $region): ?array
    {
        $template = GuidanceTemplate::where('kind', $alert->kind)->where('tier', '<=', max(1, (int) $alert->tier))
            ->orderByDesc('tier')->first();
        if ($template === null) {
            return null;
        }
        $base = [
            'title' => $template->title,
            'steps' => $template->steps,
            'mode' => 'template',
            'source' => $template->source,
            'source_url' => $template->source_url,
            'is_example' => $template->is_example,
        ];
        if (! config('geosiga.ai.enabled') || $region === null) {
            return $base;
        }

        return Cache::remember("guidance:{$alert->id}:{$region->id}:{$template->updated_at?->timestamp}",
            now()->addMinutes(config('geosiga.ai.cache_minutes')),
            function () use ($alert, $region, $template, $base) {
                try {
                    return ['steps' => $this->adapt($alert, $region, $template), 'mode' => 'ai'] + $base;
                } catch (RuntimeException $e) {
                    Log::info('AI guidance fell back to template', ['alert' => $alert->id, 'reason' => $e->getMessage()]);

                    return $base;
                }
            });
    }

    /** @return list<string> */
    private function adapt(HazardAlert $alert, Region $region, GuidanceTemplate $template): array
    {
        $system = 'Anda menyusun arahan tindakan warga ala BPBD dalam Bahasa Indonesia sederhana. '
            .'Hanya boleh memakai langkah dari daftar "langkah_templat": pilih, urutkan, dan boleh menambah detail lokasi '
            .'(nama desa, titik kumpul, arah, jarak, sungai) dari data yang diberikan. Dilarang menambah langkah baru, '
            .'menyebut atau mengubah tingkat/status selain "status_resmi" persis, atau memprediksi kejadian. '
            .'Jawab JSON: {"langkah":[{"dari":<nomor langkah templat>,"teks":"..."}]}';
        $user = json_encode([
            'jenis' => $alert->kind,
            'status_resmi' => $alert->official_level,
            'wilayah' => $region->name,
            'titik_kumpul' => $region->assemblyPoints()->pluck('name')->all(),
            'panduan_lokal' => $region->localGuides()->pluck('title')->all(),
            'langkah_templat' => collect($template->steps)->map(fn ($s, $i) => ['nomor' => $i + 1, 'teks' => $s])->all(),
        ], JSON_UNESCAPED_UNICODE);

        $out = $this->ai->json($system, $user)['langkah'] ?? null;

        return $this->validated($out, $template->steps, (string) $alert->official_level);
    }

    /** @return list<string> */
    public function validated(mixed $out, array $templateSteps, string $officialLevel): array
    {
        if (! is_array($out) || $out === [] || count($out) > count($templateSteps)) {
            throw new RuntimeException('AI output shape');
        }
        $used = [];
        $steps = [];
        foreach ($out as $step) {
            $from = (int) ($step['dari'] ?? 0);
            $text = trim((string) ($step['teks'] ?? ''));
            $original = $templateSteps[$from - 1] ?? null;
            if ($original === null || isset($used[$from]) || $text === '' || mb_strlen($text) > mb_strlen($original) + 200) {
                throw new RuntimeException('AI step not from template');
            }
            // Any level/status mention must be the official text verbatim (Ketentuan Teknis 8.3).
            $withoutOfficial = $officialLevel !== '' ? str_replace($officialLevel, '', $text) : $text;
            if (preg_match('/\b(level|tingkat|status)\s+(I{1,3}|IV|[1-4]|normal|waspada|siaga|awas)\b/iu', $withoutOfficial)
                || preg_match(self::FORBIDDEN, $text)) {
                throw new RuntimeException('AI changed status or predicted');
            }
            $used[$from] = true;
            $steps[] = $text;
        }

        return $steps;
    }
}
