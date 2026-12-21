<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Transactions\CreateTransaction;
use App\Modules\Money\Actions\Transactions\DeleteTransaction;
use App\Modules\Money\Actions\Transactions\UpdateTransaction;
use App\Modules\Money\Http\Requests\TransactionRequest;
use App\Modules\Money\Http\Resources\TransactionResource;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\MoneyInput;
use App\Modules\Money\Support\TransactionData;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\ChecksRevision;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;

final class TransactionController
{
    use ChecksRevision, PaginatesCursor;

    private const RELATIONS = ['category', 'wallet', 'transferWallet'];

    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $f = $this->filters($request) + $request->only(['wallet_id', 'category_id', 'type', 'from', 'to', 'goal_id', 'q']);
        $uuid = static fn (string $key) => isset($f[$key]) && is_string($f[$key]) && Str::isUuid($f[$key]);

        $page = Transaction::query()->ownedBy($user)
            ->with(self::RELATIONS)
            ->when($uuid('wallet_id'), fn ($q) => $q->where(fn ($w) => $w->where('wallet_id', $f['wallet_id'])->orWhere('transfer_wallet_id', $f['wallet_id'])))
            ->when($uuid('category_id'), fn ($q) => $q->where('category_id', $f['category_id']))
            ->when($uuid('goal_id'), fn ($q) => $q->where('goal_id', $f['goal_id']))
            ->when(in_array($f['type'] ?? null, ['income', 'expense', 'transfer'], true), fn ($q) => $q->where('type', $f['type']))
            ->when($this->date($f['from'] ?? null), fn ($q, $d) => $q->where('occurred_at', '>=', Carbon::parse($d, $user->timezone)->startOfDay()->utc()))
            ->when($this->date($f['to'] ?? null), fn ($q, $d) => $q->where('occurred_at', '<=', Carbon::parse($d, $user->timezone)->endOfDay()->utc()))
            ->when(is_string($f['q'] ?? null) && $f['q'] !== '', fn ($q) => $q->where('note', 'ilike', '%'.addcslashes((string) $f['q'], '%_\\').'%'))
            ->orderByDesc('occurred_at')->orderByDesc('id')
            ->cursorPaginate($this->perPage($request));

        return ApiResponse::paginated(TransactionResource::collection($page->items()), $page);
    }

    public function store(TransactionRequest $request, CreateTransaction $create): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        [$transaction, $created] = $create($user, $this->data($request, $user));
        $resource = new TransactionResource($transaction->load(self::RELATIONS));

        // Replay of an already known client id → 200 with the stored record (offline retries).
        return $created ? ApiResponse::created($resource) : ApiResponse::success($resource);
    }

    public function show(Transaction $transaction): JsonResponse
    {
        return ApiResponse::success(new TransactionResource($transaction->load(self::RELATIONS)));
    }

    public function update(TransactionRequest $request, Transaction $transaction, UpdateTransaction $update): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $this->assertRevision($transaction, $request->input('base_revision'), TransactionResource::class);

        $transaction = $update($user, $transaction, $this->data($request, $user, $transaction));

        return ApiResponse::success(new TransactionResource($transaction->load(self::RELATIONS)));
    }

    public function destroy(Request $request, Transaction $transaction, DeleteTransaction $delete): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $this->assertRevision($transaction, $request->query('base_revision'), TransactionResource::class);
        $delete($user, $transaction);

        return ApiResponse::noContent();
    }

    /**
     * Builds the domain input; on PATCH missing fields keep their stored values.
     */
    private function data(TransactionRequest $request, User $user, ?Transaction $current = null): TransactionData
    {
        $in = fn (string $key, mixed $default = null) => $request->has($key) ? $request->input($key) : $default;

        $type = (string) $in('type', $current?->type);
        $walletId = (string) $in('wallet_id', $current?->wallet_id);
        $transferWalletId = $type === 'transfer' ? $in('transfer_wallet_id', $current?->transfer_wallet_id) : null;

        // Amounts are parsed in the currency of the wallet they belong to.
        $currencies = Wallet::query()->ownedBy($user)->whereKey(array_filter([$walletId, $transferWalletId]))->pluck('currency', 'id');
        $currency = $currencies[$walletId] ?? $user->base_currency;
        $targetCurrency = $transferWalletId !== null ? ($currencies[$transferWalletId] ?? $currency) : $currency;

        $amountMinor = $request->has('amount')
            ? MoneyInput::minor($request->input('amount'), $currency, 'amount')
            : (int) $current?->amount_minor;
        $transferAmountMinor = $request->has('transfer_amount')
            ? MoneyInput::nullableMinor($request->input('transfer_amount'), $targetCurrency, 'transfer_amount')
            : $current?->transfer_amount_minor;

        $occurredAt = $request->has('occurred_at')
            ? Carbon::parse((string) $request->input('occurred_at'), $user->timezone)->utc()
            : ($current !== null ? $current->occurred_at : now());

        return new TransactionData(
            type: $type,
            walletId: $walletId,
            amountMinor: $amountMinor,
            occurredAt: $occurredAt,
            categoryId: $in('category_id', $current?->category_id),
            transferWalletId: $transferWalletId,
            transferAmountMinor: $type === 'transfer' ? $transferAmountMinor : null,
            note: $in('note', $current?->note),
            goalId: $in('goal_id', $current?->goal_id),
            id: $current === null ? $request->input('id') : null,
        );
    }

    private function date(mixed $value): ?string
    {
        return is_string($value) && preg_match('/^\d{4}-\d{2}-\d{2}$/', $value) === 1 ? $value : null;
    }
}
