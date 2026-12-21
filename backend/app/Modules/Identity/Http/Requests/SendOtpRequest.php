<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Requests;

final class SendOtpRequest extends IdentifierRequest
{
    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return $this->identifierRules() + [
            'purpose' => ['required', 'string', 'in:register,reset_password'],
        ];
    }
}
