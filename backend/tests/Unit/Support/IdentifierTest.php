<?php

declare(strict_types=1);

namespace Tests\Unit\Support;

use App\Modules\Identity\Enums\IdentifierType;
use App\Modules\Identity\Support\Identifier;
use InvalidArgumentException;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

final class IdentifierTest extends TestCase
{
    /**
     * @return array<string, array{string, string}>
     */
    public static function phones(): array
    {
        return [
            'international' => ['+998 90 123-45-67', '+998901234567'],
            'no plus' => ['998901234567', '+998901234567'],
            'local 9 digits' => ['90 123 45 67', '+998901234567'],
            'brackets' => ['(90) 123-45-67', '+998901234567'],
            'foreign' => ['+7 912 345 67 89', '+79123456789'],
        ];
    }

    #[DataProvider('phones')]
    public function test_phone_normalization(string $raw, string $expected): void
    {
        $id = Identifier::parse($raw);

        $this->assertSame(IdentifierType::Phone, $id->type);
        $this->assertSame($expected, $id->value);
    }

    public function test_email_is_lowercased_and_trimmed(): void
    {
        $this->assertSame('aziz@nova.uz', Identifier::parse('  Aziz@Nova.UZ ')->value);
    }

    public function test_invalid_values_are_rejected(): void
    {
        foreach (['abc', '123', '+0123456789', 'a@', '90-abc-45'] as $raw) {
            $this->assertNull(Identifier::tryParse($raw), $raw);
        }

        $this->expectException(InvalidArgumentException::class);
        Identifier::parse('not a phone');
    }

    public function test_masking(): void
    {
        $this->assertSame('a***z@nova.uz', Identifier::parse('aziz@nova.uz')->masked());
        $this->assertSame('a@nova.uz', Identifier::parse('ab@nova.uz')->masked());
        $this->assertSame('+99890*****67', Identifier::parse('+998901234567')->masked());
    }
}
