<?php

declare(strict_types=1);

namespace Tests\Feature\Identity;

use App\Modules\Identity\Enums\UserStatus;
use App\Modules\Identity\Models\User;
use Illuminate\Database\Eloquent\MassAssignmentException;
use Illuminate\Database\QueryException;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

final class UserModelTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_gets_uuid_v7_and_defaults(): void
    {
        $user = User::factory()->create()->refresh();

        $this->assertMatchesRegularExpression('/^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-/', $user->id);
        $this->assertSame('uz', $user->locale);
        $this->assertSame('UZS', $user->base_currency);
        $this->assertSame('Asia/Tashkent', $user->timezone);
        $this->assertSame(UserStatus::Active, $user->status);
    }

    public function test_password_is_hashed_and_hidden(): void
    {
        $user = User::factory()->create(['password' => 'secret-pass-1']);

        $this->assertTrue(Hash::check('secret-pass-1', $user->password));
        $this->assertArrayNotHasKey('password', $user->toArray());
    }

    public function test_email_is_unique_case_insensitively(): void
    {
        User::factory()->create(['email' => 'Aziz@Nova.uz']);

        $this->expectException(UniqueConstraintViolationException::class);
        User::factory()->create(['email' => 'aziz@nova.uz']);
    }

    public function test_user_must_have_email_or_phone(): void
    {
        $this->expectException(QueryException::class);
        User::factory()->create(['email' => null, 'phone' => null]);
    }

    public function test_phone_must_be_e164(): void
    {
        $this->expectException(QueryException::class);
        User::factory()->create(['phone' => '90 123 45 67']);
    }

    public function test_status_is_not_mass_assignable(): void
    {
        $this->expectException(MassAssignmentException::class);

        new User(['name' => 'x', 'status' => 'suspended']);
    }
}
