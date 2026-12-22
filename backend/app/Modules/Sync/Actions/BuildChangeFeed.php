<?php

declare(strict_types=1);

namespace App\Modules\Sync\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Sync\Support\FeedCursor;
use App\Modules\Sync\Support\SyncEntities;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * GET /sync/changes: everything of this user written after the cursor, oldest first.
 *
 * Only rows whose writing transaction is older than the oldest still-running transaction
 * (pg_snapshot_xmin) are returned: those can never change their position any more, so the
 * cursor never jumps over a row a slow transaction commits later. Soft-deleted rows are
 * tombstones.
 */
final class BuildChangeFeed
{
    /**
     * @return array{changes: array<string, list<array<string, mixed>>>, deleted: array<string, list<string>>, next_since: string, has_more: bool}
     */
    public function __invoke(User $user, FeedCursor $since, int $limit, Request $request): array
    {
        $snapshot = DB::selectOne(
            'SELECT pg_snapshot_xmin(pg_current_snapshot())::text::bigint AS xmin, pg_current_xact_id_if_assigned()::text::bigint AS own'
        );
        $horizon = (int) $snapshot->xmin;
        // Our own (uncommitted) writes are visible to us and safe to include.
        $own = $snapshot->own === null ? -1 : (int) $snapshot->own;

        $rows = [];
        foreach (SyncEntities::READABLE as $entity => [$model, $resource, $relations]) {
            $found = $model::query()->withTrashed()->with($relations)
                ->where('user_id', $user->id)
                ->whereRaw('(revision_xid, revision) > (?, ?)', [$since->xid, $since->revision])
                ->where(fn ($q) => $q->where('revision_xid', '<', $horizon)->orWhere('revision_xid', $own))
                ->orderBy('revision_xid')->orderBy('revision')
                ->limit($limit + 1)
                ->get();
            foreach ($found as $record) {
                $rows[] = [(int) $record->getAttribute('revision_xid'), (int) $record->revision, $entity, $record, $resource];
            }
        }

        usort($rows, fn ($a, $b) => [$a[0], $a[1]] <=> [$b[0], $b[1]]);
        $hasMore = count($rows) > $limit;
        $page = array_slice($rows, 0, $limit);

        $changes = [];
        $deleted = [];
        $next = $since;
        foreach ($page as [$xid, $revision, $entity, $record, $resource]) {
            $next = new FeedCursor($xid, $revision);
            if ($record->deleted_at !== null) {
                $deleted[$entity][] = (string) $record->getKey();
            } else {
                $changes[$entity][] = (new $resource($record))->resolve($request);
            }
        }

        return [
            'changes' => $changes,
            'deleted' => $deleted,
            'next_since' => (string) $next,
            'has_more' => $hasMore,
        ];
    }
}
