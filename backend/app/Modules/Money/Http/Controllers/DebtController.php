<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Debts\DeleteDebt;
use App\Modules\Money\Actions\Debts\RecordDebtPayment;
use App\Modules\Money\Actions\Debts\SaveDebt;
use App\Modules\Money\Http\Requests\DebtPaymentRequest;
use App\Modules\Money\Http\Requests\DebtRequest;
use App\Modules\Money\Http\Resources\DebtPaymentResource;
use App\Modules\Money\Http\Resources\DebtResource;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\DebtPayment;
use App\Modules\Money\Support\MoneyInput;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;

final class DebtController
{
    use PaginatesCursor;

    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $f = $this->filters($request);

        $page = Debt::query()->ownedBy($user)
            ->when(in_array($f['status'] ?? null, ['open', 'paid', 'cancelled'], true), fn ($q) => $q->where('status', $f['status']))
            ->when(in_array($f['direction'] ?? null, ['lent', 'borrowed'], true), fn ($q) => $q->where('direction', $f['direction']))
            ->orderByRaw("status = 'open' DESC")->orderByRaw('due_date ASC NULLS LAST')->orderByDesc('id')
            ->cursorPaginate($this->perPage($request));

        return ApiResponse::paginated(DebtResource::collection($page->items()), $page);
    }

    public function store(DebtRequest $request, SaveDebt $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $currency = $request->string('currency', $user->base_currency)->value();

        $debt = $save->create(
            $user,
            Arr::except($request->validated(), ['id', 'amount', 'wallet_id']) + ['currency' => $currency, 'issued_at' => $request->input('issued_at', now($user->timezone)->toDateString())],
            MoneyInput::minor($request->input('amount'), $currency, 'amount'),
            $request->input('wallet_id'),
            $request->input('id'),
        );

        return ApiResponse::created(new DebtResource($debt->load('payments')));
    }

    public function show(Debt $debt): JsonResponse
    {
        return ApiResponse::success(new DebtResource($debt->load('payments')));
    }

    public function update(DebtRequest $request, Debt $debt, SaveDebt $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $debt = $save->update(
            $user,
            $debt,
            Arr::except($request->validated(), ['id', 'amount']),
            MoneyInput::nullableMinor($request->input('amount'), $debt->currency, 'amount'),
        );

        return ApiResponse::success(new DebtResource($debt->load('payments')));
    }

    public function destroy(Request $request, Debt $debt, DeleteDebt $delete): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $delete($user, $debt);

        return ApiResponse::noContent();
    }

    public function payments(Debt $debt): JsonResponse
    {
        return ApiResponse::success(DebtPaymentResource::collection($debt->payments()->orderByDesc('paid_at')->get()));
    }

    public function addPayment(DebtPaymentRequest $request, Debt $debt, RecordDebtPayment $record): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $payment = $record->add(
            $user,
            $debt,
            MoneyInput::minor($request->input('amount'), $debt->currency, 'amount'),
            $request->has('paid_at') ? Carbon::parse((string) $request->input('paid_at'), $user->timezone)->utc() : now(),
            $request->input('wallet_id'),
            $request->input('note'),
            $request->input('id'),
        );

        return ApiResponse::created(new DebtPaymentResource($payment->setRelation('debt', $debt)));
    }

    public function deletePayment(Request $request, Debt $debt, string $payment, RecordDebtPayment $record): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $model = (Str::isUuid($payment) ? DebtPayment::query()->ownedBy($user)->where('debt_id', $debt->id)->find($payment) : null)
            ?? throw new ApiException(ErrorCode::NotFound);
        $record->remove($user, $debt, $model);

        return ApiResponse::noContent();
    }
}
