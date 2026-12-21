<?php

declare(strict_types=1);

namespace Tests\Unit\Support;

use App\Support\Logging\SensitiveDataRedactor;
use PHPUnit\Framework\TestCase;

final class SensitiveDataRedactorTest extends TestCase
{
    public function test_masks_sensitive_keys_recursively_and_case_insensitively(): void
    {
        $redactor = new SensitiveDataRedactor(['password', 'token', 'otp']);

        $result = $redactor->redact([
            'email' => 'a@b.uz',
            'Password' => 'secret',
            'device' => ['name' => 'Pixel', 'TOKEN' => 'abc'],
            'items' => [['otp' => '123456', 'amount' => '1']],
        ]);

        $this->assertSame([
            'email' => 'a@b.uz',
            'Password' => SensitiveDataRedactor::MASK,
            'device' => ['name' => 'Pixel', 'TOKEN' => SensitiveDataRedactor::MASK],
            'items' => [['otp' => SensitiveDataRedactor::MASK, 'amount' => '1']],
        ], $result);
    }
}
