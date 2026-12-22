<?php

declare(strict_types=1);

namespace App\Modules\Memory\Support;

use App\Modules\Memory\Models\Note;

/**
 * Text helpers for search: one normal form for Uzbek apostrophes (o‘ o' oʻ o`), case and spaces.
 */
final class NoteText
{
    public static function normalize(string $text): string
    {
        $text = str_replace(['‘', '’', 'ʻ', 'ʼ', '`', '´'], "'", $text);

        return trim((string) preg_replace('/\s+/u', ' ', mb_strtolower($text)));
    }

    /**
     * What gets embedded: title, tags and text.
     */
    public static function forEmbedding(Note $note): string
    {
        return trim(implode("\n", array_filter([
            $note->title,
            $note->tags === [] ? null : '#'.implode(' #', $note->tags),
            $note->url,
            $note->content,
        ])));
    }

    /**
     * Keyed hash: equal texts are recognised without storing (or leaking) the text.
     */
    public static function hash(string $text): string
    {
        return hash_hmac('sha256', $text, (string) config('app.key'));
    }

    public static function snippet(?string $content, string $query, int $length = 160): string
    {
        $content = trim((string) preg_replace('/\s+/u', ' ', (string) $content));
        if (mb_strlen($content) <= $length) {
            return $content;
        }
        $needle = explode(' ', self::normalize($query))[0];
        $at = $needle === '' ? false : mb_strpos(self::normalize($content), $needle);
        $start = $at === false ? 0 : max(0, $at - intdiv($length, 3));
        $piece = mb_substr($content, $start, $length);

        return ($start > 0 ? '…' : '').$piece.($start + $length < mb_strlen($content) ? '…' : '');
    }
}
