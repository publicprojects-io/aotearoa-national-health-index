<?php

declare(strict_types=1);

namespace PublicProjects\AotearoaNationalHealthIndex\Tests;

use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;
use PublicProjects\AotearoaNationalHealthIndex\ErrorKind;
use PublicProjects\AotearoaNationalHealthIndex\IdentifierException;
use PublicProjects\AotearoaNationalHealthIndex\AotearoaNationalHealthIndex;

final class AotearoaNationalHealthIndexTest extends TestCase
{
    /**
     * Every worked example in spec/index.md, with its documented result (null when valid).
     *
     * @return list<array{string, ?ErrorKind}>
     */
    public static function worked(): array
    {
        return [
            ['ZZZ0016', null],
            ['ZZZ0024', null],
            ['ABC1235', null],
            ['ZZZ0017', ErrorKind::Checksum],
            ['ZZI0016', ErrorKind::Structure],
            ['zzz0016', ErrorKind::Characters],
            ['ABC12DV', null],
            ['ABC12D1', ErrorKind::Structure],
            ['ABC12OV', ErrorKind::Structure],
            ['ZZZ001', ErrorKind::Length],
            ['§ZZ0016', ErrorKind::Characters],
        ];
    }

    /**
     * Asserts the result of validate for one value; a null expected kind means valid.
     */
    private function expect(string $value, ?ErrorKind $expected): void
    {
        self::assertSame($expected, AotearoaNationalHealthIndex::validate($value), $value);
    }

    public function testExampleIsValidAndEveryConstructorAgrees(): void
    {
        $this->expect('ZZZ0016', null);
        self::assertTrue(AotearoaNationalHealthIndex::isValid('ZZZ0016'));
        $id = AotearoaNationalHealthIndex::parse('ZZZ0016');
        self::assertSame(AotearoaNationalHealthIndex::compact('ZZZ0016'), $id->value());
        self::assertSame('ZZZ0016', $id->value());
        self::assertSame($id->value(), (string) $id);
        $again = AotearoaNationalHealthIndex::tryParse('ZZZ0016');
        self::assertNotNull($again);
        self::assertTrue($id->equals($again));
        self::assertTrue($id->equals(AotearoaNationalHealthIndex::parse(AotearoaNationalHealthIndex::compact('ZZZ0016'))));
        self::assertFalse($id->equals($id->value()));
        self::assertSame('"ZZZ0016"', json_encode($id, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
    }

    #[DataProvider('worked')]
    public function testWorkedExamples(string $value, ?ErrorKind $expected): void
    {
        $this->expect($value, $expected);
        self::assertSame($expected === null, AotearoaNationalHealthIndex::isValid($value));
        if ($expected === null) {
            self::assertSame(AotearoaNationalHealthIndex::compact($value), AotearoaNationalHealthIndex::parse($value)->value());
        } else {
            try {
                AotearoaNationalHealthIndex::parse($value);
                self::fail('parse accepted an invalid value');
            } catch (IdentifierException $e) {
                self::assertSame($expected, $e->kind());
            }
            self::assertNull(AotearoaNationalHealthIndex::tryParse($value));
        }
    }

    #[DataProvider('worked')]
    public function testCompactIsIdempotent(string $value, ?ErrorKind $expected): void
    {
        $once = AotearoaNationalHealthIndex::compact($value);
        self::assertSame($once, AotearoaNationalHealthIndex::compact($once));
        $this->expect($once, $expected);
    }

    public function testValidationIsTotal(): void
    {
        $chars = preg_split('//u', 'ZZZ0016', -1, PREG_SPLIT_NO_EMPTY);
        self::assertIsArray($chars);
        $n = count($chars);
        $values = [];
        for ($i = 0; $i < $n; $i++) {
            foreach (['é', '€', '𝟘', "\0", 'a', 'Z', '-', ' '] as $replacement) {
                $copy = $chars;
                $copy[$i] = $replacement;
                $values[] = implode('', $copy);
            }
        }
        for ($i = 0; $i + 1 < $n; $i++) {
            foreach (['é', 'ß', 'Ñ', '𝟘'] as $replacement) {
                $values[] = implode('', array_slice($chars, 0, $i)) . $replacement . implode('', array_slice($chars, $i + 2));
            }
        }
        for ($k = 0; $k < 40; $k++) {
            foreach (['0', '9', 'A', 'é', '€', '§'] as $c) {
                $values[] = str_repeat($c, $k);
            }
        }
        // Invalid UTF-8 is a PHP string too.
        $values[] = "\xff\xfe";
        foreach ($values as $value) {
            $result = AotearoaNationalHealthIndex::validate($value);
            self::assertSame($result === null, AotearoaNationalHealthIndex::isValid($value));
            $once = AotearoaNationalHealthIndex::compact($value);
            self::assertSame($once, AotearoaNationalHealthIndex::compact($once));
            self::assertSame($result, AotearoaNationalHealthIndex::validate($once));
        }
    }

    public function testErrorsNameTheRuleAndNeverEchoTheInput(): void
    {
        $this->expect('§ZZ0016', ErrorKind::Characters);
        try {
            AotearoaNationalHealthIndex::parse('§ZZ0016');
            self::fail('parse accepted an invalid value');
        } catch (IdentifierException $e) {
            self::assertSame(ErrorKind::Characters, $e->kind());
            self::assertSame(ErrorKind::Characters->description(), $e->getMessage());
            self::assertStringNotContainsString('§', $e->getMessage());
        }
        self::assertSame('the check digit or check letter does not match', ErrorKind::Checksum->description());
        self::assertSame(
            [ErrorKind::Characters, ErrorKind::Length, ErrorKind::Checksum, ErrorKind::Date, ErrorKind::Structure],
            ErrorKind::cases(),
        );
        foreach (ErrorKind::cases() as $kind) {
            self::assertSame($kind->name, $kind->value);
        }
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    public function testChecksTheOriginalFormat(): void
    {
        // A valid original-format number whose check digit matches.
        $this->expect('ZZZ0024', null);
        // Another valid number with ordinary letters, from the published test range.
        $this->expect('ABC1235', null);
        // The same payload as a valid number with a wrong final digit fails the check.
        $this->expect('ZZZ0017', ErrorKind::Checksum);
        // The letter I is not in the NHI alphabet, so the shape is wrong.
        $this->expect('ZZI0016', ErrorKind::Structure);
        // Lower-case letters are not accepted.
        $this->expect('zzz0016', ErrorKind::Characters);
    }

    public function testAcceptsTheNewFormatShape(): void
    {
        // AAANNAX: the new format is accepted on shape alone.
        $this->expect('ABC12DV', null);
        // A letter then a digit at the end fits neither format.
        $this->expect('ABC12D1', ErrorKind::Structure);
        // The letter O is excluded from the alphabet in the new format too.
        $this->expect('ABC12OV', ErrorKind::Structure);
    }

    public function testCoversWorkedCases(): void
    {
        $this->expect('ZZZ001', ErrorKind::Length);
    }
}
