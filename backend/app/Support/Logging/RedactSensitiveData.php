<?php

declare(strict_types=1);

namespace App\Support\Logging;

use Illuminate\Log\Logger;
use Monolog\LogRecord;

/**
 * Logging "tap" (config/logging.php) that masks secrets in context and extra data
 * of every record before it is written.
 */
final class RedactSensitiveData
{
    public function __invoke(Logger $logger): void
    {
        $redactor = SensitiveDataRedactor::fromConfig();

        /** @var \Monolog\Logger $monolog */
        $monolog = $logger->getLogger();

        $monolog->pushProcessor(static fn (LogRecord $record): LogRecord => $record->with(
            context: $redactor->redact($record->context),
            extra: $redactor->redact($record->extra),
        ));
    }
}
