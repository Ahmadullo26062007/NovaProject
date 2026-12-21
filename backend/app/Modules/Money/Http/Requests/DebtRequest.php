<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Requests;

use App\Modules\Money\Support\MoneyInput;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class DebtRequest extends FormRequest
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
            'direction' => [$req, Rule::in(['lent', 'borrowed'])],
            'counterparty_name' => [$req, 'string', 'max:100'],
            'counterparty_phone' => ['sometimes', 'nullable', 'string', 'max:20'],
            'amount' => [$req, 'string', MoneyInput::RULE],
            'currency' => ['sometimes', Rule::in(config('nova.currencies'))],
            'wallet_id' => $creating ? ['sometimes', 'nullable', 'uuid'] : ['prohibited'],
            'issued_at' => ['sometimes', 'date_format:Y-m-d'],
            'due_date' => ['sometimes', 'nullable', 'date_format:Y-m-d'],
            'note' => ['sometimes', 'nullable', 'string', 'max:500'],
            'status' => $creating ? ['prohibited'] : ['sometimes', Rule::in(['open', 'cancelled'])],
        ];
    }
}
