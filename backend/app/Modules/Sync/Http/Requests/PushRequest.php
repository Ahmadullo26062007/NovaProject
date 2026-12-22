<?php

declare(strict_types=1);

namespace App\Modules\Sync\Http\Requests;

use App\Modules\Sync\Support\SyncEntities;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class PushRequest extends FormRequest
{
    public const MAX_BATCH = 100;

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'mutations' => ['required', 'array', 'min:1', 'max:'.self::MAX_BATCH],
            'mutations.*.id' => ['required', 'uuid', 'distinct'],
            'mutations.*.entity' => ['required', 'string', Rule::in(array_keys(SyncEntities::READABLE))],
            'mutations.*.op' => ['required', Rule::in(['create', 'update', 'delete'])],
            'mutations.*.record_id' => ['required', 'uuid'],
            'mutations.*.base_revision' => ['nullable', 'integer'],
            'mutations.*.data' => ['sometimes', 'array'],
            'mutations.*.base' => ['sometimes', 'array'],
            'mutations.*.client_updated_at' => ['nullable', 'date'],
        ];
    }

    /**
     * @return list<array<string, mixed>>
     */
    public function mutations(): array
    {
        /** @var list<array<string, mixed>> $list */
        $list = array_values((array) $this->validated('mutations'));

        return array_map(function (array $m) {
            $m['id'] = strtolower((string) $m['id']);
            $m['record_id'] = strtolower((string) $m['record_id']);

            return $m;
        }, $list);
    }
}
