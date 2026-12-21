<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools;

use App\Modules\Identity\Models\User;

/**
 * Runs immediately; reads only the given user's data and returns a minimal, PII-free projection.
 */
interface ReadTool extends AssistantTool
{
    /**
     * @param  array<string, mixed>  $args  validated
     * @return array<string, mixed>
     */
    public function run(User $user, array $args): array;
}
