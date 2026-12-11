<?php

namespace App\Console\Commands;

use App\Models\NewsItem;
use App\Services\Ai\NewsSummarizer;
use Illuminate\Console\Command;
use RuntimeException;

class SummarizeNews extends Command
{
    protected $signature = 'geosiga:summarize-news {--limit=5}';

    protected $description = 'Summarize recent official reports with AI (BE-07); skipped when AI is disabled';

    public function handle(NewsSummarizer $summarizer): int
    {
        if (! config('geosiga.ai.enabled')) {
            $this->info('AI disabled; nothing summarized.');

            return self::SUCCESS;
        }
        $items = NewsItem::whereNull('ai_summary')->whereNotNull('content')
            ->where('published_at', '>=', now()->subDays(3))
            ->latest('published_at')->limit((int) $this->option('limit'))->get();
        foreach ($items as $item) {
            try {
                $item->update(['ai_summary' => $summarizer->summarize($item)]);
            } catch (RuntimeException $e) {
                $this->warn("#{$item->id}: {$e->getMessage()}");
            }
        }
        $this->info("Summarized {$items->count()} item(s).");

        return self::SUCCESS;
    }
}
