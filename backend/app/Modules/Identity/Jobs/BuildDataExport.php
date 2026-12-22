<?php

declare(strict_types=1);

namespace App\Modules\Identity\Jobs;

use App\Modules\Assistant\Models\AiConversation;
use App\Modules\Assistant\Models\AiMessage;
use App\Modules\Billing\Models\Subscription;
use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Models\GoalMilestone;
use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Models\HabitLog;
use App\Modules\Identity\Models\DataExport;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserSettings;
use App\Modules\Memory\Models\Note;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Models\Category;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\DebtPayment;
use App\Modules\Money\Models\RecurringTransaction;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Modules\Notifications\Models\Notification;
use App\Modules\Planner\Models\Reminder;
use App\Modules\Planner\Models\Task;
use App\Support\Money\Amount;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Support\Facades\Storage;
use RuntimeException;
use Throwable;
use ZipArchive;

/**
 * Builds a ZIP with all personal data of a user: one JSON file per dataset plus
 * transactions.csv. Money is exported as decimal strings, encrypted fields decrypted.
 */
final class BuildDataExport implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable;

    public int $tries = 2;

    public int $timeout = 600;

    /**
     * dataset => [model class, hidden attributes]
     *
     * @var array<string, class-string<Model>>
     */
    public const DATASETS = [
        'wallets' => Wallet::class,
        'categories' => Category::class,
        'transactions' => Transaction::class,
        'budgets' => Budget::class,
        'debts' => Debt::class,
        'debt_payments' => DebtPayment::class,
        'recurring_transactions' => RecurringTransaction::class,
        'tasks' => Task::class,
        'reminders' => Reminder::class,
        'goals' => Goal::class,
        'goal_milestones' => GoalMilestone::class,
        'habits' => Habit::class,
        'habit_logs' => HabitLog::class,
        'notes' => Note::class,
        'ai_conversations' => AiConversation::class,
        'ai_messages' => AiMessage::class,
        'notifications' => Notification::class,
        'subscriptions' => Subscription::class,
    ];

    public function __construct(public readonly string $exportId)
    {
        $this->afterCommit();
    }

    public function handle(): void
    {
        $export = DataExport::query()->findOrFail($this->exportId);
        $user = User::query()->findOrFail($export->user_id);
        $export->forceFill(['status' => 'processing'])->save();

        $disk = Storage::disk(config('nova.account.export_disk'));
        $path = "exports/{$user->id}/{$export->id}.zip";
        $disk->makeDirectory("exports/{$user->id}");
        $absolute = $disk->path($path);

        $zip = new ZipArchive;
        if ($zip->open($absolute, ZipArchive::CREATE | ZipArchive::OVERWRITE) !== true) {
            throw new RuntimeException('Cannot create export archive.');
        }

        $zip->addFromString('profile.json', $this->json([
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'locale' => $user->locale,
            'timezone' => $user->timezone,
            'base_currency' => $user->base_currency,
            'created_at' => $user->created_at?->toIso8601ZuluString(),
            'settings' => UserSettings::query()->find($user->id)?->toArray(),
        ]));

        foreach (self::DATASETS as $name => $class) {
            $rows = [];
            // Soft-deleted rows are excluded by the model's global scope.
            foreach ($class::query()->where('user_id', $user->id)->lazyById(500) as $model) {
                $rows[] = $this->present($model->attributesToArray());
            }
            $zip->addFromString("{$name}.json", $this->json($rows));

            if ($name === 'transactions') {
                $zip->addFromString('transactions.csv', $this->csv($rows));
            }
        }

        $temps = $this->addNoteFiles($zip, $user);

        $zip->addFromString('README.txt', "Kunim data export for {$user->id}\nGenerated: ".now()->toIso8601ZuluString()."\nAmounts are decimal strings in the given currency.\n");
        $zip->close();
        array_map(unlink(...), $temps);

        $export->forceFill([
            'status' => 'ready',
            'file_path' => $path,
            'size_bytes' => $disk->size($path),
            'expires_at' => now()->addHours((int) config('nova.account.export_ttl_hours')),
        ])->save();
    }

    /**
     * Voice and document notes travel with the export as files/{note id}.{ext} (notes.json points
     * there). Copied through temp files so any disk works and nothing is held in memory.
     *
     * @return list<string> temp files to remove once the archive is closed
     */
    private function addNoteFiles(ZipArchive $zip, User $user): array
    {
        $disk = Storage::disk(config('nova.memory.files.disk'));
        $temps = [];
        foreach (Note::query()->where('user_id', $user->id)->whereNotNull('file_path')->lazyById(200) as $note) {
            $path = (string) $note->file_path;
            $in = $disk->exists($path) ? $disk->readStream($path) : null;
            if (! is_resource($in)) {
                continue;
            }
            $temp = (string) tempnam(sys_get_temp_dir(), 'nova-export');
            $out = fopen($temp, 'wb');
            if ($out === false) {
                fclose($in);

                continue;
            }
            stream_copy_to_stream($in, $out);
            fclose($in);
            fclose($out);
            $zip->addFile($temp, self::exportedFileName($note->id, $path));
            $temps[] = $temp;
        }

        return $temps;
    }

    private static function exportedFileName(string $noteId, string $path): string
    {
        return 'files/'.$noteId.'.'.pathinfo($path, PATHINFO_EXTENSION);
    }

    public function failed(?Throwable $e): void
    {
        DataExport::query()->whereKey($this->exportId)->update(['status' => 'failed']);
    }

    /**
     * Replace *_minor integers with decimal strings and drop internal columns.
     *
     * @param  array<string, mixed>  $row
     * @return array<string, mixed>
     */
    private function present(array $row): array
    {
        unset($row['user_id'], $row['revision']);
        if (array_key_exists('file_path', $row)) {
            // Notes: the storage path is internal; point at the copy inside the archive instead.
            $row['file'] = is_string($row['file_path']) ? self::exportedFileName((string) $row['id'], $row['file_path']) : null;
            unset($row['file_path']);
        }
        $currency = is_string($row['currency'] ?? null) ? $row['currency'] : 'UZS';

        foreach ($row as $key => $value) {
            if (str_ends_with($key, '_minor') && is_int($value)) {
                unset($row[$key]);
                $row[substr($key, 0, -6)] = Amount::toDecimal($value, $currency);
            }
        }

        return $row;
    }

    private function json(mixed $data): string
    {
        return (string) json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    }

    /**
     * @param  list<array<string, mixed>>  $rows
     */
    private function csv(array $rows): string
    {
        $handle = fopen('php://temp', 'r+');
        $columns = ['id', 'occurred_at', 'type', 'amount', 'currency', 'wallet_id', 'transfer_wallet_id', 'category_id', 'note'];
        fputcsv($handle, $columns, escape: '');
        foreach ($rows as $row) {
            fputcsv($handle, array_map(fn ($c) => $this->cell($row[$c] ?? null), $columns), escape: '');
        }
        rewind($handle);

        return (string) stream_get_contents($handle);
    }

    /**
     * Spreadsheet-safe cell: values starting with = + - @ are prefixed so they are never evaluated as formulas.
     */
    private function cell(mixed $value): string
    {
        $text = is_scalar($value) ? (string) $value : '';

        return preg_match('/^[=+\-@\t\r]/', $text) === 1 && ! is_numeric($text) ? "'".$text : $text;
    }
}
