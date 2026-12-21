<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Requests;

use App\Modules\Money\Support\MoneyInput;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class RecurringTransactionRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $req = $this->isMethod('POST') ? 'required' : 'sometimes';

        return [
            'id' => ['sometimes', 'uuid'],
            'type' => [$req, Rule::in(['income', 'expense'])],
            'wallet_id' => [$req, 'uuid'],
            'category_id' => ['sometimes', 'nullable', 'uuid'],
            'amount' => [$req, 'string', MoneyInput::RULE],
            'note' => ['sometimes', 'nullable', 'string', 'max:255'],
            'frequency' => [$req, Rule::in(['daily', 'weekly', 'monthly', 'yearly'])],
            'interval' => ['sometimes', 'integer', 'between:1,365'],
            'day_of_month' => ['sometimes', 'nullable', 'integer', 'between:1,31'],
            'weekdays' => ['sometimes', 'nullable', 'array', 'max:7'],
            'weekdays.*' => ['integer', 'between:1,7', 'distinct'],
            'starts_on' => [$req, 'date_format:Y-m-d'],
            'ends_on' => ['sometimes', 'nullable', 'date_format:Y-m-d', 'after_or_equal:starts_on'],
            'auto_create' => ['sometimes', 'boolean'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
