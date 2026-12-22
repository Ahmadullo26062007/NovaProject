<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Push;

use RuntimeException;

/**
 * Temporary failure (network, 429, 5xx, auth): the job retries later.
 */
final class PushUnavailable extends RuntimeException {}
