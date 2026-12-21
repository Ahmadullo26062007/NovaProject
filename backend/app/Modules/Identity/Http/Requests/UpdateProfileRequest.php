<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class UpdateProfileRequest extends FormRequest
{
    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'name' => ['sometimes', 'string', 'min:2', 'max:100'],
            'locale' => ['sometimes', 'string', 'in:'.implode(',', config('nova.locales'))],
            'timezone' => ['sometimes', 'string', 'timezone:all'],
            'base_currency' => ['sometimes', 'string', 'in:'.implode(',', config('nova.currencies'))],
        ];
    }
}
