<?php

declare(strict_types=1);

namespace Tests\Feature\Memory;

use App\Modules\Assistant\Llm\LlmProvider;
use App\Modules\Assistant\Llm\LlmRequest;
use App\Modules\Assistant\Llm\Providers\FakeProvider;
use App\Modules\Assistant\Models\AiPendingAction;
use App\Modules\Billing\Models\Subscription;
use App\Modules\Identity\Models\User;
use App\Modules\Memory\Models\Note;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class MemoryApiTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    private User $other;

    protected function setUp(): void
    {
        parent::setUp();
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent']);
        $this->other = User::factory()->create();
        foreach ([$this->user, $this->other] as $u) {
            $this->pro($u);
        }
    }

    private function pro(User $user): void
    {
        Subscription::query()->forceCreate(['user_id' => $user->id, 'plan_code' => 'pro', 'status' => 'active', 'provider' => 'system', 'current_period_start' => now()]);
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private function note(User $user, array $data): string
    {
        return (string) $this->postJson('/api/v1/notes', $data, $this->as($user))->assertCreated()->json('data.id');
    }

    public function test_crud_flow_with_tags_pinning_and_revision(): void
    {
        $id = (string) Str::uuid7();
        $this->postJson('/api/v1/notes', [
            'id' => $id, 'title' => 'Wi-Fi paroli', 'content' => 'Ofisdagi tarmoq: Nova-5G', 'tags' => ['#Uy', 'uy', ' Ofis '],
        ], $this->as($this->user))->assertCreated()
            ->assertJsonPath('data.id', $id)
            ->assertJsonPath('data.type', 'text')
            ->assertJsonPath('data.tags', ['uy', 'ofis'])
            ->assertJsonPath('data.is_pinned', false)
            ->assertJsonMissingPath('data.content_hash');

        // Same client id: no duplicate.
        $this->postJson('/api/v1/notes', ['id' => $id, 'content' => 'x'], $this->as($this->user))->assertOk();
        $this->assertSame(1, Note::query()->count());

        $link = $this->note($this->user, ['type' => 'link', 'url' => 'https://laravel.com/docs', 'tags' => ['dev']]);
        $revision = (int) $this->getJson("/api/v1/notes/{$id}", $this->as($this->user))->assertOk()->json('data.revision');

        $this->patchJson("/api/v1/notes/{$id}", ['is_pinned' => true, 'base_revision' => $revision], $this->as($this->user))->assertOk()
            ->assertJsonPath('data.is_pinned', true);
        $this->patchJson("/api/v1/notes/{$id}", ['title' => 'Eski', 'base_revision' => $revision], $this->as($this->user))
            ->assertStatus(409)->assertJsonPath('error.code', 'CONFLICT');
        $this->patchJson("/api/v1/notes/{$id}", ['type' => 'link'], $this->as($this->user))->assertUnprocessable();

        // Pinned first, then newest.
        $this->getJson('/api/v1/notes', $this->as($this->user))->assertOk()
            ->assertJsonPath('data.0.id', $id)->assertJsonPath('data.1.id', $link)->assertJsonPath('meta.plan_allows', true);
        $this->getJson('/api/v1/notes?filter[tag]=%23Dev', $this->as($this->user))->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $link);
        $this->getJson('/api/v1/notes?filter[type]=link', $this->as($this->user))->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/notes/tags', $this->as($this->user))->assertOk()
            ->assertJsonPath('data', [['tag' => 'dev', 'count' => 1], ['tag' => 'ofis', 'count' => 1], ['tag' => 'uy', 'count' => 1]]);

        $this->deleteJson("/api/v1/notes/{$link}", [], $this->as($this->user))->assertOk();
        $this->getJson("/api/v1/notes/{$link}", $this->as($this->user))->assertNotFound();
        $this->assertSoftDeleted('notes', ['id' => $link]);
        $this->assertDatabaseHas('audit_logs', ['action' => 'note.deleted', 'user_id' => $this->user->id]);
    }

    public function test_validation_rules(): void
    {
        $h = $this->as($this->user);
        $this->postJson('/api/v1/notes', ['content' => '   '], $h)->assertUnprocessable()->assertJsonValidationErrors(['content'], 'error.fields');
        $this->postJson('/api/v1/notes', ['type' => 'link'], $h)->assertUnprocessable()->assertJsonValidationErrors(['url'], 'error.fields');
        $this->postJson('/api/v1/notes', ['type' => 'link', 'url' => 'javascript:alert(1)'], $h)->assertUnprocessable();
        $this->postJson('/api/v1/notes', ['type' => 'voice', 'content' => 'x'], $h)->assertUnprocessable();
        $this->postJson('/api/v1/notes', ['content' => str_repeat('a', 20001)], $h)->assertUnprocessable();
        $this->postJson('/api/v1/notes', ['content' => 'x', 'tags' => array_fill(0, 11, 't')], $h)->assertUnprocessable();
    }

    public function test_content_is_encrypted_at_rest_and_never_audited(): void
    {
        $id = $this->note($this->user, ['title' => 'Bank', 'content' => 'Karta PIN eslatmasi: maxfiy-matn-123']);
        $raw = (string) DB::table('notes')->where('id', $id)->value('content');
        $this->assertStringNotContainsString('maxfiy-matn-123', $raw);
        $this->assertSame('Karta PIN eslatmasi: maxfiy-matn-123', Note::query()->findOrFail($id)->content);

        $this->patchJson("/api/v1/notes/{$id}", ['content' => 'yangi-maxfiy-456'], $this->as($this->user))->assertOk();
        $audit = DB::table('audit_logs')->where('user_id', $this->user->id)->pluck('changes')->implode(' ');
        $this->assertStringNotContainsString('maxfiy', $audit);
        $this->assertStringContainsString('content', $audit, 'records which field changed');
    }

    public function test_free_and_plus_can_read_and_delete_but_not_write(): void
    {
        $note = $this->note($this->user, ['content' => 'Eski qayd']);
        Subscription::query()->where('user_id', $this->user->id)->delete();
        $h = $this->as($this->user);

        $this->postJson('/api/v1/notes', ['content' => 'x'], $h)->assertStatus(426)
            ->assertJsonPath('error.code', 'UPGRADE_REQUIRED')->assertJsonPath('error.details.feature', 'memory');
        $this->patchJson("/api/v1/notes/{$note}", ['content' => 'y'], $h)->assertStatus(426);
        $this->getJson('/api/v1/notes', $h)->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('meta.plan_allows', false);
        $this->getJson('/api/v1/notes/search?q=eski', $h)->assertOk()->assertJsonCount(1, 'data');
        $this->deleteJson("/api/v1/notes/{$note}", [], $h)->assertOk();

        $plus = User::factory()->create();
        Subscription::query()->forceCreate(['user_id' => $plus->id, 'plan_code' => 'plus', 'status' => 'active', 'provider' => 'system', 'current_period_start' => now()]);
        $this->postJson('/api/v1/notes', ['content' => 'x'], $this->as($plus))->assertStatus(426);
    }

    public function test_keyword_search_ranks_and_normalizes(): void
    {
        $body = $this->note($this->user, ['title' => 'Xarid', 'content' => 'Bozordan sut, non va o‘rik olish kerak']);
        $title = $this->note($this->user, ['title' => "O'rik daraxti", 'content' => 'Bahorda ekish']);
        $tagged = $this->note($this->user, ['content' => 'Bog‘ uchun reja', 'tags' => ['o‘rik']]);
        $this->note($this->user, ['content' => 'Umuman boshqa narsa']);
        $long = $this->note($this->user, ['content' => str_repeat('Kirish matni. ', 30).'Muhim: pasport nusxasi stolda. '.str_repeat('Oxiri. ', 30)]);

        // Any apostrophe form, any case; title > tag > text.
        $hits = $this->getJson('/api/v1/notes/search?q=O`RIK', $this->as($this->user))->assertOk()
            ->assertJsonPath('meta.mode', 'keyword')->json('data');
        $this->assertSame([$title, $tagged, $body], array_column(array_column($hits, 'note'), 'id'));
        $this->assertSame('keyword', $hits[0]['match']);

        // Every word must match.
        $this->getJson('/api/v1/notes/search?q=sut%20non', $this->as($this->user))->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/notes/search?q=sut%20daraxt', $this->as($this->user))->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/notes/search?q=o‘rik&tag=o%27rik', $this->as($this->user))->assertJsonCount(1, 'data');

        // A snippet around the match, not the whole note.
        $snippet = $this->getJson('/api/v1/notes/search?q=pasport', $this->as($this->user))->json('data.0.snippet');
        $this->assertStringContainsString('pasport nusxasi', $snippet);
        $this->assertStringStartsWith('…', $snippet);
        $this->assertLessThan(170, mb_strlen($snippet));
        $this->assertSame($long, $this->getJson('/api/v1/notes/search?q=pasport', $this->as($this->user))->json('data.0.note.id'));

        $this->getJson('/api/v1/notes/search?q=a', $this->as($this->user))->assertUnprocessable();
    }

    public function test_isolation(): void
    {
        $mine = $this->note($this->user, ['title' => 'Mening sirim', 'content' => 'faqat menga', 'tags' => ['sir']]);
        $h = $this->as($this->other);

        $this->getJson("/api/v1/notes/{$mine}", $h)->assertNotFound();
        $this->patchJson("/api/v1/notes/{$mine}", ['title' => 'x'], $h)->assertNotFound();
        $this->deleteJson("/api/v1/notes/{$mine}", [], $h)->assertNotFound();
        $this->getJson('/api/v1/notes', $h)->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/notes/search?q=sirim', $h)->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/notes/tags', $h)->assertJsonCount(0, 'data');
        // Re-using a foreign id never overwrites it.
        $this->postJson('/api/v1/notes', ['id' => $mine, 'content' => 'hijack'], $h)->assertStatus(409);
        $this->assertSame('faqat menga', Note::query()->findOrFail($mine)->content);

        $this->app['auth']->forgetGuards();
        $this->getJson('/api/v1/notes')->assertUnauthorized();
    }

    public function test_ai_searches_only_own_notes_and_saving_needs_confirmation(): void
    {
        $this->note($this->user, ['title' => 'Mashina', 'content' => 'Moy almashtirish 15 000 km da']);
        $this->note($this->other, ['title' => 'Mashina begona', 'content' => 'Begona moy']);
        /** @var FakeProvider $llm */
        $llm = $this->app->make(LlmProvider::class);

        $seen = [];
        $llm->push(
            FakeProvider::tool('search_memory', ['query' => 'moy']),
            function (LlmRequest $r) use (&$seen) {
                $seen = json_decode((string) $r->messages[array_key_last($r->messages)]->content, true);

                return FakeProvider::tool('save_note', ['title' => 'Moy', 'content' => 'Keyingisi 30 000 km da', 'tags' => ['#Mashina']]);
            },
            FakeProvider::text('Saqlashni tasdiqlang'),
        );
        $conversation = $this->postJson('/api/v1/ai/conversations', [], $this->as($this->user))->json('data.id');
        $data = $this->postJson("/api/v1/ai/conversations/{$conversation}/messages", ['content' => 'Moy haqida nima yozgandim?'], $this->as($this->user))
            ->assertCreated()->json('data');

        $this->assertSame(['Mashina'], array_column($seen['data']['notes'], 'title'));
        $this->assertCount(1, $data['pending_actions']);
        $this->assertSame(2, Note::query()->count(), 'nothing saved before confirmation');

        $action = $data['pending_actions'][0]['id'];
        $this->postJson("/api/v1/ai/pending-actions/{$action}/confirm", [], $this->as($this->other))->assertNotFound();
        $this->postJson("/api/v1/ai/pending-actions/{$action}/confirm", [], $this->as($this->user))->assertOk();
        $saved = Note::query()->ownedBy($this->user)->where('title', 'Moy')->firstOrFail();
        $this->assertSame(['mashina'], $saved->tags);
        $this->assertSame('executed', AiPendingAction::query()->findOrFail($action)->status);
        $this->assertDatabaseHas('audit_logs', ['action' => 'note.created', 'user_id' => $this->user->id, 'actor' => 'ai']);
    }
}
