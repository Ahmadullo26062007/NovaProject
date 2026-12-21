<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Transactions;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Events\TransactionsChanged;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Support\TransactionData;
use App\Modules\Money\Support\TransactionRules;
use App\Modules\Money\Support\WalletLedger;
use App\Support\Audit\AuditLogger;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Creates a transaction and moves the money in the same DB transaction.
 *
 * Idempotent by id: replaying a create with an id that already exists for this user
 * returns the existing transaction and changes no balance (offline sync retries).
 */
final class CreateTransaction
{
    public function __construct(
        private readonly TransactionRules $rules,
        private readonly WalletLedger $ledger,
        private readonly AuditLogger $audit,
    ) {}

    /**
     * @return array{0: Transaction, 1: bool} [transaction, created]
     */
    public function __invoke(User $user, TransactionData $data, string $actor = AuditLogger::ACTOR_USER): array
    {
        if ($data->id !== null && ($existing = $this->existing($user, $data->id)) !== null) {
            return [$existing, false];
        }

        try {
            $transaction = DB::transaction(function () use ($user, $data, $actor) {
                $wallet = $this->rules->validate($user, $data);

                $transaction = new Transaction($data->attributes());
                if ($data->id !== null) {
                    $transaction->id = $data->id;
                }
                $transaction->user_id = $user->id;
                $transaction->currency = $wallet->currency;
                $transaction->source = $data->source;
                $transaction->recurring_transaction_id = $data->recurringTransactionId;
                $transaction->recurring_occurrence = $data->recurringOccurrence !== null ? Carbon::parse($data->recurringOccurrence) : null;

                $this->ledger->apply([], WalletLedger::effects(WalletLedger::stateOf($transaction)));
                $transaction->save();

                TransactionsChanged::dispatch($user->id, $transaction->goal_id !== null ? [$transaction->goal_id] : []);
                $this->audit->record('transaction.created', userId: $user->id, subject: $transaction, actor: $actor, changes: [
                    'type' => $transaction->type, 'amount_minor' => $transaction->amount_minor, 'currency' => $transaction->currency,
                ]);

                return $transaction;
            });
        } catch (UniqueConstraintViolationException $e) {
            // Concurrent replay of the same client id (or same recurring occurrence): the first one won.
            $existing = $data->id !== null ? $this->existing($user, $data->id) : null;

            return $existing !== null ? [$existing, false] : throw $e;
        }

        return [$transaction, true];
    }

    private function existing(User $user, string $id): ?Transaction
    {
        $existing = Transaction::query()->withTrashed()->find($id);

        if ($existing !== null && $existing->user_id !== $user->id) {
            // Never reveal or touch another user's record.
            throw new ApiException(ErrorCode::Conflict);
        }

        return $existing;
    }
}
