<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Requests;

use App\Modules\Money\Support\MoneyInput;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class BudgetRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $req = $this->isMethod('POST') ? 'required' : 'sometimes';

        return [
            'id' => ['sometimes', 'uuid'],
            'category_id' => ['sometimes', 'nullable', 'uuid'],
            'amount' => [$req, 'string', MoneyInput::RULE],
            'currency' => ['sometimes', Rule::in(config('nova.currencies'))],
            'alert_thresholds' => ['sometimes', 'array', 'max:5'],
            'alert_thresholds.*' => ['integer', 'between:1,200', 'distinct'],
            'starts_on' => ['sometimes', 'date_format:Y-m-d'],
            'ends_on' => ['sometimes', 'nullable', 'date_format:Y-m-d', 'after_or_equal:starts_on'],
        ];
    }
}
