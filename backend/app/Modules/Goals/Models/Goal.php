<?php

declare(strict_types=1);

namespace App\Modules\Goals\Models;

use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Modules\Planner\Models\Task;
use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Carbon;

/**
 * @property string $title
 * @property string $type financial|habit|learning|general
 * @property string $status active|completed|archived|cancelled
 * @property string $progress_mode amount|milestones|manual
 * @property int|null $target_amount_minor
 * @property int $current_amount_minor
 * @property string|null $currency
 * @property int $manual_progress
 * @property string|null $description
 * @property string|null $wallet_id
 * @property Carbon $starts_on
 * @property Carbon|null $target_date
 * @property Carbon|null $completed_at
 * @property int|null $milestones_count
 * @property int|null $milestones_completed_count
 * @property int|null $tasks_count
 * @property int|null $tasks_completed_count
 */
class Goal extends SyncableModel
{
    protected $table = 'goals';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'target_amount_minor' => 'integer',
            'current_amount_minor' => 'integer',
            'manual_progress' => 'integer',
            'starts_on' => 'date',
            'target_date' => 'date',
            'completed_at' => 'datetime',
        ]);
    }

    /**
     * @return HasMany<GoalMilestone, $this>
     */
    public function milestones(): HasMany
    {
        return $this->hasMany(GoalMilestone::class);
    }

    /**
     * @return HasMany<Task, $this>
     */
    public function tasks(): HasMany
    {
        return $this->hasMany(Task::class);
    }

    /**
     * @return HasMany<Transaction, $this>
     */
    public function transactions(): HasMany
    {
        return $this->hasMany(Transaction::class);
    }

    /**
     * @return BelongsTo<Wallet, $this>
     */
    public function wallet(): BelongsTo
    {
        return $this->belongsTo(Wallet::class);
    }
}
