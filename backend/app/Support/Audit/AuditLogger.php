<?php

declare(strict_types=1);

namespace App\Support\Audit;

use App\Support\Http\RequestId;
use App\Support\Logging\SensitiveDataRedactor;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Str;

/**
 * Writes the append-only audit trail. Secrets are redacted before storage.
 *
 *   $audit->record('auth.login', userId: $user->id, subject: $user);
 */
final class AuditLogger
{
    public const ACTOR_USER = 'user';

    public const ACTOR_AI = 'ai';

    public const ACTOR_SYSTEM = 'system';

    /**
     * @param  array<string, mixed>|null  $changes
     */
    public function record(
        string $action,
        ?string $userId = null,
        ?Model $subject = null,
        ?array $changes = null,
        string $actor = self::ACTOR_USER,
    ): AuditLog {
        $request = app()->runningInConsole() && ! app()->runningUnitTests() ? null : request();

        return AuditLog::query()->create([
            'user_id' => $userId,
            'actor' => $actor,
            'action' => $action,
            'subject_type' => $subject?->getMorphClass(),
            'subject_id' => $subject?->getKey(),
            'changes' => $changes === null ? null : SensitiveDataRedactor::fromConfig()->redact($changes),
            'ip_address' => $request?->ip(),
            'user_agent' => $request ? Str::limit((string) $request->userAgent(), 250, '') : null,
            'request_id' => $request ? RequestId::current() : null,
        ]);
    }
}
