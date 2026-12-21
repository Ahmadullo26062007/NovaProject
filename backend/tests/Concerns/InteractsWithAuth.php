<?php

declare(strict_types=1);

namespace Tests\Concerns;

use App\Modules\Identity\Jobs\DeliverOtp;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Str;

trait InteractsWithAuth
{
    /**
     * Code of the most recently queued OTP (requires Queue::fake()).
     */
    protected function lastOtp(): string
    {
        $job = Queue::pushed(DeliverOtp::class)->last();
        $this->assertNotNull($job, 'No OTP was queued.');

        return $job->code;
    }

    /**
     * @return array{id: string, platform: string, name: string}
     */
    protected function device(?string $id = null): array
    {
        return ['id' => $id ?? (string) Str::uuid7(), 'platform' => 'android', 'name' => 'Pixel 9'];
    }

    protected function wrongCode(string $code): string
    {
        return str_pad((string) (((int) $code + 1) % 1000000), 6, '0', STR_PAD_LEFT);
    }
}
