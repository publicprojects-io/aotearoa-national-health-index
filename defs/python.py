# ==== aotearoa-national-health-index
def _validate_compact(s: str) -> ErrorKind | None:
    # The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
    # A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
    letters = "ABCDEFGHJKLMNPQRSTUVWXYZ"
    # Anything other than digits and upper-case letters is a Characters error.
    if not _is_upper_alnum(s):
        return ErrorKind.CHARACTERS
    # Both formats are exactly seven characters long; anything else is a Length error.
    if len(s) != 7:
        return ErrorKind.LENGTH

    # True when the character is one of the 24 NHI letters (so I and O are rejected).
    def letter(c: str) -> bool:
        return c in letters

    # Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    # character class here, or an I or O, is a Structure error.
    if not (all(letter(c) for c in s[:3]) and _is_digits(s[3:5])):
        return ErrorKind.STRUCTURE
    # New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    # is unconfirmed, so the shape alone is accepted and no check is applied.
    if letter(s[5]) and letter(s[6]):
        return None
    # Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    # digit) are digits. A mix such as one letter and one digit fits neither format.
    if not _is_digits(s[5:7]):
        return ErrorKind.STRUCTURE

    # Value of one character: a letter is its 1-based position in the alphabet, a digit its
    # face value. Only letters and digits can reach here.
    def value(c: str) -> int:
        i = letters.find(c)
        return i + 1 if i >= 0 else ord(c) - 48

    # Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    values = [value(c) for c in s[:6]]
    remainder = _weighted_sum(values, [7, 6, 5, 4, 3, 2]) % 11
    # A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    # never issued, so this is reported as a Checksum error.
    if remainder == 0:
        return ErrorKind.CHECKSUM
    # The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    # must equal the last digit, else a Checksum error.
    return None if (11 - remainder) % 10 == ord(s[6]) - 48 else ErrorKind.CHECKSUM
# TESTS
def test_checks_the_original_format() -> None:
    # A valid original-format number whose check digit matches.
    expect("ZZZ0024", None)
    # Another valid number with ordinary letters, from the published test range.
    expect("ABC1235", None)
    # The same payload as a valid number with a wrong final digit fails the check.
    expect("ZZZ0017", ErrorKind.CHECKSUM)
    # The letter I is not in the NHI alphabet, so the shape is wrong.
    expect("ZZI0016", ErrorKind.STRUCTURE)
    # Lower-case letters are not accepted.
    expect("zzz0016", ErrorKind.CHARACTERS)


def test_accepts_the_new_format_shape() -> None:
    # AAANNAX: the new format is accepted on shape alone.
    expect("ABC12DV", None)
    # A letter then a digit at the end fits neither format.
    expect("ABC12D1", ErrorKind.STRUCTURE)
    # The letter O is excluded from the alphabet in the new format too.
    expect("ABC12OV", ErrorKind.STRUCTURE)


def test_covers_worked_cases() -> None:
    expect("ZZZ001", ErrorKind.LENGTH)
