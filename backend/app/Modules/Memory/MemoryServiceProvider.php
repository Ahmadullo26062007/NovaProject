<?php

declare(strict_types=1);

namespace App\Modules\Memory;

use App\Modules\Memory\Models\Note;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Database\Eloquent\Relations\Relation;

/**
 * Personal notes, files and links (stage 19).
 */
final class MemoryServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'note' => Note::class,
        ]);
    }
}
