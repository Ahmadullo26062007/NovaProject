<?php

declare(strict_types=1);

namespace App\Modules\Goals\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class MilestoneRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'id' => ['sometimes', 'uuid'],
            'title' => [$this->isMethod('POST') ? 'required' : 'sometimes', 'string', 'max:150'],
            'target_date' => ['sometimes', 'nullable', 'date_format:Y-m-d'],
            'is_completed' => ['sometimes', 'boolean'],
        ];
    }
}
