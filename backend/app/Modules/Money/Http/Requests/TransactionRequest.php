<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Requests;

use App\Modules\Money\Support\MoneyInput;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * POST takes the full transaction; PATCH takes any subset (merged with the stored one).
 */
final class TransactionRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $req = $this->isMethod('POST') ? 'required' : 'sometimes';

        return [
            'id' => ['sometimes', 'uuid'],
            'type' => [$req, Rule::in(['income', 'expense', 'transfer'])],
            'wallet_id' => [$req, 'uuid'],
            'transfer_wallet_id' => ['sometimes', 'nullable', 'uuid'],
            'category_id' => ['sometimes', 'nullable', 'uuid'],
            'amount' => [$req, 'string', MoneyInput::RULE],
            'transfer_amount' => ['sometimes', 'nullable', 'string', MoneyInput::RULE],
            'occurred_at' => ['sometimes', 'date'],
            'note' => ['sometimes', 'nullable', 'string', 'max:500'],
            'goal_id' => ['sometimes', 'nullable', 'uuid'],
            'base_revision' => ['sometimes', 'nullable', 'integer'],
        ];
    }
}
