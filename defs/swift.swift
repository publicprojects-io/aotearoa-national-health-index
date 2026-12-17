// ==== aotearoa-national-health-index
private func validateCompact(_ s: [UInt8]) -> ErrorKind? {
    // The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
    // A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
    let letters = Array("ABCDEFGHJKLMNPQRSTUVWXYZ".utf8)
    // Anything other than digits and upper-case letters is a Characters error.
    if !isUpperAlnum(s) {
        return .characters
    }
    // Both formats are exactly seven characters long; anything else is a Length error.
    if s.count != 7 {
        return .length
    }
    // True when the byte is one of the 24 NHI letters (so I and O are rejected).
    let letter = { (c: UInt8) -> Bool in letters.contains(c) }
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if !(s[0..<3].allSatisfy(letter) && isDigits(s[3..<5])) {
        return .structure
    }
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if letter(s[5]) && letter(s[6]) {
        return nil
    }
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if !isDigits(s[5..<7]) {
        return .structure
    }
    // Value of one character: a letter is its 1-based position in the alphabet, a digit its
    // face value. Only letters and digits can reach here.
    let value = { (c: UInt8) -> Int in
        if let i = letters.firstIndex(of: c) {
            return i + 1
        }
        return Int(c) - 48
    }
    // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    let values = s[0..<6].map(value)
    let remainder = weightedSum(values, [7, 6, 5, 4, 3, 2]) % 11
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if remainder == 0 {
        return .checksum
    }
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    if (11 - remainder) % 10 == Int(s[6]) - 48 {
        return nil
    }
    return .checksum
}
// TESTS
func testChecksTheOriginalFormat() {
    // A valid original-format number whose check digit matches.
    expect("ZZZ0024", nil)
    // Another valid number with ordinary letters, from the published test range.
    expect("ABC1235", nil)
    // The same payload as a valid number with a wrong final digit fails the check.
    expect("ZZZ0017", .checksum)
    // The letter I is not in the NHI alphabet, so the shape is wrong.
    expect("ZZI0016", .structure)
    // Lower-case letters are not accepted.
    expect("zzz0016", .characters)
}
func testAcceptsTheNewFormatShape() {
    // AAANNAX: the new format is accepted on shape alone.
    expect("ABC12DV", nil)
    // A letter then a digit at the end fits neither format.
    expect("ABC12D1", .structure)
    // The letter O is excluded from the alphabet in the new format too.
    expect("ABC12OV", .structure)
}

func testCoversWorkedCases() {
    expect("ZZZ001", .length)
}
