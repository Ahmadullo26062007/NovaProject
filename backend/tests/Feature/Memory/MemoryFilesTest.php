<?php

declare(strict_types=1);

namespace Tests\Feature\Memory;

use App\Modules\Billing\Models\Subscription;
use App\Modules\Identity\Actions\PurgeAccount;
use App\Modules\Identity\Models\DataExport;
use App\Modules\Identity\Models\User;
use App\Modules\Memory\Models\Note;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

/**
 * Voice and document notes: POST /notes/files, GET /notes/{id}/file, the signed download.
 * Uploads are real temporary files so the MIME type is detected from the bytes, like in production.
 */
final class MemoryFilesTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    private User $other;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('local');
        $this->withHeader('Accept-Language', 'uz');
        $this->user = User::factory()->create();
        $this->other = User::factory()->create();
        foreach ([$this->user, $this->other] as $u) {
            Subscription::query()->forceCreate(['user_id' => $u->id, 'plan_code' => 'pro', 'status' => 'active', 'provider' => 'system', 'current_period_start' => now()]);
        }
    }

    private static function file(string $name, string $bytes): UploadedFile
    {
        $path = tempnam(sys_get_temp_dir(), 'nova');
        file_put_contents($path, $bytes);

        // The client-sent type is deliberately wrong: only the detected type may count.
        return new UploadedFile($path, $name, 'application/octet-stream', null, true);
    }

    private static function wav(int $padding = 0): string
    {
        return 'RIFF'.pack('V', 36 + $padding).'WAVEfmt '.pack('VvvVVvv', 16, 1, 1, 8000, 16000, 2, 16).'data'.pack('V', $padding).str_repeat("\0", $padding);
    }

    private static function pdf(): string
    {
        return "%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF\n";
    }

    /**
     * @param  array<string, mixed>  $fields
     */
    private function upload(UploadedFile $file, array $fields = [], ?User $as = null): TestResponse
    {
        return $this->post('/api/v1/notes/files', ['file' => $file] + $fields, $this->as($as ?? $this->user) + ['Accept' => 'application/json']);
    }

    public function test_voice_and_document_notes_are_stored_privately_and_served_by_signed_url(): void
    {
        $id = (string) Str::uuid7();
        $voice = $this->upload(self::file('yozuv.wav', self::wav(64)), ['id' => $id, 'title' => 'Bozorlik ro‘yxati', 'tags' => ['#Uy']])
            ->assertCreated()
            ->assertJsonPath('data.id', $id)
            ->assertJsonPath('data.type', 'voice')
            ->assertJsonPath('data.title', 'Bozorlik ro‘yxati')
            ->assertJsonPath('data.tags', ['uy'])
            ->assertJsonPath('data.file.mime_type', 'audio/x-wav')
            ->assertJsonPath('data.file.size_bytes', 44 + 64)
            ->json('data');
        $this->assertArrayNotHasKey('file_path', $voice);

        // Same client id again: the same note, no second file.
        $this->upload(self::file('yozuv.wav', self::wav(64)), ['id' => $id])->assertOk()->assertJsonPath('data.id', $id);
        $note = Note::query()->findOrFail($id);
        $this->assertStringStartsWith("notes/{$this->user->id}/", (string) $note->file_path);
        $this->assertStringEndsWith('.wav', (string) $note->file_path);
        $this->assertStringNotContainsString('yozuv', (string) $note->file_path, 'never the client file name');
        $this->assertCount(1, Storage::disk('local')->allFiles("notes/{$this->user->id}"));

        $doc = $this->upload(self::file('hisobot.pdf', self::pdf()), ['content' => 'Yillik hisobot'])
            ->assertCreated()->assertJsonPath('data.type', 'document')->assertJsonPath('data.file.mime_type', 'application/pdf')->json('data.id');

        // Searchable by its caption like any note.
        $this->getJson('/api/v1/notes/search?q=hisobot', $this->as($this->user))->assertOk()->assertJsonPath('data.0.note.id', $doc);

        $link = $this->getJson("/api/v1/notes/{$id}/file", $this->as($this->user))->assertOk()
            ->assertJsonPath('data.mime_type', 'audio/x-wav')->json('data.url');
        $this->app['auth']->forgetGuards();
        $download = $this->get($link)->assertOk();
        $this->assertSame(self::wav(64), $download->streamedContent());
        $this->assertSame('nosniff', $download->headers->get('X-Content-Type-Options'));
        $this->assertStringStartsWith('inline', (string) $download->headers->get('Content-Disposition'));

        // Tampered or expired links do nothing.
        $this->get(str_replace($id, $doc, $link))->assertForbidden();
        $this->travel(16)->minutes();
        $this->get($link)->assertForbidden();
    }

    public function test_content_is_checked_not_the_name_and_text_notes_have_no_file(): void
    {
        $this->upload(self::file('fake.pdf', '<html><body><script>alert(1)</script></body></html>'))
            ->assertStatus(422)->assertJsonPath('error.fields.file.0', fn ($m) => is_string($m));
        $this->upload(self::file('virus.exe', "MZ\x90\0".str_repeat("\0", 60)))->assertStatus(422);
        $this->postJson('/api/v1/notes/files', ['title' => 'x'], $this->as($this->user))->assertStatus(422);

        config(['nova.memory.files.max_kb' => 1]);
        $this->upload(self::file('big.wav', self::wav(4096)))->assertStatus(422);
        $this->assertSame([], Storage::disk('local')->allFiles());

        $text = $this->postJson('/api/v1/notes', ['content' => 'Oddiy qayd'], $this->as($this->user))->assertCreated()
            ->assertJsonPath('data.file', null)->json('data.id');
        $this->getJson("/api/v1/notes/{$text}/file", $this->as($this->user))->assertNotFound();

        // Type and file never change through PATCH.
        $voice = $this->upload(self::file('a.wav', self::wav()))->json('data');
        $this->patchJson("/api/v1/notes/{$voice['id']}", ['type' => 'text', 'title' => 'Yangi nom'], $this->as($this->user))->assertStatus(422);
        $this->patchJson("/api/v1/notes/{$voice['id']}", ['title' => 'Yangi nom'], $this->as($this->user))
            ->assertOk()->assertJsonPath('data.type', 'voice')->assertJsonPath('data.file.mime_type', 'audio/x-wav');
    }

    public function test_android_mp4_recording_counts_as_voice_only_when_sent_as_voice(): void
    {
        $mp4 = pack('N', 24).'ftypisom'.pack('N', 0).'isommp42'.str_repeat("\0", 16);

        $this->upload(self::file('rec.m4a', $mp4))->assertStatus(422);
        $this->upload(self::file('rec.m4a', $mp4), ['kind' => 'document'])->assertStatus(422);
        $this->upload(self::file('rec.m4a', $mp4), ['kind' => 'voice'])
            ->assertCreated()->assertJsonPath('data.type', 'voice')->assertJsonPath('data.file.mime_type', 'audio/mp4');
    }

    public function test_isolation_plan_and_quota(): void
    {
        $mine = $this->upload(self::file('a.wav', self::wav()))->json('data.id');

        $this->getJson("/api/v1/notes/{$mine}/file", $this->as($this->other))->assertNotFound();
        $this->deleteJson("/api/v1/notes/{$mine}", [], $this->as($this->other))->assertNotFound();
        // Reusing my note id from another account creates nothing and reveals nothing.
        $this->upload(self::file('b.wav', self::wav()), ['id' => $mine], $this->other)->assertStatus(409);

        // Free plan: no new files (existing ones stay readable).
        Subscription::query()->where('user_id', $this->user->id)->delete();
        $this->upload(self::file('c.wav', self::wav()))->assertStatus(426)->assertJsonPath('error.code', 'UPGRADE_REQUIRED');
        $this->getJson("/api/v1/notes/{$mine}/file", $this->as($this->user))->assertOk();

        // Per-user storage quota counts every file of the user.
        Subscription::query()->forceCreate(['user_id' => $this->user->id, 'plan_code' => 'pro', 'status' => 'active', 'provider' => 'system', 'current_period_start' => now()]);
        Note::query()->whereKey($mine)->update(['size_bytes' => 1024 * 1024 * 1024]);
        $this->upload(self::file('d.wav', self::wav()))
            ->assertStatus(403)->assertJsonPath('error.code', 'PLAN_LIMIT_REACHED')->assertJsonPath('error.details.limit', 'memory_storage_mb');
        $this->upload(self::file('e.wav', self::wav()), [], $this->other)->assertCreated();
    }

    public function test_data_export_contains_the_files(): void
    {
        $voice = $this->upload(self::file('a.wav', self::wav(16)), ['title' => 'Ovoz'])->json('data.id');
        $this->postJson('/api/v1/notes', ['content' => 'Matn'], $this->as($this->user))->assertCreated();

        $export = $this->postJson('/api/v1/account/export', [], $this->as($this->user))->assertStatus(202)->json('data.id');
        $zip = new \ZipArchive;
        $this->assertTrue($zip->open(Storage::disk('local')->path((string) DataExport::query()->findOrFail($export)->file_path)));

        $notes = collect(json_decode((string) $zip->getFromName('notes.json'), true))->keyBy('id');
        $this->assertSame("files/{$voice}.wav", $notes[$voice]['file']);
        $this->assertArrayNotHasKey('file_path', $notes[$voice]);
        $this->assertSame(self::wav(16), $zip->getFromName("files/{$voice}.wav"));
        $this->assertCount(1, array_filter(range(0, $zip->numFiles - 1), fn ($i) => str_starts_with((string) $zip->getNameIndex($i), 'files/')));
        $zip->close();
    }

    public function test_delete_and_purge_remove_the_files(): void
    {
        $note = $this->upload(self::file('a.wav', self::wav()))->json('data.id');
        $path = (string) Note::query()->findOrFail($note)->file_path;
        $link = $this->getJson("/api/v1/notes/{$note}/file", $this->as($this->user))->json('data.url');

        $this->deleteJson("/api/v1/notes/{$note}", [], $this->as($this->user))->assertOk();
        Storage::disk('local')->assertMissing($path);
        $this->app['auth']->forgetGuards();
        $this->get($link)->assertNotFound(); // a link handed out earlier stops working too

        $this->upload(self::file('b.pdf', self::pdf()))->assertCreated();
        $this->assertNotEmpty(Storage::disk('local')->allFiles("notes/{$this->user->id}"));
        app(PurgeAccount::class)($this->user);
        $this->assertSame([], Storage::disk('local')->allFiles("notes/{$this->user->id}"));
    }
}
