<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Read;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\ReadTool;
use App\Modules\Identity\Models\User;
use App\Modules\Memory\Support\MemorySearch;

/**
 * Searches only the current user's notes. Returns short snippets, not whole notes.
 */
final class SearchMemory implements ReadTool
{
    public function __construct(private readonly MemorySearch $search) {}

    public function name(): string
    {
        return 'search_memory';
    }

    public function description(): string
    {
        return "Search the user's personal notes and saved links (Memory) by keywords or meaning. "
            .'Use when the user asks what they wrote/saved/remember about something. Returns up to 8 matches with snippets.';
    }

    public function schema(): array
    {
        return ToolFormat::object([
            'query' => ToolFormat::string('What to look for, in the user\'s words.'),
            'tag' => ToolFormat::string('Optional tag filter, without #.'),
        ], ['query']);
    }

    public function rules(): array
    {
        return [
            'query' => ['required', 'string', 'min:2', 'max:200'],
            'tag' => ['sometimes', 'string', 'max:30'],
        ];
    }

    public function run(User $user, array $args): array
    {
        $hits = $this->search->search($user, (string) $args['query'], 8, isset($args['tag']) ? mb_strtolower(ltrim((string) $args['tag'], '#')) : null);

        return [
            'notes' => array_map(fn (array $hit) => [
                'id' => $hit['note']->id,
                'title' => $hit['note']->title,
                'type' => $hit['note']->type,
                'url' => $hit['note']->url,
                'tags' => $hit['note']->tags,
                'snippet' => $hit['snippet'],
                'updated_at' => $hit['note']->updated_at?->toIso8601String(),
            ], $hits),
        ];
    }
}
