<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Requests;

use App\Modules\Money\Support\MoneyInput;
use Illuminate\Foundation\Http\FormRequest;

final class DebtPaymentRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'id' => ['sometimes', 'uuid'],
            'amount' => ['required', 'string', MoneyInput::RULE],
            'paid_at' => ['sometimes', 'date'],
            'wallet_id' => ['sometimes', 'nullable', 'uuid'],
            'note' => ['sometimes', 'nullable', 'string', 'max:255'],
        ];
    }
}
