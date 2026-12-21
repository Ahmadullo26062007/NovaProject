<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class CategoryRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $req = $this->isMethod('POST') ? 'required' : 'sometimes';

        return [
            'id' => ['sometimes', 'uuid'],
            'type' => [$req, Rule::in(['income', 'expense'])],
            'name' => [$req, 'string', 'max:60'],
            'parent_id' => ['sometimes', 'nullable', 'uuid'],
            'icon' => ['sometimes', 'nullable', 'string', 'max:40'],
            'color' => ['sometimes', 'nullable', 'regex:/^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$/'],
            'is_archived' => ['sometimes', 'boolean'],
            'sort_order' => ['sometimes', 'integer', 'between:0,32000'],
        ];
    }
}
