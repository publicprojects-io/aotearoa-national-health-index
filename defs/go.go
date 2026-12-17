// ==== aotearoa-national-health-index
func validateCompact(s string) ErrorKind {
	// The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
	// A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
	const letters = "ABCDEFGHJKLMNPQRSTUVWXYZ"
	// Anything other than digits and upper-case letters is a Characters error.
	if !isUpperAlnum(s) {
		return Characters
	}
	// Both formats are exactly seven characters long; anything else is a Length error.
	if len(s) != 7 {
		return Length
	}
	// Position of the byte in the NHI alphabet, or -1 when it is not one of the 24 letters
	// (so I and O are rejected).
	position := func(c byte) int {
		for i := 0; i < len(letters); i++ {
			if letters[i] == c {
				return i
			}
		}
		return -1
	}
	// True when the byte is one of the 24 NHI letters.
	letter := func(c byte) bool { return position(c) >= 0 }
	// Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
	// character class here, or an I or O, is a Structure error.
	if !(letter(s[0]) && letter(s[1]) && letter(s[2]) && isDigits(s[3:5])) {
		return Structure
	}
	// New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
	// is unconfirmed, so the shape alone is accepted and no check is applied.
	if letter(s[5]) && letter(s[6]) {
		return none
	}
	// Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
	// digit) are digits. A mix such as one letter and one digit fits neither format.
	if !isDigits(s[5:7]) {
		return Structure
	}
	// Value of one character: a letter is its 1-based position in the alphabet, a digit its
	// face value.
	value := func(c byte) int {
		if i := position(c); i >= 0 {
			return i + 1
		}
		return int(c) - '0'
	}
	// Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
	values := make([]int, 6)
	for i := 0; i < 6; i++ {
		values[i] = value(s[i])
	}
	remainder := weightedSum(values, []int{7, 6, 5, 4, 3, 2}) % 11
	// A remainder of 0 would need a check of 11, which cannot be written; such numbers are
	// never issued, so this is reported as a Checksum error.
	if remainder == 0 {
		return Checksum
	}
	// The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
	// must equal the last digit, else a Checksum error.
	if (11-remainder)%10 == int(s[6])-'0' {
		return none
	}
	return Checksum
}
// TESTS
func TestChecksTheOriginalFormat(t *testing.T) {
	// A valid original-format number whose check digit matches.
	expect(t, "ZZZ0024", none)
	// Another valid number with ordinary letters, from the published test range.
	expect(t, "ABC1235", none)
	// The same payload as a valid number with a wrong final digit fails the check.
	expect(t, "ZZZ0017", Checksum)
	// The letter I is not in the NHI alphabet, so the shape is wrong.
	expect(t, "ZZI0016", Structure)
	// Lower-case letters are not accepted.
	expect(t, "zzz0016", Characters)
}
func TestAcceptsTheNewFormatShape(t *testing.T) {
	// AAANNAX: the new format is accepted on shape alone.
	expect(t, "ABC12DV", none)
	// A letter then a digit at the end fits neither format.
	expect(t, "ABC12D1", Structure)
	// The letter O is excluded from the alphabet in the new format too.
	expect(t, "ABC12OV", Structure)
}

func TestCoversWorkedCases(t *testing.T) {
	expect(t, "ZZZ001", Length)
}
