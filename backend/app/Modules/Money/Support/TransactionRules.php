<?php

declare(strict_types=1);

namespace App\Modules\Money\Support;

use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Category;
use App\Modules\Money\Models\Wallet;
use Illuminate\Validation\ValidationException;

/**
 * Business validation of a transaction (ownership, types, currencies). Lives in the domain,
 * not in the FormRequest, so REST, AI tools and offline sync are validated identically.
 */
final class TransactionRules
{
    /**
     * @param  bool  $allowArchived  Editing an old transaction of an archived wallet is allowed; new ones are not.
     * @return Wallet The source wallet.
     */
    public function validate(User $user, TransactionData $data, bool $allowArchived = false): Wallet
    {
        $errors = [];

        $wallet = Wallet::query()->ownedBy($user)->find($data->walletId);
        if ($wallet === null) {
            $errors['wallet_id'][] = __('money.wallet_not_found');
        } elseif ($wallet->is_archived && ! $allowArchived) {
            $errors['wallet_id'][] = __('money.wallet_archived');
        }

        if ($data->type === 'transfer') {
            $target = $data->transferWalletId ? Wallet::query()->ownedBy($user)->find($data->transferWalletId) : null;

            if ($target === null) {
                $errors['transfer_wallet_id'][] = __('money.wallet_not_found');
            } elseif ($target->id === $data->walletId) {
                $errors['transfer_wallet_id'][] = __('money.transfer_same_wallet');
            } elseif ($target->is_archived && ! $allowArchived) {
                $errors['transfer_wallet_id'][] = __('money.wallet_archived');
            } elseif ($wallet !== null && $target->currency !== $wallet->currency && $data->transferAmountMinor === null) {
                $errors['transfer_amount'][] = __('money.transfer_amount_required');
            } elseif ($wallet !== null && $target->currency === $wallet->currency
                && $data->transferAmountMinor !== null && $data->transferAmountMinor !== $data->amountMinor) {
                $errors['transfer_amount'][] = __('money.transfer_amount_mismatch');
            }
        } elseif ($data->categoryId !== null) {
            $category = Category::query()->ownedBy($user)->find($data->categoryId);

            if ($category === null) {
                $errors['category_id'][] = __('money.category_not_found');
            } elseif ($category->type !== $data->type) {
                $errors['category_id'][] = __('money.category_type_mismatch');
            }
        }

        if ($data->goalId !== null && ! Goal::query()->ownedBy($user)->whereKey($data->goalId)->exists()) {
            $errors['goal_id'][] = __('money.goal_not_found');
        }

        if ($errors !== []) {
            throw ValidationException::withMessages($errors);
        }

        /** @var Wallet $wallet */
        return $wallet;
    }
}
