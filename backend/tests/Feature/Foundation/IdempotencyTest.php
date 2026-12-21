<?php

declare(strict_types=1);

namespace Tests\Feature\Foundation;

use App\Modules\Identity\Models\User;
use App\Support\Http\ApiResponse;
use App\Support\Idempotency\IdempotencyKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

final class IdempotencyTest extends TestCase
{
    use RefreshDatabase;

    private int $executions = 0;

    protected function setUp(): void
    {
        parent::setUp();

        Route::prefix('api/v1/_test')->middleware(['api', 'auth:sanctum', 'idempotent'])->group(function () {
            Route::post('charge', function (Request $request) {
                $request->validate(['amount' => 'required|string']);
                $this->executions++;

                return ApiResponse::created(['execution' => $this->executions, 'amount' => $request->string('amount')->value()]);
            });
        });
    }

    public function test_same_key_and_body_is_executed_once_and_replayed(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $headers = ['Idempotency-Key' => 'tx-0193f6c2-7d1a'];

        $first = $this->postJson('/api/v1/_test/charge', ['amount' => '150000'], $headers)->assertCreated();
        $second = $this->postJson('/api/v1/_test/charge', ['amount' => '150000'], $headers)->assertCreated();

        $this->assertSame(1, $this->executions);
        $this->assertSame($first->json('data'), $second->json('data'));
        $second->assertHeader('Idempotent-Replayed', 'true');
    }

    public function test_same_key_with_different_body_is_rejected(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $headers = ['Idempotency-Key' => 'tx-0193f6c2-7d1a'];

        $this->postJson('/api/v1/_test/charge', ['amount' => '150000'], $headers)->assertCreated();
        $this->postJson('/api/v1/_test/charge', ['amount' => '999999'], $headers)
            ->assertStatus(409)
            ->assertJsonPath('error.code', 'IDEMPOTENCY_KEY_REUSED');

        $this->assertSame(1, $this->executions);
    }

    public function test_keys_are_scoped_per_user(): void
    {
        $headers = ['Idempotency-Key' => 'shared-key-123'];

        Sanctum::actingAs(User::factory()->create());
        $this->postJson('/api/v1/_test/charge', ['amount' => '1'], $headers)->assertCreated();

        Sanctum::actingAs(User::factory()->create());
        $this->postJson('/api/v1/_test/charge', ['amount' => '1'], $headers)
            ->assertCreated()
            ->assertHeaderMissing('Idempotent-Replayed');

        $this->assertSame(2, $this->executions);
    }

    public function test_failed_requests_are_not_stored_and_can_be_retried(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $headers = ['Idempotency-Key' => 'retry-after-422'];

        $this->postJson('/api/v1/_test/charge', [], $headers)->assertStatus(422);
        $this->postJson('/api/v1/_test/charge', ['amount' => '5'], $headers)->assertCreated();

        $this->assertSame(1, $this->executions);
    }

    public function test_expired_keys_are_not_replayed(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $headers = ['Idempotency-Key' => 'expiring-key-1'];

        $this->postJson('/api/v1/_test/charge', ['amount' => '1'], $headers)->assertCreated();
        $this->travel(25)->hours();
        $this->postJson('/api/v1/_test/charge', ['amount' => '1'], $headers)->assertCreated();

        $this->assertSame(2, $this->executions);
        $this->assertSame(1, IdempotencyKey::query()->count());
    }

    public function test_invalid_key_format_is_rejected(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->postJson('/api/v1/_test/charge', ['amount' => '1'], ['Idempotency-Key' => 'bad key!'])
            ->assertStatus(400)
            ->assertJsonPath('error.code', 'BAD_REQUEST');

        $this->assertSame(0, $this->executions);
    }

    public function test_requests_without_key_run_normally(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->postJson('/api/v1/_test/charge', ['amount' => '1'])->assertCreated();
        $this->postJson('/api/v1/_test/charge', ['amount' => '1'])->assertCreated();

        $this->assertSame(2, $this->executions);
    }
}
