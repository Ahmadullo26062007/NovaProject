<?php

declare(strict_types=1);

namespace App\Modules\Planner\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ReminderRequest extends FormRequest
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
            'body' => ['sometimes', 'nullable', 'string', 'max:500'],
            'remind_at' => [$creating ? 'required' : 'sometimes', 'date'],
            'remindable_type' => ['sometimes', 'nullable', Rule::in(['task']), 'required_with:remindable_id'],
            'remindable_id' => ['sometimes', 'nullable', 'uuid', 'required_with:remindable_type'],
            'status' => [$creating ? 'prohibited' : 'sometimes', Rule::in(['scheduled', 'cancelled'])],
        ];
    }
}
