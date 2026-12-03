<?php

declare(strict_types=1);

namespace PublicProjects\AotearoaNationalHealthIndex;

use JsonSerializable;
use Stringable;

/**
 * A National Health Index (NHI) Number (New Zealand) that has passed validate(), held in its
 * compact form, together with the static methods that validate one.
 *
 * National Health Index (NHI) Number (Aotearoa). Seven upper-case characters. Letters omit I and O
 * and count A=1 to Z=24. The original format AAANNNC ends in a check digit: the first six values
 * times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0 cannot make a check digit and is never
 * issued; otherwise the check is 11 minus the remainder, with 10 written as 0. The format issued
 * from July 2026, AAANNAX, ends in a check letter from a Modulus-23 sum; the mapping from that sum
 * to the letter is not confirmed against the HISO 10046 standard, so for that format only the shape
 * is checked.
 *
 * The constructor is private: the only ways to make a value are parse() and tryParse(), and both
 * validate first, so holding one proves the value is well formed. Equality uses the compact
 * form, so two spellings of the same identifier are equal.
 *
 * Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
 * that passes is well formed; it does not prove that the identifier was issued.
 *
 * This package is the PHP twin of the Rust crate aotearoa-national-health-index: same rules, same
 * error kinds, same worked examples. The contract is in spec/index.md.
 *
 * ```php
 * AotearoaNationalHealthIndex::validate('ZZZ0016'); // null
 * AotearoaNationalHealthIndex::parse('ZZZ0016')->value(); // 'ZZZ0016'
 * ```
 */
final class AotearoaNationalHealthIndex implements JsonSerializable, Stringable
{
    private function __construct(private readonly string $value)
    {
    }

    /**
     * Validates a National Health Index (NHI) Number (New Zealand). The value is first reduced to
     * its compact() form; the rules then run in order and the first one broken is returned. The
     * errors this identifier can report, in that order:
     *
     * - ErrorKind::Characters: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
     * - ErrorKind::Length: too few or too many characters once separators are removed.
     * - ErrorKind::Structure: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
     * - ErrorKind::Checksum: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
     *
     * @param string $value the identifier as typed or stored, with or without separators
     * @return ErrorKind|null null when every rule passes, otherwise the first rule broken. A
     *     passing value is well formed; it is not proof that the identifier was issued.
     */
    public static function validate(string $value): ?ErrorKind
    {
        // Separators are removed first, then the identifier's own rules run on what remains.
        return self::validateCompact(self::compactUnchecked($value));
    }

    /**
     * True when validate() accepts the identifier.
     *
     * @param string $value the identifier as typed or stored
     */
    public static function isValid(string $value): bool
    {
        return self::validate($value) === null;
    }

    /**
     * The identifier with its separators (space, dot, dash, slash) removed; nothing else is
     * touched.
     *
     * validate() calls this first, and AotearoaNationalHealthIndex stores its result. It never fails on a string:
     * validation, not normalization, decides whether a value is acceptable. Applying it twice
     * gives the same result as applying it once.
     *
     * @param string $value the identifier as typed or stored
     */
    public static function compact(string $value): string
    {
        return self::compactUnchecked($value);
    }

    /**
     * Validates the identifier and keeps its compact() form.
     *
     * @param string $value the identifier as typed or stored
     * @throws IdentifierException naming the first rule broken
     */
    public static function parse(string $value): self
    {
        $error = self::validate($value);
        if ($error !== null) {
            throw new IdentifierException($error);
        }
        return new self(self::compactUnchecked($value));
    }

    /**
     * Like parse(), but returns null instead of throwing for an invalid value.
     *
     * @param string $value the identifier as typed or stored
     */
    public static function tryParse(string $value): ?self
    {
        return self::isValid($value) ? new self(self::compactUnchecked($value)) : null;
    }

    /**
     * The identifier in its compact() form.
     */
    public function value(): string
    {
        return $this->value;
    }

    /**
     * True when $other is a AotearoaNationalHealthIndex holding the same compact form.
     */
    public function equals(mixed $other): bool
    {
        return $other instanceof self && $other->value === $this->value;
    }

    /**
     * The compact() form, without separators.
     */
    public function __toString(): string
    {
        return $this->value;
    }

    /**
     * The compact() form, so json_encode() writes the identifier as a string.
     */
    public function jsonSerialize(): string
    {
        return $this->value;
    }

    // -----------------------------------------------------------------------------------------
    // The validator. It receives the compact form and applies the scheme's rules in order,
    // returning the first rule broken, or null when every rule passes. It returns exactly what
    // the Rust crate's validator returns for the same input.

    private static function validateCompact(string $s): ?ErrorKind
    {
        // The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
        // A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
        $letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
        // Anything other than digits and upper-case letters is a Characters error.
        if (!self::isUpperAlnum($s)) {
            return ErrorKind::Characters;
        }
        // Both formats are exactly seven characters long; anything else is a Length error.
        if (strlen($s) !== 7) {
            return ErrorKind::Length;
        }
        // True when the byte is one of the 24 NHI letters (so I and O are rejected).
        $letter = static fn (string $c): bool => str_contains($letters, $c);
        // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
        // character class here, or an I or O, is a Structure error.
        if (!($letter($s[0]) && $letter($s[1]) && $letter($s[2]) && self::isDigits(substr($s, 3, 2)))) {
            return ErrorKind::Structure;
        }
        // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
        // is unconfirmed, so the shape alone is accepted and no check is applied.
        if ($letter($s[5]) && $letter($s[6])) {
            return null;
        }
        // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
        // digit) are digits. A mix such as one letter and one digit fits neither format.
        if (!self::isDigits(substr($s, 5, 2))) {
            return ErrorKind::Structure;
        }
        // Value of one character: a letter is its 1-based position in the alphabet, a digit its
        // face value. Only letters and digits can reach here.
        $values = [];
        for ($i = 0; $i < 6; $i++) {
            $position = strpos($letters, $s[$i]);
            $values[] = $position === false ? ord($s[$i]) - 0x30 : $position + 1;
        }
        // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
        $remainder = self::weightedSum($values, [7, 6, 5, 4, 3, 2]) % 11;
        // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
        // never issued, so this is reported as a Checksum error.
        if ($remainder === 0) {
            return ErrorKind::Checksum;
        }
        // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
        // must equal the last digit, else a Checksum error.
        return (11 - $remainder) % 10 === ord($s[6]) - 0x30 ? null : ErrorKind::Checksum;
    }

    /**
     * Separators removed; see compact().
     */
    private static function compactUnchecked(string $value): string
    {
        return self::stripSeparators($value);
    }

    // -----------------------------------------------------------------------------------------
    // Private helpers. Each identifier package carries its own copy of the helpers it uses, so
    // the packages share no code and have no dependencies.

    /**
     * The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
     */
    private static function stripSeparators(string $value): string
    {
        return str_replace([' ', '.', '-', '/'], '', $value);
    }

    /**
     * True when $s is non-empty and every byte is an ASCII digit.
     */
    private static function isDigits(string $s): bool
    {
        $n = strlen($s);
        if ($n === 0) {
            return false;
        }
        for ($i = 0; $i < $n; $i++) {
            $b = ord($s[$i]);
            if ($b < 0x30 || $b > 0x39) {
                return false;
            }
        }
        return true;
    }

    /**
     * True when $s is non-empty and every byte is an ASCII digit or upper-case letter.
     */
    private static function isUpperAlnum(string $s): bool
    {
        $n = strlen($s);
        if ($n === 0) {
            return false;
        }
        for ($i = 0; $i < $n; $i++) {
            $b = ord($s[$i]);
            if (!(($b >= 0x30 && $b <= 0x39) || ($b >= 0x41 && $b <= 0x5A))) {
                return false;
            }
        }
        return true;
    }

    /**
     * The sum of each digit times its weight, over as many digits as there are weights.
     *
     * @param list<int> $digits
     * @param list<int> $weights
     */
    private static function weightedSum(array $digits, array $weights): int
    {
        $sum = 0;
        $n = min(count($digits), count($weights));
        for ($i = 0; $i < $n; $i++) {
            $sum += $digits[$i] * $weights[$i];
        }
        return $sum;
    }
}
