<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Read;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\ReadTool;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Support\MoneyAnalytics;
use App\Modules\Money\Support\UserPeriod;
use Illuminate\Support\Carbon;
use Illuminate\Validation\Rule;

final class GetSpendingSummary implements ReadTool
{
    private const PERIODS = ['today', 'this_week', 'this_month', 'last_month', 'custom'];

    public function __construct(private readonly MoneyAnalytics $analytics) {}

    public function name(): string
    {
        return 'get_spending_summary';
    }

    public function description(): string
    {
        return 'Income, expense and net for a period in the user\'s base currency, plus the top categories of the chosen type. '
            .'Periods are in the user\'s time zone. Use "custom" with from/to (YYYY-MM-DD) for any other range.';
    }

    public function schema(): array
    {
        return ToolFormat::object([
            'period' => ToolFormat::enum(self::PERIODS, 'Default this_month.'),
            'from' => ToolFormat::string('Start date YYYY-MM-DD (period=custom).', 'date'),
            'to' => ToolFormat::string('End date YYYY-MM-DD, inclusive (period=custom).', 'date'),
            'type' => ToolFormat::enum(['expense', 'income'], 'Category breakdown type. Default expense.'),
        ]);
    }

    public function rules(): array
    {
        return [
            'period' => ['sometimes', Rule::in(self::PERIODS)],
            'from' => ['required_if:period,custom', 'date_format:Y-m-d'],
            'to' => ['required_if:period,custom', 'date_format:Y-m-d', 'after_or_equal:from'],
            'type' => ['sometimes', Rule::in(['expense', 'income'])],
        ];
    }

    public function run(User $user, array $args): array
    {
        $now = Carbon::now($user->timezone);
        $period = match ($args['period'] ?? 'this_month') {
            'today' => UserPeriod::between($user, $now->toDateString(), $now->toDateString()),
            'this_week' => UserPeriod::between($user, $now->copy()->startOfWeek()->toDateString(), $now->copy()->endOfWeek()->toDateString()),
            'last_month' => UserPeriod::month($user, $now->copy()->startOfMonth()->subMonth()),
            'custom' => UserPeriod::between($user, (string) $args['from'], (string) $args['to']),
            default => UserPeriod::month($user, $now),
        };

        $categories = array_slice($this->analytics->byCategory($user, $period, $args['type'] ?? 'expense'), 0, 10);

        return [
            'summary' => $this->analytics->summary($user, $period),
            'top_categories' => array_map(fn (array $c) => [
                'category_id' => $c['category_id'],
                'name' => $c['name'],
                'total' => $c['total'],
                'count' => $c['count'],
                'share_percent' => intdiv((int) $c['share_bp'], 100),
            ], $categories),
        ];
    }
}
