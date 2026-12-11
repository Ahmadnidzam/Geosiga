<?php

namespace App\Services\Ai;

use App\Models\GuidanceTemplate;
use App\Models\HazardAlert;
use App\Models\NewsItem;
use App\Models\Region;
use App\Models\SourceState;
use App\Models\VolcanoStatus;
use App\Services\Hazard\HazardFetcher;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Log;
use RuntimeException;

/*
 * Online assistant (BE-14, keputusan "Asisten daring"). z.ai answers a free question only from
 * official data held by GEOSIGA (statuses, region alerts, event history, latest PVMBG activity
 * reports, templates, assembly points, pemda guides). No credentials, coordinates or personal data are sent. Output that
 * breaks the shared rules returns null, and the app falls back to its rule-based assistant.
 */
class OnlineAssistant
{
    private const MAX_ANSWER = 1200;

    public function __construct(private ZaiClient $ai) {}

    /** @return array{answer: string, sources: list<string>}|null null = not answerable or rejected */
    public function ask(string $question, ?Region $region): ?array
    {
        $context = $this->context($region);
        $key = 'assistant:'.sha1($question.'|'.($region?->id).'|'.json_encode($context['version']));

        return Cache::remember($key, now()->addMinutes(10), function () use ($question, $context) {
            try {
                $out = $this->ai->json(
                    AiGuard::rules()."\n\nJawab JSON: {\"dijawab\": true|false, \"jawaban\": \"...\", \"sumber\": [\"...\"]}. "
                    .'dijawab=false bila jawabannya tidak ada di DATA.',
                    json_encode(['DATA' => $context['data'], 'PERTANYAAN' => $question], JSON_UNESCAPED_UNICODE),
                );

                return $this->validated($out, $context['official']);
            } catch (RuntimeException $e) {
                Log::info('Online assistant fell back', ['reason' => $e->getMessage()]);

                return null;
            }
        });
    }

    /**
     * @param  list<string>  $official
     * @return array{answer: string, sources: list<string>}|null
     */
    public function validated(mixed $out, array $official): ?array
    {
        if (! is_array($out) || ($out['dijawab'] ?? false) !== true) {
            return null;
        }
        $answer = trim((string) ($out['jawaban'] ?? ''));
        if ($answer === '' || mb_strlen($answer) > self::MAX_ANSWER || AiGuard::violates($answer, $official)) {
            throw new RuntimeException('assistant answer rejected');
        }
        $sources = array_values(array_filter(array_map(fn ($s) => mb_substr(trim((string) $s), 0, 120), (array) ($out['sumber'] ?? []))));

        return ['answer' => $answer, 'sources' => array_slice($sources, 0, 5)];
    }

    /** @return array{data: array<string, mixed>, official: list<string>, version: array<string, mixed>} */
    private function context(?Region $region): array
    {
        $statuses = VolcanoStatus::where('level', '>=', 2)
            ->when($region, fn ($q) => $q->orWhereIn('name', $region->volcanoes))
            ->orderByDesc('level')->get(['name', 'status', 'valid_from']);
        $alerts = HazardAlert::where(fn ($q) => $q->whereNull('expires_at')->orWhere('expires_at', '>', now()))
            ->where('created_at', '>=', now()->subDays(3))->latest('published_at')->limit(50)->get()
            ->filter(fn (HazardAlert $a) => $region === null || $region->concerns($a))->take(10);
        $kinds = $alerts->pluck('kind')->push('volcano')->unique()->all();
        $fetched = SourceState::find('magma.volcano-status')?->fetched_at;
        // Citizens read WIB; the model copies whatever zone it is given.
        $wib = fn ($t) => $t ? $t->copy()->timezone('Asia/Jakarta')->format('Y-m-d H:i').' WIB' : null;
        $reports = collect($region?->volcanoes ?? [])->map(fn ($name) => NewsItem::where('kind', 'laporan_aktivitas')
            ->where('title', 'like', "Laporan aktivitas {$name} %")->whereNotNull('content')
            ->latest('published_at')->orderByDesc('external_id')->first())->filter()->values();

        $data = [
            'waktu_data_status' => $wib($fetched),
            'status_tidak_terkini' => $fetched === null || $fetched->lt(now()->subMinutes(HazardFetcher::maxAgeMinutes('magma.volcano-status'))),
            'wilayah' => $region?->name,
            'status_gunung_api' => $statuses->map(fn ($v) => ['gunung' => $v->name, 'status_resmi' => $v->status, 'tanggal_data_status' => $v->valid_from?->toDateString()])->all(),
            'peringatan' => $alerts->map(fn (HazardAlert $a) => [
                'judul' => $a->title, 'status_resmi' => $a->official_level, 'sumber' => $a->source,
                'keterangan' => mb_substr((string) $a->description, 0, 400), 'terbit' => $wib($a->published_at),
            ])->values()->all(),
            'riwayat_kejadian' => NewsItem::latest('published_at')->limit(10)->get()
                ->map(fn (NewsItem $n) => ['judul' => $n->title, 'jenis' => $n->kind, 'terbit' => $wib($n->published_at)])->all(),
            'laporan_resmi_terbaru' => $reports->map(fn (NewsItem $n) => ['judul' => $n->title, 'sumber' => 'PVMBG/MAGMA Indonesia',
                'visual' => $n->content['visual'] ?? null, 'rekomendasi' => $n->content['rekomendasi'] ?? null])->all(),
            'templat_arahan' => GuidanceTemplate::whereIn('kind', $kinds)->orderBy('kind')->orderBy('tier')->get()
                ->map(fn ($t) => ['judul' => $t->title, 'langkah' => $t->steps, 'sumber' => $t->source, 'contoh' => $t->is_example])->all(),
            'titik_kumpul' => $region?->assemblyPoints()->get(['name', 'description'])->toArray() ?? [],
            'panduan_pemda' => $region?->localGuides()->get(['title', 'body'])
                ->map(fn ($g) => ['judul' => $g->title, 'isi' => mb_substr((string) $g->body, 0, 600)])->all() ?? [],
            'kontak_darurat' => '112',
        ];

        return [
            'data' => $data,
            'official' => [...$statuses->pluck('status')->all(), ...$alerts->pluck('official_level')->filter()->all()],
            'version' => [$fetched?->timestamp, $alerts->max('updated_at')?->timestamp, $region?->updated_at?->timestamp, $reports->pluck('id')->all()],
        ];
    }
}
