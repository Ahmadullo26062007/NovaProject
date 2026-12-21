<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Billing\Http\Resources\SubscriptionResource;
use App\Modules\Billing\Support\PlanResolver;
use App\Modules\Identity\Actions\LoginUser;
use App\Modules\Identity\Actions\RegisterUser;
use App\Modules\Identity\Actions\RequestPasswordReset;
use App\Modules\Identity\Actions\ResetPassword;
use App\Modules\Identity\Actions\VerifyRegistration;
use App\Modules\Identity\Enums\OtpPurpose;
use App\Modules\Identity\Http\Requests\ForgotPasswordRequest;
use App\Modules\Identity\Http\Requests\LoginRequest;
use App\Modules\Identity\Http\Requests\RegisterRequest;
use App\Modules\Identity\Http\Requests\ResetPasswordRequest;
use App\Modules\Identity\Http\Requests\SendOtpRequest;
use App\Modules\Identity\Http\Requests\VerifyOtpRequest;
use App\Modules\Identity\Http\Resources\SettingsResource;
use App\Modules\Identity\Http\Resources\TokenResource;
use App\Modules\Identity\Http\Resources\UserResource;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserSettings;
use App\Modules\Identity\Support\OtpService;
use App\Modules\Identity\Support\OtpTicket;
use App\Support\Audit\AuditLogger;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class AuthController
{
    public function register(RegisterRequest $request, RegisterUser $register): JsonResponse
    {
        $ticket = $register(
            $request->identifier(),
            $request->string('name')->trim()->value(),
            $request->string('password')->value(),
            $request->input('locale') ?? app()->getLocale(),
        );

        return ApiResponse::created(['otp' => $ticket->toArray()]);
    }

    /**
     * Resend a code. The answer is identical whether or not an account exists.
     */
    public function sendOtp(SendOtpRequest $request, OtpService $otp, RequestPasswordReset $reset): JsonResponse
    {
        $identifier = $request->identifier();
        $purpose = OtpPurpose::from($request->string('purpose')->value());

        if ($purpose === OtpPurpose::ResetPassword) {
            $reset($identifier);
        } else {
            $user = User::query()->where($identifier->type->value, $identifier->value)->first();

            if ($user !== null && ! $user->isVerified()) {
                $otp->issue($identifier, OtpPurpose::Register, $user->locale);
            }
        }

        $ticket = new OtpTicket($identifier, (int) config('nova.otp.ttl_minutes') * 60, (int) config('nova.otp.resend_seconds'));

        return ApiResponse::success(['otp' => $ticket->toArray()]);
    }

    public function verifyOtp(VerifyOtpRequest $request, VerifyRegistration $verify): JsonResponse
    {
        $token = $verify($request->identifier(), $request->string('code')->value(), $request->device());

        return ApiResponse::success(new TokenResource($token));
    }

    public function login(LoginRequest $request, LoginUser $login): JsonResponse
    {
        $token = $login($request->identifier(), $request->string('password')->value(), $request->device());

        return ApiResponse::success(new TokenResource($token));
    }

    public function forgotPassword(ForgotPasswordRequest $request, RequestPasswordReset $reset): JsonResponse
    {
        $reset($request->identifier());

        return ApiResponse::success(['message' => __('identity.password.reset_requested')]);
    }

    public function resetPassword(ResetPasswordRequest $request, ResetPassword $reset): JsonResponse
    {
        $reset($request->identifier(), $request->string('code')->value(), $request->string('password')->value());

        return ApiResponse::success(['message' => __('identity.password.reset_done')]);
    }

    /**
     * Everything the client needs at start-up: profile, settings and the plan with its limits.
     */
    public function me(Request $request, PlanResolver $plans): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $subscription = $plans->subscription($user);

        return ApiResponse::success([
            'user' => (new UserResource($user))->resolve($request),
            'settings' => (new SettingsResource(UserSettings::for($user)))->resolve($request),
            'subscription' => (new SubscriptionResource([
                'plan' => $subscription->plan ?? $plans->planFor($user),
                'subscription' => $subscription,
            ]))->resolve($request),
        ]);
    }

    public function logout(Request $request, AuditLogger $audit): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        // Session guards are disabled (config/sanctum.php), so this is always a PersonalAccessToken.
        $user->currentAccessToken()->delete();

        $audit->record('auth.logout', userId: $user->id);

        return ApiResponse::success(['message' => __('identity.logged_out')]);
    }

    public function logoutAll(Request $request, AuditLogger $audit): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $user->tokens()->delete();

        $audit->record('auth.logout_all', userId: $user->id);

        return ApiResponse::success(['message' => __('identity.logged_out')]);
    }
}
