<?php

declare(strict_types=1);

namespace Tests\Feature\Foundation;

use App\Modules\Identity\Models\User;
use App\Support\Database\Syncable;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use Tests\TestCase;

final class RevisionTriggerTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        Schema::create('revision_probes', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('title');
            Syncable::columns($table);
        });
        Syncable::attachRevisionTrigger('revision_probes');
    }

    public function test_insert_and_update_get_strictly_increasing_revisions(): void
    {
        $user = User::factory()->create();
        $a = (string) Str::uuid7();
        $b = (string) Str::uuid7();

        DB::table('revision_probes')->insert([
            ['id' => $a, 'user_id' => $user->id, 'title' => 'A', 'revision' => 0],
            ['id' => $b, 'user_id' => $user->id, 'title' => 'B', 'revision' => 0],
        ]);

        $revA = $this->revision($a);
        $revB = $this->revision($b);
        $this->assertGreaterThan(0, $revA);
        $this->assertGreaterThan($revA, $revB);

        DB::table('revision_probes')->where('id', $a)->update(['title' => 'A2']);
        $this->assertGreaterThan($revB, $this->revision($a));
    }

    public function test_client_supplied_revision_is_ignored(): void
    {
        $user = User::factory()->create();
        $id = (string) Str::uuid7();

        DB::table('revision_probes')->insert(['id' => $id, 'user_id' => $user->id, 'title' => 'x', 'revision' => 0]);
        DB::table('revision_probes')->where('id', $id)->update(['revision' => 1]);

        $this->assertGreaterThan(1, $this->revision($id));
    }

    public function test_soft_delete_bumps_revision_for_tombstones(): void
    {
        $user = User::factory()->create();
        $id = (string) Str::uuid7();
        DB::table('revision_probes')->insert(['id' => $id, 'user_id' => $user->id, 'title' => 'x', 'revision' => 0]);
        $before = $this->revision($id);

        DB::table('revision_probes')->where('id', $id)->update(['deleted_at' => now()]);

        $this->assertGreaterThan($before, $this->revision($id));
    }

    private function revision(string $id): int
    {
        return (int) DB::table('revision_probes')->where('id', $id)->value('revision');
    }
}
