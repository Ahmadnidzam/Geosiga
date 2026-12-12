<?php

namespace App\Services\Ai;

use App\Models\GuidanceTemplate;
use App\Models\HazardAlert;
use App\Models\NewsItem;
use App\Models\Region;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Log;
use RuntimeException;

/*
 * Action steps for one alert in one region (BE-07, keputusan "Arahan AI (diubah)").
 * The API rarely carries steps, so AI writes them, but only from valid material the server
 * hands over (official MAGMA recommendation, BNPB-based template, pemda guides); every step
 * must name its material. Anything else (no source, other status, prediction) falls back to
 * the template, which always exists. AI never picks the destination: the phone computes it.
 */
class GuidanceWriter
{
    private const MAX_STEPS = 7;

    private const MAX_STEP_CHARS = 300;

    public function __construct(private ZaiClient $ai) {}

    /** @return array{title: string, steps: list<string>, mode: string, source: string, source_url: ?string, is_example: bool, sources?: list<array>, step_sources?: list<list<string>>}|null */
    public function forAlert(HazardAlert $alert, ?Region $region): ?array
    {
        $template = GuidanceTemplate::where('kind', $alert->guidanceKind())->where('tier', '<=', max(1, (int) $alert->tier))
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
        if (! config('geosiga.ai.enabled')) {
            return $base;
        }

        $materials = $this->materials($alert, $region, $template);
        $key = 'guidance:'.$alert->id.':'.($region->id ?? 0).':'.md5(json_encode($materials));

        if ($cached = Cache::get($key)) {
            return $cached;
        }
        try {
            // The key holds the material: a new PVMBG recommendation or pemda guide gives new steps,
            // the same material keeps the same wording.
            $steps = $this->write($alert, $materials) + $base;
            Cache::put($key, $steps, now()->addDays(config('geosiga.ai.guidance_days')));

            return $steps;
        } catch (RuntimeException $e) {
            Log::info('AI guidance fell back to template', ['alert' => $alert->id, 'reason' => $e->getMessage()]);
            Cache::put($key, $base, now()->addMinutes(config('geosiga.ai.retry_minutes')));

            return $base;
        }
    }

    /**
     * Valid material, each with an id the AI must cite.
     *
     * @return array<string, array{label: string, url: ?string, isi: string|list<string>}>
     */
    public function materials(HazardAlert $alert, ?Region $region, GuidanceTemplate $template): array
    {
        $m = ['S1' => ['label' => $template->source, 'url' => $template->source_url, 'isi' => $template->steps]];

        if ($alert->kind === 'volcano' && $alert->area) {
            $report = NewsItem::where('kind', 'laporan_aktivitas')
                ->where('title', 'like', "Laporan aktivitas {$alert->area} %")
                // Several periods share one date; the notice number (YYYYMMDDHHmm) orders them.
                ->latest('published_at')->orderByDesc('external_id')->first();
            if (! empty($report?->content['rekomendasi'])) {
                $m['S2'] = ['label' => "Rekomendasi resmi PVMBG ({$report->title})", 'url' => $report->url,
                    'isi' => $report->content['rekomendasi']];
            }
        }

        $guides = $region?->localGuides()->where(fn ($q) => $q->whereNull('kind')->orWhere('kind', $alert->guidanceKind()))
            ->limit(3)->get() ?? [];
        foreach ($guides as $i => $guide) {
            $m['P'.($i + 1)] = ['label' => "Panduan pemda {$region->name}: {$guide->title}", 'url' => null,
                'isi' => mb_substr($guide->body, 0, 1500)];
        }

        return $m;
    }

    /** @return array{steps: list<string>, step_sources: list<list<string>>, sources: list<array>, mode: string, source: string, source_url: ?string} */
    private function write(HazardAlert $alert, array $materials): array
    {
        $system = AiGuard::rules()."\n\nTUGAS: ".'Susun 3 sampai '.self::MAX_STEPS.' langkah tindakan warga ala BPBD dalam Bahasa Indonesia sederhana, '
            .'paling penting lebih dulu. Setiap langkah HANYA boleh berisi hal yang tertulis di "bahan", dan wajib menyebut id bahan '
            .'yang dipakai di "sumber" (bukan di dalam teks). Setiap langkah satu kalimat pendek, paling banyak 200 karakter. Rekomendasi resmi PVMBG (bila ada) diutamakan. Jangan menyebut nama atau koordinat titik kumpul; '
            .'tujuan evakuasi dihitung aplikasi, cukup tulis "ikuti rute ke titik aman di aplikasi" bila perlu. Status hanya boleh '
            .'ditulis persis seperti "status_resmi". Dilarang memprediksi. '
            .'Jawab JSON: {"langkah":[{"teks":"...","sumber":["S1"]}]}';
        $user = json_encode([
            'jenis' => $alert->guidanceKind(),
            'status_resmi' => $alert->official_level,
            'judul_peringatan' => $alert->title,
            'bahan' => collect($materials)->map(fn ($m, $id) => ['id' => $id, 'judul' => $m['label'], 'isi' => $m['isi']])->values()->all(),
        ], JSON_UNESCAPED_UNICODE);

        [$steps, $used] = $this->validated($this->ai->json($system, $user)['langkah'] ?? null,
            array_keys($materials), (string) $alert->official_level);

        $cited = array_values(array_unique(array_merge(...$used)));
        $sources = array_map(fn ($id) => ['id' => $id, 'label' => $materials[$id]['label'], 'url' => $materials[$id]['url']], $cited);

        return [
            'steps' => $steps,
            'step_sources' => $used,
            'sources' => $sources,
            'mode' => 'ai',
            'source' => implode('; ', array_column($sources, 'label')),
            'source_url' => $sources[0]['url'] ?? null,
        ];
    }

    /**
     * @param  list<string>  $materialIds
     * @return array{0: list<string>, 1: list<list<string>>}
     */
    public function validated(mixed $out, array $materialIds, string $officialLevel): array
    {
        if (! is_array($out) || $out === [] || count($out) > self::MAX_STEPS) {
            throw new RuntimeException('AI output shape');
        }
        $steps = [];
        $used = [];
        foreach ($out as $step) {
            $text = trim((string) ($step['teks'] ?? ''));
            $ids = array_values(array_unique(array_filter((array) ($step['sumber'] ?? []), 'is_string')));
            if ($text === '' || mb_strlen($text) > self::MAX_STEP_CHARS || in_array($text, $steps, true)) {
                throw new RuntimeException('AI step empty, too long or repeated');
            }
            if ($ids === [] || array_diff($ids, $materialIds) !== []) {
                throw new RuntimeException('AI step without valid source');
            }
            // Any level/status mention must be the official text verbatim (Ketentuan Teknis 8.3).
            if (AiGuard::violates($text, [$officialLevel])) {
                throw new RuntimeException('AI changed status or predicted');
            }
            $steps[] = $text;
            $used[] = $ids;
        }

        return [$steps, $used];
    }
}
