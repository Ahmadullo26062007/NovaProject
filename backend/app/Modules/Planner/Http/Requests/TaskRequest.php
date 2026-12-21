<?php

declare(strict_types=1);

namespace App\Modules\Planner\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class TaskRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $creating = $this->isMethod('POST');

        return [
            'id' => ['sometimes', 'uuid'],
            'title' => [$creating ? 'required' : 'sometimes', 'string', 'max:200'],
            'description' => ['sometimes', 'nullable', 'string', 'max:5000'],
            'status' => [$creating ? 'prohibited' : 'sometimes', Rule::in(['pending', 'in_progress', 'completed', 'cancelled'])],
            'priority' => ['sometimes', Rule::in(['low', 'medium', 'high', 'urgent'])],
            'scheduled_for' => ['sometimes', 'nullable', 'date_format:Y-m-d'],
            'due_at' => ['sometimes', 'nullable', 'date'],
            'all_day' => ['sometimes', 'boolean'],
            'goal_id' => ['sometimes', 'nullable', 'uuid'],
            'recurrence_rule' => ['sometimes', 'nullable', 'string', 'max:255'],
            'sort_order' => ['sometimes', 'integer', 'between:0,1000000'],
            'scope' => ['sometimes', Rule::in(['single', 'series'])],
            'base_revision' => ['sometimes', 'nullable', 'integer'],
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public function taskAttributes(): array
    {
        return $this->safe()->except(['id', 'scope', 'base_revision']);
    }
}
