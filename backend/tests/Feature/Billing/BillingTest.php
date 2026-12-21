<?php

declare(strict_types=1);

namespace Tests\Feature\Billing;

use App\Modules\Identity\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

final class BillingTest extends TestCase
{
    use RefreshDatabase;

    public function test_plans_are_public_with_prices_as_decimal_strings(): void
    {
        $this->getJson('/api/v1/plans')
            ->assertOk()
            ->assertJsonCount(3, 'data')
            ->assertJsonPath('data.1.code', 'plus')
            ->assertJsonPath('data.1.price.amount', '49000.00')
            ->assertJsonPath('data.2.price.amount', '99000.00')
            ->assertJsonPath('data.0.limits.active_goals', 3)
            ->assertJsonPath('data.2.features.voice', true);
    }

    public function test_user_without_subscription_row_is_on_free_plan(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/v1/subscription')->assertOk()->assertJsonPath('data.plan.code', 'free');
    }

    public function test_checkout_is_explicitly_not_available_yet(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->postJson('/api/v1/subscription/checkout', ['plan' => 'pro'])
            ->assertStatus(501)
            ->assertJsonPath('error.code', 'NOT_IMPLEMENTED');
    }
}
