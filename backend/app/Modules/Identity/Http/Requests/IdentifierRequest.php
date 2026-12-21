<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Requests;

use App\Modules\Identity\Support\Identifier;
use Closure;
use Illuminate\Foundation\Http\FormRequest;

/**
 * Base for auth requests that carry an "identifier" (e-mail or phone).
 */
abstract class IdentifierRequest extends FormRequest
{
    /**
     * @return array<string, list<mixed>>
     */
    protected function identifierRules(): array
    {
        return [
            'identifier' => ['required', 'string', 'max:254', function (string $attribute, mixed $value, Closure $fail) {
                if (! is_string($value) || Identifier::tryParse($value) === null) {
                    $fail(__('identity.invalid_identifier'));
                }
            }],
        ];
    }

    public function identifier(): Identifier
    {
        return Identifier::parse($this->string('identifier')->value());
    }
}
