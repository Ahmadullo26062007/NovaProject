<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools;

use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\ValidationException;

final class ToolArguments
{
    /**
     * @param  array<string, mixed>  $args
     * @return array<string, mixed>
     *
     * @throws ValidationException
     */
    public static function validate(AssistantTool $tool, array $args): array
    {
        $rules = $tool->rules();
        $unknown = array_diff(array_keys($args), array_keys($rules));

        if ($unknown !== []) {
            // Covers injected ownership fields such as user_id: they simply do not exist.
            throw ValidationException::withMessages(array_fill_keys(
                array_map('strval', $unknown),
                __('assistant.unknown_argument'),
            ));
        }

        // Models sometimes send explicit nulls for optional fields; treat them as absent.
        $args = array_filter($args, fn ($v) => $v !== null);

        return Validator::make($args, $rules)->validate();
    }
}
