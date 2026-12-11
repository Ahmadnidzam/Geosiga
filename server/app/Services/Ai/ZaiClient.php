<?php

namespace App\Services\Ai;

use Illuminate\Support\Facades\Http;
use RuntimeException;
use Throwable;

// Minimal z.ai chat client (OpenAI-compatible). The key is read from env only and never logged.
class ZaiClient
{
    /** @return array<string, mixed> decoded JSON object the model returned */
    public function json(string $system, string $user): array
    {
        $key = config('services.zai.key');
        if (! $key) {
            throw new RuntimeException('z.ai is not configured');
        }
        try {
            $res = Http::withToken($key)->timeout(config('services.zai.timeout'))
                ->post(rtrim(config('services.zai.base_url'), '/').'/chat/completions', array_filter([
                    'model' => config('services.zai.model'),
                    'reasoning_effort' => config('services.zai.reasoning_effort'),
                    'temperature' => 0.2,
                    'response_format' => ['type' => 'json_object'],
                    'messages' => [['role' => 'system', 'content' => $system], ['role' => 'user', 'content' => $user]],
                ]));
        } catch (Throwable $e) {
            throw new RuntimeException('z.ai unreachable ('.class_basename($e).')');
        }
        if (! $res->successful()) {
            throw new RuntimeException("z.ai request failed (HTTP {$res->status()})");
        }
        $content = (string) $res->json('choices.0.message.content');
        $data = json_decode(trim(preg_replace('/^```(?:json)?|```$/m', '', $content)), true);
        if (! is_array($data)) {
            throw new RuntimeException('z.ai returned no JSON object');
        }

        return $data;
    }
}
