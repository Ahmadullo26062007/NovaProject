<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Recurring\SaveRecurringTransaction;
use App\Modules\Money\Http\Requests\RecurringTransactionRequest;
use App\Modules\Money\Http\Resources\RecurringTransactionResource;
use App\Modules\Money\Models\RecurringTransaction;
use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\MoneyInput;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;

final class RecurringTransactionController
{
    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $rules = RecurringTransaction::query()->ownedBy($user)->orderByDesc('is_active')->orderBy('next_run_on')->get();

        return ApiResponse::success(RecurringTransactionResource::collection($rules));
    }

    public function store(RecurringTransactionRequest $request, SaveRecurringTransaction $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::created(new RecurringTransactionResource($save($user, $this->attributes($request, $user), id: $request->input('id'))));
    }

    public function update(RecurringTransactionRequest $request, RecurringTransaction $recurringTransaction, SaveRecurringTransaction $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success(new RecurringTransactionResource($save($user, $this->attributes($request, $user, $recurringTransaction), $recurringTransaction)));
    }

    public function destroy(RecurringTransaction $recurringTransaction): JsonResponse
    {
        // Already created transactions stay; only future occurrences stop.
        $recurringTransaction->delete();

        return ApiResponse::noContent();
    }

    /**
     * @return array<string, mixed>
     */
    private function attributes(RecurringTransactionRequest $request, User $user, ?RecurringTransaction $current = null): array
    {
        $attributes = Arr::except($request->validated(), ['id', 'amount']);

        if ($request->has('amount')) {
            $walletId = $request->input('wallet_id', $current?->wallet_id);
            $currency = Wallet::query()->ownedBy($user)->whereKey($walletId)->value('currency') ?? $user->base_currency;
            $attributes['amount_minor'] = MoneyInput::minor($request->input('amount'), $currency, 'amount');
        }

        return $attributes;
    }
}
