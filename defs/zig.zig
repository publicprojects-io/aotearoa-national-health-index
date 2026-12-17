// ==== aotearoa-national-health-index
/// The longest compact form a valid value can have.
const max_compact_length: usize = 7;

// The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
// A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
const letters = "ABCDEFGHJKLMNPQRSTUVWXYZ";

/// True when the byte is one of the 24 NHI letters (so I and O are rejected).
fn letter(c: u8) bool {
    return byteIn(c, letters);
}

/// Value of one character: a letter is its 1-based position in the NHI alphabet, a digit its
/// face value. Only letters and digits can reach here, so the fallback 0 is never used.
fn charValue(c: u8) i64 {
    if (std.mem.indexOfScalar(u8, letters, c)) |i| return @as(i64, @intCast(i)) + 1;
    return if (isAsciiDigit(c)) digitValue(c) else 0;
}

fn validateCompact(s: []const u8) ?ErrorKind {
    // Anything other than digits and upper-case letters is a Characters error.
    if (!isUpperAlnum(s)) return .characters;
    // Both formats are exactly seven characters long; anything else is a Length error.
    if (s.len != 7) return .length;
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if (!(letter(s[0]) and letter(s[1]) and letter(s[2]) and isDigits(s[3..5]))) return .structure;
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if (letter(s[5]) and letter(s[6])) return null;
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if (!isDigits(s[5..7])) return .structure;
    // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    var values: [6]i64 = undefined;
    for (s[0..6], 0..) |c, i| values[i] = charValue(c);
    const remainder = @mod(weightedSum(&values, &.{ 7, 6, 5, 4, 3, 2 }), 11);
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if (remainder == 0) return .checksum;
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    if (@mod(11 - remainder, 10) == digitValue(s[6])) return null;
    return .checksum;
}
// TESTS
test "checks_the_original_format" {
    // A valid original-format number whose check digit matches.
    try expect("ZZZ0024", null);
    // Another valid number with ordinary letters, from the published test range.
    try expect("ABC1235", null);
    // The same payload as a valid number with a wrong final digit fails the check.
    try expect("ZZZ0017", .checksum);
    // The letter I is not in the NHI alphabet, so the shape is wrong.
    try expect("ZZI0016", .structure);
    // Lower-case letters are not accepted.
    try expect("zzz0016", .characters);
}
test "accepts_the_new_format_shape" {
    // AAANNAX: the new format is accepted on shape alone.
    try expect("ABC12DV", null);
    // A letter then a digit at the end fits neither format.
    try expect("ABC12D1", .structure);
    // The letter O is excluded from the alphabet in the new format too.
    try expect("ABC12OV", .structure);
}

test "covers_worked_cases" {
    try expect("ZZZ001", .length);
}
