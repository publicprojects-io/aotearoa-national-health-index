// ==== aotearoa-national-health-index
// The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
// A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
static const char LETTERS[] = "ABCDEFGHJKLMNPQRSTUVWXYZ";
// True when the byte is one of the 24 NHI letters (so I and O are rejected).
static bool letter(char c) {
    return byte_in(c, LETTERS);
}
// Value of one character: a letter is its 1-based position in LETTERS, a digit its face
// value. Only letters and digits can reach here, so the fallback 0 is never used.
static uint32_t char_value(char c) {
    for (size_t i = 0; LETTERS[i] != '\0'; i++) {
        if (LETTERS[i] == c) {
            return (uint32_t)i + 1;
        }
    }
    return (uint32_t)(unsigned char)((unsigned char)c - '0');
}
static E validate_compact(const char *s, size_t n) {
    // Anything other than digits and upper-case letters is a Characters error.
    if (!is_upper_alnum(s, n)) {
        return E_CHARACTERS;
    }
    // Both formats are exactly seven characters long; anything else is a Length error.
    if (n != 7) {
        return E_LENGTH;
    }
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if (!(letter(s[0]) && letter(s[1]) && letter(s[2]) && is_digits(s + 3, 2))) {
        return E_STRUCTURE;
    }
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if (letter(s[5]) && letter(s[6])) {
        return E_OK;
    }
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if (!is_digits(s + 5, 2)) {
        return E_STRUCTURE;
    }
    // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    uint32_t values[6];
    for (size_t i = 0; i < 6; i++) {
        values[i] = char_value(s[i]);
    }
    uint32_t remainder = weighted_sum(values, 6, (const uint32_t[]){7, 6, 5, 4, 3, 2}, 6) % 11;
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if (remainder == 0) {
        return E_CHECKSUM;
    }
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    if ((11 - remainder) % 10 == (uint32_t)(s[6] - '0')) {
        return E_OK;
    }
    return E_CHECKSUM;
}
// TESTS
static void test_checks_the_original_format(void) {
    // A valid original-format number whose check digit matches.
    expect("ZZZ0024", E_OK);
    // Another valid number with ordinary letters, from the published test range.
    expect("ABC1235", E_OK);
    // The same payload as a valid number with a wrong final digit fails the check.
    expect("ZZZ0017", E_CHECKSUM);
    // The letter I is not in the NHI alphabet, so the shape is wrong.
    expect("ZZI0016", E_STRUCTURE);
    // Lower-case letters are not accepted.
    expect("zzz0016", E_CHARACTERS);
}
static void test_accepts_the_new_format_shape(void) {
    // AAANNAX: the new format is accepted on shape alone.
    expect("ABC12DV", E_OK);
    // A letter then a digit at the end fits neither format.
    expect("ABC12D1", E_STRUCTURE);
    // The letter O is excluded from the alphabet in the new format too.
    expect("ABC12OV", E_STRUCTURE);
}

static void test_covers_worked_cases(void) {
    expect("ZZZ001", E_LENGTH);
}
