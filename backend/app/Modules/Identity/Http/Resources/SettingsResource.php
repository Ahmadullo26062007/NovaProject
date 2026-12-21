<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Resources;

use App\Modules\Identity\Models\UserSettings;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin UserSettings
 */
final class SettingsResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'theme' => $this->theme,
            'week_starts_on' => $this->week_starts_on,
            'notifications_enabled' => $this->notifications_enabled,
            'quiet_hours_start' => $this->quiet_hours_start ? substr($this->quiet_hours_start, 0, 5) : null,
            'quiet_hours_end' => $this->quiet_hours_end ? substr($this->quiet_hours_end, 0, 5) : null,
            'dashboard_widgets' => $this->widgets(),
            'ai_preferences' => array_merge(['tone' => 'friendly', 'reply_language' => 'auto'], $this->ai_preferences ?? []),
            'biometric_lock' => $this->biometric_lock,
        ];
    }
}
