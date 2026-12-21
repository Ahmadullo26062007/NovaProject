<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools;

use App\Modules\Identity\Models\User;
use Illuminate\Validation\ValidationException;

/**
 * Never runs on the model's request: prepare() only validates and describes the change, which is stored as an
 * ai_pending_action. execute() runs after the user confirms, through the same Action the REST API uses.
 */
interface WriteTool extends AssistantTool
{
    /**
     * Validates ownership and business rules and normalizes the arguments. The returned payload has the same
     * shape as the arguments, so prepare(prepare(x)->payload) is stable (used again on confirm).
     *
     * @param  array<string, mixed>  $args  validated by rules()
     *
     * @throws ValidationException
     */
    public function prepare(User $user, array $args): PreparedAction;

    /**
     * @param  array<string, mixed>  $payload  output of prepare(), re-validated just before
     * @return array{type: string, id: string}
     *
     * @throws ValidationException
     */
    public function execute(User $user, array $payload): array;
}
