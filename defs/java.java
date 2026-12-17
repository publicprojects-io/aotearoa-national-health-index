// ==== aotearoa-national-health-index
// The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
// A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
private static final String LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ";
/** True when the character is one of the 24 NHI letters (so I and O are rejected). */
private static boolean letter(char c) {
    return LETTERS.indexOf(c) >= 0;
}
private static ErrorKind validateCompact(String s) {
    // Anything other than digits and upper-case letters is a Characters error.
    if (!isUpperAlnum(s)) {
        return ErrorKind.CHARACTERS;
    }
    // Both formats are exactly seven characters long; anything else is a Length error.
    if (s.length() != 7) {
        return ErrorKind.LENGTH;
    }
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if (!(letter(s.charAt(0)) && letter(s.charAt(1)) && letter(s.charAt(2)) && isDigits(s.substring(3, 5)))) {
        return ErrorKind.STRUCTURE;
    }
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if (letter(s.charAt(5)) && letter(s.charAt(6))) {
        return null;
    }
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if (!isDigits(s.substring(5, 7))) {
        return ErrorKind.STRUCTURE;
    }
    // Value of one character: a letter is its 1-based position in LETTERS, a digit its face
    // value. Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    int[] values = new int[6];
    for (int i = 0; i < 6; i++) {
        char c = s.charAt(i);
        int position = LETTERS.indexOf(c);
        values[i] = position >= 0 ? position + 1 : c - '0';
    }
    int remainder = weightedSum(values, new int[] {7, 6, 5, 4, 3, 2}) % 11;
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if (remainder == 0) {
        return ErrorKind.CHECKSUM;
    }
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    return (11 - remainder) % 10 == s.charAt(6) - '0' ? null : ErrorKind.CHECKSUM;
}
// TESTS
@Test
void checksTheOriginalFormat() {
    // A valid original-format number whose check digit matches.
    expect("ZZZ0024", null);
    // Another valid number with ordinary letters, from the published test range.
    expect("ABC1235", null);
    // The same payload as a valid number with a wrong final digit fails the check.
    expect("ZZZ0017", ErrorKind.CHECKSUM);
    // The letter I is not in the NHI alphabet, so the shape is wrong.
    expect("ZZI0016", ErrorKind.STRUCTURE);
    // Lower-case letters are not accepted.
    expect("zzz0016", ErrorKind.CHARACTERS);
}
@Test
void acceptsTheNewFormatShape() {
    // AAANNAX: the new format is accepted on shape alone.
    expect("ABC12DV", null);
    // A letter then a digit at the end fits neither format.
    expect("ABC12D1", ErrorKind.STRUCTURE);
    // The letter O is excluded from the alphabet in the new format too.
    expect("ABC12OV", ErrorKind.STRUCTURE);
}

@Test
void coversWorkedCases() {
    expect("ZZZ001", ErrorKind.LENGTH);
}
