<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Requests;

final class ForgotPasswordRequest extends IdentifierRequest
{
    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return $this->identifierRules();
    }
}
