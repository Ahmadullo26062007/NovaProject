<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Requests;

use App\Modules\Money\Support\MoneyInput;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class WalletRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $creating = $this->isMethod('POST');
        $req = $creating ? 'required' : 'sometimes';

        return [
            'id' => ['sometimes', 'uuid'],
            'name' => [$req, 'string', 'max:60'],
            'type' => [$req, Rule::in(['cash', 'card', 'bank', 'savings', 'other'])],
            'currency' => [$creating ? 'sometimes' : 'sometimes', Rule::in(config('nova.currencies'))],
            'initial_balance' => ['sometimes', 'string', MoneyInput::RULE],
            'include_in_total' => ['sometimes', 'boolean'],
            'is_archived' => ['sometimes', 'boolean'],
            'color' => ['sometimes', 'nullable', 'regex:/^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$/'],
            'icon' => ['sometimes', 'nullable', 'string', 'max:40'],
            'sort_order' => ['sometimes', 'integer', 'between:0,32000'],
        ];
    }
}
