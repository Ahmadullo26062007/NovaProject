<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Write;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\PreparedAction;
use App\Modules\Assistant\Tools\WriteTool;
use App\Modules\Identity\Models\User;
use App\Modules\Memory\Actions\SaveNote;
use App\Modules\Memory\Support\MemoryAccess;
use App\Support\Audit\AuditLogger;
use Illuminate\Validation\ValidationException;

/**
 * Proposes a note. Saved only after the user confirms (ai_pending_actions).
 */
final class SaveNoteTool implements WriteTool
{
    public function __construct(
        private readonly SaveNote $save,
        private readonly MemoryAccess $access,
    ) {}

    public function name(): string
    {
        return 'save_note';
    }

    public function description(): string
    {
        return 'Propose saving a note (or a link) to the user\'s Memory. NOT saved until the user confirms. '
            .'Use when the user asks to remember/write down something. Memory is a Pro feature.';
    }

    public function schema(): array
    {
        return ToolFormat::object([
            'title' => ToolFormat::string('Short title, max 200 chars.'),
            'content' => ToolFormat::string('The note text.'),
            'url' => ToolFormat::string('A link to save (http/https).'),
            'tags' => ['type' => 'array', 'items' => ['type' => 'string'], 'description' => 'Up to 10 short tags without #.'],
        ], []);
    }

    public function rules(): array
    {
        return [
            'title' => ['sometimes', 'string', 'max:200'],
            'content' => ['sometimes', 'string', 'max:'.(int) config('nova.memory.max_content')],
            'url' => ['sometimes', 'url:http,https', 'max:2048'],
            'tags' => ['sometimes', 'array', 'max:10'],
            'tags.*' => ['string', 'max:30'],
        ];
    }

    public function prepare(User $user, array $args): PreparedAction
    {
        if (! $this->access->allowed($user)) {
            throw ValidationException::withMessages(['plan' => __('memory.upgrade_required')]);
        }
        $title = isset($args['title']) ? trim((string) $args['title']) : null;
        $content = isset($args['content']) ? trim((string) $args['content']) : null;
        $url = $args['url'] ?? null;
        if (($title ?? '') === '' && ($content ?? '') === '' && $url === null) {
            throw ValidationException::withMessages(['content' => __('validation.required', ['attribute' => 'content'])]);
        }

        $payload = array_filter([
            'title' => $title === '' ? null : $title,
            'content' => $content === '' ? null : $content,
            'url' => $url,
            'tags' => SaveNote::tags((array) ($args['tags'] ?? [])) ?: null,
        ], fn ($v) => $v !== null);

        $label = $payload['title'] ?? mb_strimwidth((string) ($payload['content'] ?? $url), 0, 60, '…');

        return new PreparedAction(
            payload: $payload,
            summary: __('assistant.summary.note').': '.$label,
        );
    }

    public function execute(User $user, array $payload): array
    {
        $attributes = $payload + ['type' => isset($payload['url']) ? 'link' : 'text'];
        [$note] = $this->save->create($user, $attributes, actor: AuditLogger::ACTOR_AI);

        return ['type' => 'note', 'id' => $note->id];
    }
}
