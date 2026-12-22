<?php

declare(strict_types=1);

namespace Tests\Feature\Notifications;

use App\Modules\Notifications\Push\PushMessage;
use App\Modules\Notifications\Push\PushReport;
use App\Modules\Notifications\Push\PushSender;
use App\Modules\Notifications\Push\PushUnavailable;

/**
 * Test double: records pushes; tokens in $invalid are reported as gone.
 */
final class RecordingPushSender implements PushSender
{
    /** @var list<array{message: PushMessage, tokens: list<string>}> */
    public array $sent = [];

    /** @var list<string> */
    public array $invalid = [];

    public bool $down = false;

    public function name(): string
    {
        return 'recording';
    }

    public function send(PushMessage $message, array $tokens): PushReport
    {
        if ($this->down) {
            throw new PushUnavailable('down');
        }
        $this->sent[] = ['message' => $message, 'tokens' => $tokens];
        $invalid = array_values(array_intersect($tokens, $this->invalid));

        return new PushReport(count($tokens) - count($invalid), $invalid);
    }

    /**
     * @return list<string>
     */
    public function titles(): array
    {
        return array_map(fn ($s) => $s['message']->title, $this->sent);
    }
}
