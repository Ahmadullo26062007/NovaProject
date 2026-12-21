<?php

declare(strict_types=1);

namespace App\Modules\Money\Support;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Category;

/**
 * Starter categories copied to every new user in their language (names: lang/{locale}/categories.php).
 * Copies — not shared rows — so users may rename/archive them and ownership stays strict.
 */
final class DefaultCategories
{
    /**
     * @var array<string, list<array{0: string, 1: string, 2: string}>> type => [system_key, icon, color]
     */
    public const CATALOG = [
        'expense' => [
            ['food', 'basket', '#F97316'],
            ['cafe', 'coffee', '#F59E0B'],
            ['transport', 'car', '#3B82F6'],
            ['housing', 'home', '#8B5CF6'],
            ['utilities', 'bolt', '#06B6D4'],
            ['internet', 'wifi', '#14B8A6'],
            ['health', 'heart', '#F43F5E'],
            ['education', 'book', '#5B5BF7'],
            ['clothing', 'shirt', '#EC4899'],
            ['entertainment', 'sparkles', '#84CC16'],
            ['gifts', 'gift', '#10B981'],
            ['other_expense', 'dots', '#64748B'],
        ],
        'income' => [
            ['salary', 'briefcase', '#10B981'],
            ['business', 'store', '#3B82F6'],
            ['freelance', 'laptop', '#8B5CF6'],
            ['gift_income', 'gift', '#EC4899'],
            ['other_income', 'dots', '#64748B'],
        ],
    ];

    public function provision(User $user): void
    {
        $order = 0;

        foreach (self::CATALOG as $type => $items) {
            foreach ($items as [$key, $icon, $color]) {
                $exists = Category::query()->ownedBy($user)->where('system_key', $key)->exists();

                if ($exists) {
                    continue;
                }

                $category = new Category([
                    'type' => $type,
                    'name' => __("categories.{$key}", [], $user->locale),
                    'system_key' => $key,
                    'icon' => $icon,
                    'color' => $color,
                    'sort_order' => ++$order,
                ]);
                $category->user_id = $user->id;
                $category->save();
            }
        }
    }
}
