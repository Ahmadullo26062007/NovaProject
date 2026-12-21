<?php

declare(strict_types=1);

namespace App\Modules\Identity\Console;

use App\Modules\Identity\Models\DataExport;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Storage;

final class PruneDataExports extends Command
{
    protected $signature = 'nova:exports:prune';

    protected $description = 'Delete expired data export archives';

    public function handle(): int
    {
        $disk = Storage::disk(config('nova.account.export_disk'));

        DataExport::query()
            ->where('status', 'ready')
            ->where('expires_at', '<', now())
            ->lazyById(100)
            ->each(function (DataExport $export) use ($disk) {
                if ($export->file_path) {
                    $disk->delete($export->file_path);
                }
                $export->forceFill(['status' => 'expired', 'file_path' => null])->save();
            });

        return self::SUCCESS;
    }
}
