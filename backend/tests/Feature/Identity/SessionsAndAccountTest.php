<?php

declare(strict_types=1);

namespace Tests\Feature\Identity;

use App\Modules\Identity\Models\DataExport;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\PersonalAccessToken;
use Tests\Concerns\InteractsWithAuth;
use Tests\TestCase;
use ZipArchive;

final class SessionsAndAccountTest extends TestCase
{
    use InteractsWithAuth, RefreshDatabase;

    /**
     * @return array{0: string, 1: string} [token, device id]
     */
    private function signIn(string $email = 'aziz@nova.uz'): array
    {
        $device = $this->device();
        $token = $this->postJson('/api/v1/auth/login', ['identifier' => $email, 'password' => 'password', 'device' => $device])
            ->assertOk()->json('data.token');

        return [$token, $device['id']];
    }

    public function test_sessions_list_marks_current_device_and_can_revoke_another(): void
    {
        User::factory()->create(['email' => 'aziz@nova.uz']);
        [$phone, $phoneId] = $this->signIn();
        [$tablet, $tabletId] = $this->signIn();

        $sessions = $this->getJson('/api/v1/sessions', ['Authorization' => "Bearer {$phone}"])->assertOk()->json('data');
        $this->assertCount(2, $sessions);
        $this->assertTrue(collect($sessions)->firstWhere('id', $phoneId)['current']);
        $this->assertFalse(collect($sessions)->firstWhere('id', $tabletId)['current']);

        $this->deleteJson("/api/v1/sessions/{$tabletId}", [], ['Authorization' => "Bearer {$phone}"])->assertOk();
        $this->assertNull(PersonalAccessToken::findToken($tablet));
    }

    public function test_cannot_revoke_another_users_session(): void
    {
        User::factory()->create(['email' => 'a@nova.uz']);
        User::factory()->create(['email' => 'b@nova.uz']);
        [$tokenA] = $this->signIn('a@nova.uz');
        [$tokenB, $deviceB] = $this->signIn('b@nova.uz');

        $this->deleteJson("/api/v1/sessions/{$deviceB}", [], ['Authorization' => "Bearer {$tokenA}"])
            ->assertNotFound();
        $this->assertNotNull(PersonalAccessToken::findToken($tokenB));
    }

    public function test_account_deletion_grace_period_restore_and_purge(): void
    {
        $user = User::factory()->create(['email' => 'aziz@nova.uz']);
        [$token] = $this->signIn();
        [$other] = $this->signIn();
        $auth = ['Authorization' => "Bearer {$token}"];

        $this->deleteJson('/api/v1/account', ['password' => 'wrong'], $auth)->assertStatus(422);

        $this->deleteJson('/api/v1/account', ['password' => 'password'], $auth)
            ->assertOk()
            ->assertJsonPath('data.user.status', 'pending_deletion');
        $this->assertNull(PersonalAccessToken::findToken($other));

        $this->postJson('/api/v1/account/restore', [], $auth)->assertOk()->assertJsonPath('data.status', 'active');

        $this->deleteJson('/api/v1/account', ['password' => 'password'], $auth)->assertOk();
        Wallet::factory()->for($user)->create();

        $this->travel(29)->days();
        $this->artisan('nova:accounts:purge')->assertSuccessful();
        $this->assertNotNull(User::query()->find($user->id));

        $this->travel(2)->days();
        $this->artisan('nova:accounts:purge')->assertSuccessful();
        $this->assertNull(User::query()->find($user->id));
        $this->assertSame(0, Wallet::query()->withTrashed()->count());
        $this->assertDatabaseHas('audit_logs', ['action' => 'account.purged', 'user_id' => null]);
    }

    public function test_data_export_builds_zip_and_downloads_via_signed_url_only(): void
    {
        Storage::fake('local');
        $user = User::factory()->create(['email' => 'aziz@nova.uz']);
        $wallet = Wallet::factory()->for($user)->create(['name' => 'Naqd']);
        Transaction::factory()->for($user)->create(['wallet_id' => $wallet->id, 'amount_minor' => 15_000_000, 'note' => '=HYPERLINK("x")']);
        [$token] = $this->signIn();
        $auth = ['Authorization' => "Bearer {$token}"];

        // Queue is "sync" in tests: the job runs immediately.
        $id = $this->postJson('/api/v1/account/export', [], $auth)->assertStatus(202)->json('data.id');

        $export = $this->getJson("/api/v1/account/exports/{$id}", $auth)
            ->assertOk()
            ->assertJsonPath('data.status', 'ready')
            ->json('data');

        $zipPath = Storage::disk('local')->path(DataExport::query()->findOrFail($id)->file_path);
        $zip = new ZipArchive;
        $this->assertTrue($zip->open($zipPath));
        $transactions = json_decode((string) $zip->getFromName('transactions.json'), true);
        $this->assertSame('150000.00', $transactions[0]['amount']);
        $this->assertArrayNotHasKey('amount_minor', $transactions[0]);
        $this->assertStringContainsString("'=HYPERLINK", (string) $zip->getFromName('transactions.csv'));
        $this->assertNotFalse($zip->getFromName('profile.json'));
        $zip->close();

        $this->get($export['download_url'])->assertOk()->assertDownload();
        $this->get("/api/v1/account/exports/{$id}/download")->assertForbidden();
    }

    public function test_export_of_another_user_is_not_visible(): void
    {
        Queue::fake();
        User::factory()->create(['email' => 'a@nova.uz']);
        User::factory()->create(['email' => 'b@nova.uz']);
        [$tokenA] = $this->signIn('a@nova.uz');
        [$tokenB] = $this->signIn('b@nova.uz');

        $id = $this->postJson('/api/v1/account/export', [], ['Authorization' => "Bearer {$tokenA}"])->json('data.id');

        $this->getJson("/api/v1/account/exports/{$id}", ['Authorization' => "Bearer {$tokenB}"])->assertNotFound();
    }

    public function test_export_is_limited_to_three_per_day(): void
    {
        Queue::fake();
        User::factory()->create(['email' => 'aziz@nova.uz']);
        [$token] = $this->signIn();

        for ($i = 0; $i < 3; $i++) {
            $this->postJson('/api/v1/account/export', [], ['Authorization' => "Bearer {$token}"])->assertStatus(202);
        }
        $this->postJson('/api/v1/account/export', [], ['Authorization' => "Bearer {$token}"])->assertStatus(429);
    }
}
