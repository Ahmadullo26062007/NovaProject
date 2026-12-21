<?php

declare(strict_types=1);

namespace Tests\Feature\Foundation;

use App\Modules\Identity\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Str;
use Tests\TestCase;

final class RequestContextTest extends TestCase
{
    use RefreshDatabase;

    public function test_request_id_is_generated_as_uuid_v7(): void
    {
        $response = $this->getJson('/api/v1/nope');

        $id = $response->headers->get('X-Request-Id');
        $this->assertTrue(Str::isUuid($id));
        $this->assertSame('7', $id[14], 'expected UUID version 7');
        $response->assertJsonPath('meta.request_id', $id);
    }

    public function test_valid_client_request_id_is_kept(): void
    {
        $id = (string) Str::uuid();

        $this->getJson('/api/v1/nope', ['X-Request-Id' => $id])
            ->assertHeader('X-Request-Id', $id)
            ->assertJsonPath('meta.request_id', $id);
    }

    public function test_malformed_client_request_id_is_replaced(): void
    {
        $response = $this->getJson('/api/v1/nope', ['X-Request-Id' => "evil\nlog-line"]);

        $this->assertTrue(Str::isUuid($response->headers->get('X-Request-Id')));
    }

    public function test_default_locale_is_uzbek(): void
    {
        // Symfony adds "Accept-Language: en-us" to test requests by default; send none.
        $this->getJson('/api/v1/nope', ['Accept-Language' => ''])
            ->assertHeader('Content-Language', 'uz')
            ->assertJsonPath('error.message', __('errors.not_found', [], 'uz'));
    }

    public function test_accept_language_selects_russian(): void
    {
        $this->getJson('/api/v1/nope', ['Accept-Language' => 'ru-RU,ru;q=0.9,en;q=0.8'])
            ->assertHeader('Content-Language', 'ru')
            ->assertJsonPath('error.message', 'Запрошенные данные не найдены.');
    }

    public function test_header_wins_over_user_locale(): void
    {
        $user = User::factory()->create(['locale' => 'en']);
        $token = $user->createToken('test')->plainTextToken;

        $this->getJson('/api/v1/nope', ['Authorization' => "Bearer {$token}", 'Accept-Language' => 'ru'])
            ->assertHeader('Content-Language', 'ru');
    }

    public function test_unsupported_language_falls_back_to_user_locale(): void
    {
        $user = User::factory()->create(['locale' => 'ru']);
        $token = $user->createToken('test')->plainTextToken;

        $this->getJson('/api/v1/nope', ['Authorization' => "Bearer {$token}", 'Accept-Language' => 'de-DE'])
            ->assertHeader('Content-Language', 'ru');
    }

    public function test_unsupported_language_falls_back_to_uzbek(): void
    {
        $this->getJson('/api/v1/nope', ['Accept-Language' => 'de-DE'])
            ->assertHeader('Content-Language', 'uz');
    }

    public function test_validation_messages_are_translated(): void
    {
        Route::post('api/v1/_test/v', function (Request $r) {
            $r->validate(['name' => 'required']);
        })->middleware('api');

        $this->postJson('/api/v1/_test/v', [], ['Accept-Language' => 'uz'])
            ->assertJsonPath('error.fields.name.0', fn (string $m) => str_contains($m, 'to‘ldirilishi shart'));
    }

    public function test_authenticated_users_locale_is_used_without_header(): void
    {
        $user = User::factory()->create(['locale' => 'en']);
        $token = $user->createToken('test')->plainTextToken;

        $this->getJson('/api/v1/nope', ['Authorization' => "Bearer {$token}", 'Accept-Language' => ''])
            ->assertHeader('Content-Language', 'en');
    }
}
