<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools;

/**
 * A capability the model may call. The model never supplies user_id: the server binds every call to the
 * authenticated user, and rules() is the complete allowlist of argument names (unknown keys are rejected).
 */
interface AssistantTool
{
    public function name(): string;

    /** Instructions for the model (English, like the system prompt). */
    public function description(): string;

    /**
     * JSON schema of the arguments, shown to the model.
     *
     * @return array<string, mixed>
     */
    public function schema(): array;

    /**
     * Laravel validation rules — the authoritative check, run on every call and again on confirm.
     *
     * @return array<string, mixed>
     */
    public function rules(): array;
}
