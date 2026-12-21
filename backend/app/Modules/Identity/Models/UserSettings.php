<?php

declare(strict_types=1);

namespace App\Modules\Identity\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * One row per user (1:1). Created on registration, or lazily by UserSettings::for().
 *
 * @property string $user_id
 * @property string $theme light|dark|system
 * @property int $week_starts_on
 * @property bool $notifications_enabled
 * @property string|null $quiet_hours_start
 * @property string|null $quiet_hours_end
 * @property list<array{key: string, visible: bool, order: int}>|null $dashboard_widgets
 * @property array<string, string> $ai_preferences
 * @property bool $biometric_lock
 */
class UserSettings extends Model
{
    protected $table = 'user_settings';

    protected $primaryKey = 'user_id';

    public $incrementing = false;

    protected $keyType = 'string';

    protected $fillable = [
        'theme', 'week_starts_on', 'notifications_enabled', 'quiet_hours_start', 'quiet_hours_end',
        'dashboard_widgets', 'ai_preferences', 'biometric_lock',
    ];

    protected $attributes = [
        'theme' => 'system',
        'week_starts_on' => 1,
        'notifications_enabled' => true,
        'ai_preferences' => '{}',
        'biometric_lock' => false,
    ];

    /**
     * Dashboard widgets in default order (docs/PRD.md §3.2).
     */
    public const DEFAULT_WIDGETS = [
        'balance', 'month_summary', 'today_tasks', 'upcoming_payments', 'goals', 'habits', 'insights',
    ];

    public static function for(User $user): self
    {
        $settings = self::query()->find($user->id);

        if ($settings === null) {
            // insertOrIgnore: safe when two requests provision the same user concurrently.
            self::query()->insertOrIgnore(['user_id' => $user->id, 'created_at' => now(), 'updated_at' => now()]);
            $settings = self::query()->findOrFail($user->id);
        }

        return $settings;
    }

    protected function casts(): array
    {
        return [
            'week_starts_on' => 'integer',
            'notifications_enabled' => 'boolean',
            'dashboard_widgets' => 'array',
            'ai_preferences' => 'array',
            'biometric_lock' => 'boolean',
        ];
    }

    /**
     * Stored widgets merged with defaults: new widgets appear for existing users, unknown keys are dropped.
     *
     * @return list<array{key: string, visible: bool, order: int}>
     */
    public function widgets(): array
    {
        $stored = collect($this->dashboard_widgets ?? [])->keyBy('key');
        $result = [];

        foreach (self::DEFAULT_WIDGETS as $index => $key) {
            $item = $stored->get($key);
            $result[] = [
                'key' => $key,
                'visible' => (bool) ($item['visible'] ?? true),
                'order' => (int) ($item['order'] ?? $index + 1),
            ];
        }

        usort($result, static fn (array $a, array $b) => $a['order'] <=> $b['order']);

        return $result;
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
