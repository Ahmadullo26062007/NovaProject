<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class ConfirmActionRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        // Field-level rules are the tool's own; they run again on the merged payload.
        return ['payload_overrides' => ['sometimes', 'array']];
    }

    /**
     * @return array<string, mixed>
     */
    public function overrides(): array
    {
        $overrides = $this->input('payload_overrides', []);

        return is_array($overrides) ? $overrides : [];
    }
}
