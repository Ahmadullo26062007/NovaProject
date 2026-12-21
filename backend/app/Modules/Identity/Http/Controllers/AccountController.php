<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\RequestAccountDeletion;
use App\Modules\Identity\Actions\RestoreAccount;
use App\Modules\Identity\Http\Requests\PasswordConfirmationRequest;
use App\Modules\Identity\Http\Resources\DataExportResource;
use App\Modules\Identity\Http\Resources\UserResource;
use App\Modules\Identity\Jobs\BuildDataExport;
use App\Modules\Identity\Models\DataExport;
use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLogger;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

final class AccountController
{
    public function destroy(PasswordConfirmationRequest $request, RequestAccountDeletion $delete): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $delete($user, $request->string('password')->value(), (int) $user->currentAccessToken()->getKey());

        return ApiResponse::success([
            'user' => (new UserResource($user))->resolve($request),
            'purge_at' => $user->deletion_requested_at?->copy()->addDays((int) config('nova.account.deletion_grace_days'))->toIso8601ZuluString(),
        ]);
    }

    public function restore(Request $request, RestoreAccount $restore): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $restore($user);

        return ApiResponse::success(new UserResource($user));
    }

    public function requestExport(Request $request, AuditLogger $audit): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $export = DB::transaction(function () use ($user, $audit) {
            $export = new DataExport(['status' => 'queued']);
            $export->user_id = $user->id;
            $export->save();

            BuildDataExport::dispatch($export->id);
            $audit->record('account.export_requested', userId: $user->id, subject: $export);

            return $export;
        });

        return ApiResponse::success(new DataExportResource($export->refresh()), 202);
    }

    public function showExport(Request $request, string $export): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success(new DataExportResource(DataExport::query()->ownedBy($user)->findOrFail($export)));
    }

    /**
     * Reached through a temporary signed URL (see DataExportResource).
     */
    public function download(string $export): StreamedResponse
    {
        $model = DataExport::query()->findOrFail($export);

        if ($model->status !== 'ready' || $model->file_path === null || ! $model->expires_at?->isFuture()) {
            throw new ApiException(ErrorCode::NotFound);
        }

        return Storage::disk(config('nova.account.export_disk'))
            ->download($model->file_path, 'nova-export-'.$model->created_at->format('Y-m-d').'.zip');
    }
}
