// ==== aotearoa-national-health-index
// EXAMPLE: "ZZZ0016"
/// Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original
/// format AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo
/// 11; a remainder of 0 cannot make a check digit and is never issued; otherwise the check is
/// 11 minus the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX,
/// ends in a check letter from a Modulus-23 sum; the mapping from that sum to the letter is not
/// confirmed against the HISO 10046 standard, so for that format only the shape is checked.
fn validate_compact(s: &str) -> Result<(), E> {
    // The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
    // A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
    const LETTERS: &[u8] = b"ABCDEFGHJKLMNPQRSTUVWXYZ";
    // Anything other than digits and upper-case letters is a Characters error.
    if !is_upper_alnum(s) {
        return Err(E::Characters);
    }
    // Both formats are exactly seven characters long; anything else is a Length error.
    if s.len() != 7 {
        return Err(E::Length);
    }
    let b = s.as_bytes();
    // True when the byte is one of the 24 NHI letters (so I and O are rejected).
    let letter = |c: u8| LETTERS.contains(&c);
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if !(b[..3].iter().all(|&c| letter(c)) && is_digits(&s[3..5])) {
        return Err(E::Structure);
    }
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if letter(b[5]) && letter(b[6]) {
        return Ok(());
    }
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if !is_digits(&s[5..7]) {
        return Err(E::Structure);
    }
    // Value of one character: a letter is its 1-based position in LETTERS, a digit its face
    // value. Only letters and digits can reach here, so the fallback 0 is never used.
    let value = |c: u8| match LETTERS.iter().position(|&l| l == c) {
        Some(i) => u32::try_from(i).unwrap_or(0) + 1,
        None => u32::from(c - b'0'),
    };
    // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    let values: Vec<u32> = b[..6].iter().map(|&c| value(c)).collect();
    let remainder = weighted_sum(&values, &[7, 6, 5, 4, 3, 2]) % 11;
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if remainder == 0 {
        return Err(E::Checksum);
    }
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    if (11 - remainder) % 10 == u32::from(b[6] - b'0') { Ok(()) } else { Err(E::Checksum) }
}
// TESTS
#[test]
fn checks_the_original_format() {
    // A valid original-format number whose check digit matches.
    assert_eq!(validate("ZZZ0024"), Ok(()));
    // Another valid number with ordinary letters, from the published test range.
    assert_eq!(validate("ABC1235"), Ok(()));
    // The same payload as a valid number with a wrong final digit fails the check.
    assert_eq!(validate("ZZZ0017"), Err(E::Checksum));
    // The letter I is not in the NHI alphabet, so the shape is wrong.
    assert_eq!(validate("ZZI0016"), Err(E::Structure));
    // Lower-case letters are not accepted.
    assert_eq!(validate("zzz0016"), Err(E::Characters));
}
#[test]
fn accepts_the_new_format_shape() {
    // AAANNAX: the new format is accepted on shape alone.
    assert_eq!(validate("ABC12DV"), Ok(()));
    // A letter then a digit at the end fits neither format.
    assert_eq!(validate("ABC12D1"), Err(E::Structure));
    // The letter O is excluded from the alphabet in the new format too.
    assert_eq!(validate("ABC12OV"), Err(E::Structure));
}

#[test]
fn covers_worked_cases() {
    assert_eq!(validate("ZZZ001"), Err(E::Length));
}
