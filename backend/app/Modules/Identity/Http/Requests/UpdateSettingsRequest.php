<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Requests;

use App\Modules\Identity\Models\UserSettings;
use Illuminate\Foundation\Http\FormRequest;

final class UpdateSettingsRequest extends FormRequest
{
    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'theme' => ['sometimes', 'string', 'in:light,dark,system'],
            'week_starts_on' => ['sometimes', 'integer', 'in:1,7'],
            'notifications_enabled' => ['sometimes', 'boolean'],
            'quiet_hours_start' => ['nullable', 'date_format:H:i', 'required_with:quiet_hours_end'],
            'quiet_hours_end' => ['nullable', 'date_format:H:i', 'required_with:quiet_hours_start'],
            'dashboard_widgets' => ['sometimes', 'array', 'max:20'],
            'dashboard_widgets.*.key' => ['required', 'string', 'distinct', 'in:'.implode(',', UserSettings::DEFAULT_WIDGETS)],
            'dashboard_widgets.*.visible' => ['required', 'boolean'],
            'dashboard_widgets.*.order' => ['required', 'integer', 'min:1', 'max:50'],
            'ai_preferences' => ['sometimes', 'array:tone,reply_language'],
            'ai_preferences.tone' => ['sometimes', 'string', 'in:friendly,concise,detailed'],
            'ai_preferences.reply_language' => ['sometimes', 'string', 'in:auto,uz,ru,en'],
            'biometric_lock' => ['sometimes', 'boolean'],
        ];
    }
}
