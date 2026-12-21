<?php

declare(strict_types=1);

namespace Tests\Feature\Foundation;

use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Http\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use RuntimeException;
use Tests\TestCase;

final class ErrorEnvelopeTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        Route::prefix('api/v1/_test')->middleware('api')->group(function () {
            Route::get('ok', fn () => ApiResponse::success(['amount' => '150000.00']));
            Route::post('validate', function (Request $request) {
                $request->validate(['amount' => ['required', 'string']]);

                return ApiResponse::created();
            });
            Route::get('auth', fn () => ApiResponse::success())->middleware('auth:sanctum');
            Route::get('boom', fn () => throw new RuntimeException('db password=hunter2 leaked'));
            Route::get('domain', fn () => throw new ApiException(ErrorCode::PlanLimitReached, details: ['limit' => 3]));
            Route::get('throttled', fn () => ApiResponse::success())->middleware('throttle:1,1');
        });
    }

    public function test_success_envelope(): void
    {
        $response = $this->getJson('/api/v1/_test/ok')->assertOk();

        $response->assertExactJson([
            'success' => true,
            'data' => ['amount' => '150000.00'],
            'meta' => ['request_id' => $response->headers->get('X-Request-Id')],
        ]);
    }

    public function test_unknown_route_returns_not_found_envelope(): void
    {
        $this->get('/api/v1/does-not-exist')
            ->assertNotFound()
            ->assertJsonPath('success', false)
            ->assertJsonPath('error.code', 'NOT_FOUND')
            ->assertJsonStructure(['error' => ['code', 'message'], 'meta' => ['request_id']]);
    }

    public function test_wrong_method_returns_405(): void
    {
        $this->deleteJson('/api/v1/_test/ok')
            ->assertStatus(405)
            ->assertJsonPath('error.code', 'METHOD_NOT_ALLOWED');
    }

    public function test_validation_error_lists_fields(): void
    {
        $this->postJson('/api/v1/_test/validate', [])
            ->assertStatus(422)
            ->assertJsonPath('error.code', 'VALIDATION_FAILED')
            ->assertJsonStructure(['error' => ['fields' => ['amount']]]);
    }

    public function test_missing_token_returns_401_even_without_accept_header(): void
    {
        // No Accept header: must still be JSON, never a redirect to a login page.
        $this->get('/api/v1/_test/auth')
            ->assertUnauthorized()
            ->assertJsonPath('error.code', 'UNAUTHENTICATED');
    }

    public function test_server_error_hides_internal_details_in_production_mode(): void
    {
        config(['app.debug' => false]);

        $response = $this->getJson('/api/v1/_test/boom')
            ->assertStatus(500)
            ->assertJsonPath('error.code', 'SERVER_ERROR')
            ->assertJsonMissingPath('error.details');

        $this->assertStringNotContainsString('hunter2', $response->getContent());
    }

    public function test_domain_exception_carries_code_and_details(): void
    {
        $this->getJson('/api/v1/_test/domain')
            ->assertForbidden()
            ->assertJsonPath('error.code', 'PLAN_LIMIT_REACHED')
            ->assertJsonPath('error.details.limit', 3);
    }

    public function test_rate_limit_returns_429_with_retry_after(): void
    {
        $this->getJson('/api/v1/_test/throttled')->assertOk();

        $this->getJson('/api/v1/_test/throttled')
            ->assertStatus(429)
            ->assertHeader('Retry-After')
            ->assertJsonPath('error.code', 'TOO_MANY_REQUESTS');
    }

    public function test_security_headers_are_present(): void
    {
        $this->getJson('/api/v1/_test/ok')
            ->assertHeader('X-Content-Type-Options', 'nosniff')
            ->assertHeader('X-Frame-Options', 'DENY')
            ->assertHeader('Referrer-Policy', 'no-referrer');
    }
}
