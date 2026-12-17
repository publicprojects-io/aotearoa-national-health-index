// ==== aotearoa-national-health-index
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
// TESTS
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
