<?php

namespace App\Services\Ai;

use App\Models\NewsItem;
use App\Models\VolcanoStatus;
use RuntimeException;

/*
 * Plain-language summary of one official report (BE-07, keputusan "Peran AI").
 * Only the stored report text goes to the AI; the result is checked like every AI output.
 */
class NewsSummarizer
{
    private const MAX_CHARS = 600;

    public function __construct(private ZaiClient $ai) {}

    /** @throws RuntimeException when the AI fails or breaks the rules */
    public function summarize(NewsItem $item): string
    {
        $official = preg_match('/^Laporan aktivitas (.+) \d{4}-\d{2}-\d{2}$/u', $item->title, $m)
            ? VolcanoStatus::where('name', $m[1])->value('status')
            : null;
        $system = AiGuard::rules()."\n\nTUGAS: ".'Ringkas laporan resmi di "isi" menjadi paling banyak 3 kalimat Bahasa Indonesia sederhana '
            .'untuk warga. Hanya dari "isi"; jangan menambah fakta, angka, atau saran lain. Status hanya boleh ditulis persis '
            .'seperti "status_resmi". Dilarang memprediksi. Jawab JSON: {"ringkasan":"..."}';
        $user = json_encode(['judul' => $item->title, 'status_resmi' => $official, 'isi' => $item->content],
            JSON_UNESCAPED_UNICODE);

        $text = trim((string) ($this->ai->json($system, $user)['ringkasan'] ?? ''));
        if ($text === '' || mb_strlen($text) > self::MAX_CHARS || AiGuard::violates($text, array_filter([$official]))) {
            throw new RuntimeException('AI summary rejected');
        }

        return $text;
    }
}
