<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Requests;

use App\Modules\Identity\Support\Identifier;
use Closure;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rules\Password;
use InvalidArgumentException;

final class RegisterRequest extends FormRequest
{
    protected function prepareForValidation(): void
    {
        $email = $this->input('email');
        $phone = $this->input('phone');

        $this->merge([
            'email' => is_string($email) ? mb_strtolower(trim($email)) : $email,
            'phone' => is_string($phone) ? $this->normalizePhone($phone) : $phone,
        ]);
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'min:2', 'max:100'],
            'email' => ['nullable', 'required_without:phone', 'prohibits:phone', 'string', 'max:254', 'email:rfc'],
            'phone' => ['nullable', 'required_without:email', 'string', function (string $attribute, mixed $value, Closure $fail) {
                if (is_string($value) && ! str_starts_with($value, '+')) {
                    $fail(__('identity.invalid_identifier'));
                }
            }],
            'password' => ['required', 'string', 'max:255', 'confirmed', Password::defaults()],
            'locale' => ['nullable', 'string', 'in:'.implode(',', config('nova.locales'))],
        ];
    }

    public function identifier(): Identifier
    {
        return Identifier::parse((string) ($this->validated('email') ?? $this->validated('phone')));
    }

    private function normalizePhone(string $phone): string
    {
        try {
            return Identifier::normalizePhone($phone);
        } catch (InvalidArgumentException) {
            return $phone; // left unnormalized → fails the phone rule
        }
    }
}
