<?php

namespace App\Services\Ai;

// Checks shared by every AI output (aturan-ai.md): status only as official text, no predictions.
final class AiGuard
{
    private const FORBIDDEN = '/\b(prediksi|diprediksi|diperkirakan|memperkirakan|akan meletus|akan terjadi|kemungkinan besar|pasti)\b/iu';

    private const LEVEL = '/\b(level|tingkat|status)\s+(I{1,3}|IV|[1-4]|normal|waspada|siaga|awas)\b/iu';

    /** The shared rules text given to every model (server copy; the app bundles an identical one). */
    public static function rules(): string
    {
        return (string) file_get_contents(resource_path('ai/aturan-ai.md'));
    }

    /**
     * True when the text mentions a level/status other than the official strings, or predicts.
     *
     * @param  list<string>  $officialLevels  verbatim status texts from MAGMA/BMKG
     */
    public static function violates(string $text, array $officialLevels): bool
    {
        $stripped = str_replace(array_filter($officialLevels), '', $text);

        return (bool) preg_match(self::LEVEL, $stripped) || (bool) preg_match(self::FORBIDDEN, $text);
    }
}
