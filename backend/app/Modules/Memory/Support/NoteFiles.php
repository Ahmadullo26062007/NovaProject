<?php

declare(strict_types=1);

namespace App\Modules\Memory\Support;

use App\Modules\Identity\Models\User;
use App\Modules\Memory\Models\Note;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\Str;

/**
 * Where note files live (config nova.memory.files): notes/{user}/{uuid}.{ext} on a private disk.
 */
final class NoteFiles
{
    public const MP4_RECORDING = 'video/mp4';

    public function disk(): Filesystem
    {
        return Storage::disk((string) config('nova.memory.files.disk'));
    }

    /**
     * @return list<string>
     */
    public static function allowedMimes(): array
    {
        return [...config('nova.memory.files.voice'), ...config('nova.memory.files.document')];
    }

    /**
     * @return array{0: string, 1: string} [note type, stored MIME type]
     */
    public function classify(string $mime, ?string $kind): array
    {
        if ($mime === self::MP4_RECORDING && $kind === 'voice') {
            return ['voice', 'audio/mp4'];
        }

        return [in_array($mime, config('nova.memory.files.voice'), true) ? 'voice' : 'document', $mime];
    }

    public function store(User $user, UploadedFile $file): string
    {
        // Random name; the extension follows the detected type, never the client's file name.
        $extension = $file->extension() !== '' ? $file->extension() : 'bin';

        return (string) $file->storeAs("notes/{$user->id}", Str::uuid7().'.'.$extension, ['disk' => config('nova.memory.files.disk')]);
    }

    public function delete(?string $path): void
    {
        if ($path !== null && $path !== '') {
            $this->disk()->delete($path);
        }
    }

    public function deleteAll(string $userId): void
    {
        $this->disk()->deleteDirectory("notes/{$userId}");
    }

    public function usedBytes(User $user): int
    {
        return (int) Note::query()->withoutGlobalScopes()->where('user_id', $user->id)->whereNotNull('file_path')->sum('size_bytes');
    }

    public function quotaBytes(): int
    {
        return (int) config('nova.memory.files.quota_mb') * 1024 * 1024;
    }

    public function signedUrl(Note $note): string
    {
        return URL::temporarySignedRoute('notes.file.download', now()->addMinutes((int) config('nova.memory.files.url_minutes')), ['noteId' => $note->id]);
    }
}
