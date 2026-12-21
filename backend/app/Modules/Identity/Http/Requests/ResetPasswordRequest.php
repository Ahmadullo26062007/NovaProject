<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Requests;

use Illuminate\Validation\Rules\Password;

final class ResetPasswordRequest extends IdentifierRequest
{
    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return $this->identifierRules() + [
            'code' => ['required', 'string', 'digits:'.config('nova.otp.length')],
            'password' => ['required', 'string', 'max:255', 'confirmed', Password::defaults()],
        ];
    }
}
