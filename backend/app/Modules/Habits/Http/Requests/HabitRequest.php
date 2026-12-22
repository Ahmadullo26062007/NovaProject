<?php

declare(strict_types=1);

namespace App\Modules\Habits\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class HabitRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $creating = $this->isMethod('POST');

        return [
            'id' => ['sometimes', 'uuid'],
            'name' => [$creating ? 'required' : 'sometimes', 'string', 'max:100'],
            'description' => ['sometimes', 'nullable', 'string', 'max:500'],
            'icon' => ['sometimes', 'nullable', 'string', 'max:40'],
            'color' => ['sometimes', 'nullable', 'regex:/^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$/'],
            'frequency' => ['sometimes', Rule::in(['daily', 'weekly'])],
            'weekdays' => ['sometimes', 'nullable', 'array', 'min:1', 'max:7'],
            'weekdays.*' => ['integer', 'between:1,7', 'distinct'],
            'target_per_day' => ['sometimes', 'integer', 'between:1,100'],
            'reminder_time' => ['sometimes', 'nullable', 'date_format:H:i'],
            'is_archived' => [$creating ? 'prohibited' : 'sometimes', 'boolean'],
            'base_revision' => ['sometimes', 'nullable', 'integer'],
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public function habitAttributes(): array
    {
        $attributes = collect($this->validated())->except(['id', 'base_revision'])->all();
        if (is_array($attributes['weekdays'] ?? null)) {
            // Form-encoded input arrives as strings; streak rules compare integers strictly.
            $attributes['weekdays'] = array_map(intval(...), $attributes['weekdays']);
        }

        return $attributes;
    }
}
