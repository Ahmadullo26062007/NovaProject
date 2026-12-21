<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Support;

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserSettings;
use Illuminate\Support\Carbon;

/**
 * Static system prompt (identical for every user → cached) and the small per-user context block.
 * The context carries no personal data beyond what the model needs: date, time zone, currency, language.
 */
final class AssistantContext
{
    private const LANGUAGES = ['uz' => 'Uzbek (Latin script)', 'ru' => 'Russian', 'en' => 'English'];

    private ?string $system = null;

    public function system(): string
    {
        return $this->system ??= trim((string) file_get_contents(__DIR__.'/../Prompts/system.md'));
    }

    public function for(User $user): string
    {
        $now = Carbon::now($user->timezone);
        $prefs = UserSettings::for($user)->ai_preferences ?? [];
        $reply = $prefs['reply_language'] ?? 'auto';
        $fallback = self::LANGUAGES[$user->locale] ?? self::LANGUAGES['uz'];

        $language = isset(self::LANGUAGES[$reply])
            ? 'Always reply in '.self::LANGUAGES[$reply].'.'
            : "Reply in the language of the user's last message; if unclear, use {$fallback}.";

        return implode("\n", [
            '## Context',
            '- Current local date and time: '.$now->format('Y-m-d H:i').' ('.$now->englishDayOfWeek.')',
            '- Time zone: '.$user->timezone,
            '- Base currency: '.$user->base_currency,
            '- Language: '.$language,
            '- Tone: '.(in_array($prefs['tone'] ?? null, ['friendly', 'formal', 'brief'], true) ? $prefs['tone'] : 'friendly'),
        ]);
    }
}
