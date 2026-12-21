<?php

declare(strict_types=1);

namespace Tests\Feature\Identity;

use App\Modules\Billing\Models\Subscription;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserSettings;
use App\Modules\Money\Models\Category;
use App\Modules\Money\Support\DefaultCategories;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Queue;
use Tests\TestCase;

final class ProvisioningTest extends TestCase
{
    use RefreshDatabase;

    private function register(string $locale = 'uz'): User
    {
        Queue::fake();
        $this->postJson('/api/v1/auth/register', [
            'name' => 'Aziz', 'email' => 'aziz@nova.uz', 'password' => 'secret-pass-1',
            'password_confirmation' => 'secret-pass-1', 'locale' => $locale,
        ])->assertCreated();

        return User::query()->sole();
    }

    public function test_new_user_gets_settings_free_plan_and_localized_categories(): void
    {
        $user = $this->register('ru');

        $this->assertNotNull(UserSettings::query()->find($user->id));
        $this->assertSame('free', Subscription::query()->ownedBy($user)->sole()->plan_code);

        $expected = count(DefaultCategories::CATALOG['expense']) + count(DefaultCategories::CATALOG['income']);
        $this->assertSame($expected, Category::query()->ownedBy($user)->count());
        $this->assertSame('Продукты', Category::query()->ownedBy($user)->where('system_key', 'food')->value('name'));
    }

    public function test_restarting_pending_registration_does_not_duplicate_defaults(): void
    {
        $this->register();
        $this->travel(2)->minutes();
        $user = $this->register();

        $this->assertSame(1, Subscription::query()->ownedBy($user)->count());
        $this->assertSame(17, Category::query()->ownedBy($user)->count());
    }
}
