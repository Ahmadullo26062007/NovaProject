<?php

declare(strict_types=1);

namespace App\Modules\Sync\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Sync\Models\SyncMutation;
use App\Modules\Sync\Support\InternalDispatcher;
use App\Modules\Sync\Support\SyncEntities;
use App\Support\Models\SyncableModel;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

/**
 * POST /sync/push (DEVELOPMENT.md §8): applies offline mutations in order, each exactly once.
 *
 * Results: applied | duplicate | conflict | rejected. A conflict or rejection never loses data:
 * the client keeps its version and gets the server's to show both. Field-level merge needs no
 * server history: the client sends the values it started from (`base`); a field whose server
 * value still equals that base was not touched by anyone else and can take the client's value.
 */
final class ApplyMutations
{
    public function __construct(private readonly InternalDispatcher $dispatcher) {}

    /**
     * @param  list<array<string, mixed>>  $mutations  validated
     * @return list<array<string, mixed>>
     */
    public function __invoke(User $user, array $mutations, Request $request): array
    {
        $results = [];
        foreach ($mutations as $mutation) {
            $stored = SyncMutation::query()->where('user_id', $user->id)->where('id', $mutation['id'])->first();
            if ($stored !== null) {
                $results[] = $stored->result + ['replayed' => true];

                continue;
            }

            $result = ['id' => $mutation['id'], 'record_id' => $mutation['record_id']] + $this->apply($user, $mutation, $request);

            // Temporary server errors are not remembered: the client simply retries.
            if ($result['status'] !== 'error') {
                SyncMutation::query()->insertOrIgnore([
                    'id' => $mutation['id'],
                    'user_id' => $user->id,
                    'entity' => $mutation['entity'],
                    'op' => $mutation['op'],
                    'record_id' => $mutation['record_id'],
                    'status' => $result['status'],
                    'result' => json_encode($result, JSON_THROW_ON_ERROR),
                    'created_at' => now(),
                ]);
            }
            $results[] = $result;
        }

        return $results;
    }

    /**
     * @param  array<string, mixed>  $m
     * @return array<string, mixed>
     */
    private function apply(User $user, array $m, Request $request): array
    {
        if (isset(SyncEntities::DAY_VALUES[$m['entity']])) {
            return $this->applyDayValue($user, $m, $request);
        }
        if (! isset(SyncEntities::WRITABLE[$m['entity']])) {
            return $this->rejected('ENTITY_READ_ONLY');
        }

        [$path, $money] = SyncEntities::WRITABLE[$m['entity']];
        [$model, $resource] = SyncEntities::READABLE[$m['entity']];
        $data = array_diff_key((array) ($m['data'] ?? []), array_flip(SyncEntities::SERVER_FIELDS));

        /** @var SyncableModel|null $current */
        $current = $model::query()->withTrashed()->find($m['record_id']);
        if ($current !== null && $current->user_id !== $user->id) {
            return $this->rejected('ID_CONFLICT'); // someone else's id: reveal nothing
        }

        $server = fn () => $current === null ? null : (new $resource($current->fresh() ?? $current))->resolve($request);

        switch ($m['op']) {
            case 'create':
                if ($current !== null) {
                    return ['status' => 'duplicate', 'record' => $server()];
                }

                return $this->send($request, 'POST', $path, ['id' => $m['record_id']] + $data);

            case 'delete':
                if ($current === null || $current->trashed()) {
                    return ['status' => 'duplicate', 'record' => null];
                }

                return $this->send($request, 'DELETE', "{$path}/{$current->getKey()}");

            default: // update
                if ($current === null) {
                    return $this->rejected('NOT_FOUND');
                }
                if ($current->trashed()) {
                    return ['status' => 'conflict', 'reason' => 'deleted', 'server_record' => null];
                }
                if ($data === []) {
                    return ['status' => 'duplicate', 'record' => $server()];
                }

                $serverRecord = $server() ?? [];
                $base = (array) ($m['base'] ?? []);
                $stale = isset($m['base_revision']) && (int) $m['base_revision'] !== $current->revision;
                if ($stale && $base !== []) {
                    // Clients send whole forms: fields equal to where the edit started were not
                    // changed by the user and must not overwrite (or clash with) newer server values.
                    $data = array_filter($data, fn ($value, $field) => ! array_key_exists($field, $base) || ! $this->same($value, $base[$field]), ARRAY_FILTER_USE_BOTH);
                    if ($data === []) {
                        return ['status' => 'duplicate', 'record' => $serverRecord];
                    }
                }
                $clashes = $stale ? $this->clashes($data, $base, $serverRecord) : [];

                $discarded = [];
                if ($clashes !== []) {
                    // Money: server wins, the client is shown both versions.
                    if ($money) {
                        return ['status' => 'conflict', 'reason' => 'changed', 'fields' => $clashes, 'server_record' => $serverRecord];
                    }
                    // Planner/goals: last write wins by edit time. An older edit therefore never
                    // reopens a task/goal completed after it; its other fields still apply.
                    if (! $this->clientIsNewer($m, $current)) {
                        $discarded = $clashes;
                        $data = array_diff_key($data, array_flip($clashes));
                        if ($data === []) {
                            return ['status' => 'applied', 'record' => $serverRecord, 'discarded' => $discarded];
                        }
                    }
                }

                $result = $this->send($request, 'PATCH', "{$path}/{$current->getKey()}", $data);

                return $discarded === [] ? $result : $result + ['discarded' => $discarded];
        }
    }

    /**
     * Habit check-in made offline: PUT the absolute count for that day. The result record is the
     * day's log as the change feed serialises it (null when the count was 0 and the day removed).
     *
     * @param  array<string, mixed>  $m
     * @return array<string, mixed>
     */
    private function applyDayValue(User $user, array $m, Request $request): array
    {
        [$parentModel, $path] = SyncEntities::DAY_VALUES[$m['entity']];
        [$model, $resource] = SyncEntities::READABLE[$m['entity']];
        $data = (array) ($m['data'] ?? []);
        $date = $data['date'] ?? null;

        if ($m['op'] !== 'update') {
            return $this->rejected('ENTITY_READ_ONLY');
        }
        if (! is_string($date) || preg_match('/^\d{4}-\d{2}-\d{2}$/', $date) !== 1) {
            return $this->rejected('INVALID_DATE');
        }

        /** @var SyncableModel|null $parent */
        $parent = $parentModel::query()->withTrashed()->find($m['record_id']);
        if ($parent === null || $parent->user_id !== $user->id) {
            return $this->rejected('NOT_FOUND'); // someone else's habit looks the same as a missing one
        }
        if ($parent->trashed()) {
            return ['status' => 'conflict', 'reason' => 'deleted', 'server_record' => null];
        }

        $body = array_intersect_key($data, array_flip(['count', 'note']));
        $result = $this->send($request, 'PUT', strtr($path, ['{id}' => $parent->getKey(), '{date}' => $date]), $body);
        if ($result['status'] !== 'applied') {
            return $result;
        }

        $log = $model::query()->where('habit_id', $parent->getKey())->whereDate('logged_on', $date)->first();

        return ['status' => 'applied', 'record' => $log === null ? null : (new $resource($log))->resolve($request)];
    }

    /**
     * Fields both sides changed to different values.
     *
     * @param  array<string, mixed>  $data
     * @param  array<string, mixed>  $base
     * @param  array<string, mixed>  $server
     * @return list<string>
     */
    private function clashes(array $data, array $base, array $server): array
    {
        $clashes = [];
        foreach ($data as $field => $value) {
            $serverValue = $server[$field] ?? null;
            if ($this->same($serverValue, $value)) {
                continue; // already equal: nothing to decide
            }
            if (! array_key_exists($field, $base) || ! $this->same($serverValue, $base[$field])) {
                $clashes[] = (string) $field; // changed on the server too (or unknown base)
            }
        }

        return $clashes;
    }

    private function same(mixed $a, mixed $b): bool
    {
        // Normalise decimal strings ("150000" vs "150000.00") and timestamps written differently.
        $norm = function (mixed $v): mixed {
            if (is_string($v) && preg_match('/^-?\d+(\.\d+)?$/', $v) === 1) {
                return rtrim(rtrim(str_contains($v, '.') ? $v : $v.'.', '0'), '.');
            }
            if (is_string($v) && preg_match('/^\d{4}-\d\d-\d\dT/', $v) === 1) {
                return Carbon::parse($v)->utc()->format('Y-m-d H:i:s');
            }

            return $v;
        };

        return $norm($a) === $norm($b);
    }

    /**
     * @param  array<string, mixed>  $m
     */
    private function clientIsNewer(array $m, SyncableModel $current): bool
    {
        if (! isset($m['client_updated_at']) || $current->updated_at === null) {
            return false;
        }

        return Carbon::parse((string) $m['client_updated_at'])->gt($current->updated_at);
    }

    /**
     * @param  array<string, mixed>  $body
     * @return array<string, mixed>
     */
    private function send(Request $request, string $method, string $path, array $body = []): array
    {
        [$status, $json] = $this->dispatcher->dispatch($request, $method, $path, $body);

        return match (true) {
            $status === 204 => ['status' => 'applied', 'record' => null],
            $status >= 200 && $status < 300 => [
                'status' => ($status === 201 || $method !== 'POST') ? 'applied' : 'duplicate',
                'record' => $json['data'] ?? null,
            ],
            $status === 409 => ['status' => 'conflict', 'reason' => 'changed', 'server_record' => $json['error']['details']['server_record'] ?? null],
            $status >= 500 || $status === 429 => ['status' => 'error', 'error' => ['code' => $json['error']['code'] ?? 'SERVER_ERROR']],
            default => ['status' => 'rejected', 'error' => [
                'code' => $json['error']['code'] ?? 'REJECTED',
                'message' => $json['error']['message'] ?? null,
                'fields' => $json['error']['fields'] ?? (object) [],
            ]],
        };
    }

    /**
     * @return array<string, mixed>
     */
    private function rejected(string $code): array
    {
        return ['status' => 'rejected', 'error' => ['code' => $code, 'message' => __("sync.{$code}"), 'fields' => (object) []]];
    }
}
