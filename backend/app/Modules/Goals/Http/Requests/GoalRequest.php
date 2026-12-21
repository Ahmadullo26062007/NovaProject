<?php

declare(strict_types=1);

namespace App\Modules\Goals\Http\Requests;

use App\Modules\Money\Support\MoneyInput;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class GoalRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $creating = $this->isMethod('POST');

        return [
            'id' => ['sometimes', 'uuid'],
            'title' => [$creating ? 'required' : 'sometimes', 'string', 'max:150'],
            'description' => ['sometimes', 'nullable', 'string', 'max:5000'],
            'type' => ['sometimes', Rule::in(['financial', 'habit', 'learning', 'general'])],
            'status' => [$creating ? 'prohibited' : 'sometimes', Rule::in(['active', 'completed', 'archived', 'cancelled'])],
            'progress_mode' => ['sometimes', Rule::in(['amount', 'milestones', 'manual'])],
            'target_amount' => ['sometimes', 'nullable', 'string', MoneyInput::RULE],
            'currency' => ['sometimes', Rule::in(config('nova.currencies'))],
            'wallet_id' => ['sometimes', 'nullable', 'uuid'],
            'manual_progress' => ['sometimes', 'integer', 'between:0,100'],
            'starts_on' => ['sometimes', 'date_format:Y-m-d'],
            'target_date' => ['sometimes', 'nullable', 'date_format:Y-m-d'],
            'icon' => ['sometimes', 'nullable', 'string', 'max:40'],
            'color' => ['sometimes', 'nullable', 'regex:/^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$/'],
        ];
    }
}
