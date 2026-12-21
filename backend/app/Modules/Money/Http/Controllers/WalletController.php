<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Wallets\DeleteWallet;
use App\Modules\Money\Actions\Wallets\SaveWallet;
use App\Modules\Money\Http\Requests\WalletRequest;
use App\Modules\Money\Http\Resources\WalletResource;
use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\MoneyAnalytics;
use App\Modules\Money\Support\MoneyInput;
use App\Support\Http\ApiResponse;
use App\Support\Money\Amount;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;

final class WalletController
{
    public function index(Request $request, MoneyAnalytics $analytics): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $wallets = Wallet::query()->ownedBy($user)
            ->when(! $request->boolean('include_archived'), fn ($q) => $q->where('is_archived', false))
            ->orderBy('sort_order')->orderBy('created_at')
            ->get();

        $totals = collect($analytics->totals($user))
            ->map(fn (int $minor, string $currency) => ['currency' => $currency, 'total' => Amount::toDecimal($minor, $currency)])
            ->values();

        return ApiResponse::success(WalletResource::collection($wallets), meta: ['totals' => $totals]);
    }

    public function store(WalletRequest $request, SaveWallet $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $currency = $request->string('currency', $user->base_currency)->value();

        $wallet = $save(
            $user,
            Arr::except($request->validated(), ['id', 'initial_balance']) + ['currency' => $currency],
            MoneyInput::nullableMinor($request->input('initial_balance'), $currency, 'initial_balance', allowZero: true),
            id: $request->input('id'),
        );

        return ApiResponse::created(new WalletResource($wallet));
    }

    public function show(Wallet $wallet): JsonResponse
    {
        return ApiResponse::success(new WalletResource($wallet));
    }

    public function update(WalletRequest $request, Wallet $wallet, SaveWallet $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $currency = $request->string('currency', $wallet->currency)->value();

        $wallet = $save(
            $user,
            Arr::except($request->validated(), ['id', 'initial_balance']),
            MoneyInput::nullableMinor($request->input('initial_balance'), $currency, 'initial_balance', allowZero: true),
            $wallet,
        );

        return ApiResponse::success(new WalletResource($wallet));
    }

    public function destroy(Request $request, Wallet $wallet, DeleteWallet $delete): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $delete($user, $wallet);

        return ApiResponse::noContent();
    }
}
