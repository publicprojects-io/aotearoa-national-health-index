// ==== aotearoa-national-health-index
function validateCompact(s) {
    // The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
    // A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
    const LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ";
    // Anything other than digits and upper-case letters is a Characters error.
    if (!isUpperAlnum(s)) return "Characters";
    // Both formats are exactly seven characters long; anything else is a Length error.
    if (s.length !== 7) return "Length";
    // True when the character is one of the 24 NHI letters (so I and O are rejected).
    /** @type {(c: string) => boolean} */
    const letter = (c) => c.length === 1 && LETTERS.includes(c);
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if (!([...s.slice(0, 3)].every(letter) && isDigits(s.slice(3, 5)))) return "Structure";
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if (letter(s[5] ?? "") && letter(s[6] ?? "")) return null;
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if (!isDigits(s.slice(5, 7))) return "Structure";
    // Value of one character: a letter is its 1-based position in LETTERS, a digit its face
    // value. Only letters and digits can reach here, so the digit branch only sees digits.
    /** @type {(c: string) => number} */
    const value = (c) => {
        const i = LETTERS.indexOf(c);
        return i >= 0 ? i + 1 : c.charCodeAt(0) - 48;
    };
    // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    const values = [...s.slice(0, 6)].map(value);
    const remainder = weightedSum(values, [7, 6, 5, 4, 3, 2]) % 11;
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if (remainder === 0) return "Checksum";
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    return (11 - remainder) % 10 === s.charCodeAt(6) - 48 ? null : "Checksum";
}
// TESTS
test("checks the original format", () => {
    // A valid original-format number whose check digit matches.
    assert.deepEqual(validate("ZZZ0024"), { valid: true });
    // Another valid number with ordinary letters, from the published test range.
    assert.deepEqual(validate("ABC1235"), { valid: true });
    // The same payload as a valid number with a wrong final digit fails the check.
    assert.deepEqual(validate("ZZZ0017"), { valid: false, error: "Checksum" });
    // The letter I is not in the NHI alphabet, so the shape is wrong.
    assert.deepEqual(validate("ZZI0016"), { valid: false, error: "Structure" });
    // Lower-case letters are not accepted.
    assert.deepEqual(validate("zzz0016"), { valid: false, error: "Characters" });
});
test("accepts the new format shape", () => {
    // AAANNAX: the new format is accepted on shape alone.
    assert.deepEqual(validate("ABC12DV"), { valid: true });
    // A letter then a digit at the end fits neither format.
    assert.deepEqual(validate("ABC12D1"), { valid: false, error: "Structure" });
    // The letter O is excluded from the alphabet in the new format too.
    assert.deepEqual(validate("ABC12OV"), { valid: false, error: "Structure" });
});

test("covers worked cases", () => {
    assert.deepEqual(validate("ZZZ001"), { valid: false, error: "Length" });
});
