// Package aotearoa_national_health_index validates the National Health Index (NHI) Number of New
// Zealand (National Health Index (NHI) Number).
//
// Seven-character identifier (three letters, four digits) assigned to every person who uses health
// or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check
// digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses
// a Modulus-23 check digit instead, to extend the identifier space.
//
// Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
// AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
// remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the
// remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
// letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
// the HISO 10046 standard, so for that format only the shape is checked.
//
// The rules are tried in order and the first one broken is reported:
//
//   - Characters: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
//   - Length: too few or too many characters once separators are removed.
//   - Structure: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
//   - Checksum: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
//
// Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
// that passes is well formed; it does not prove that the identifier was issued.
//
// This module is the Go twin of the Rust crate aotearoa-national-health-index: same rules, same
// error kinds, same worked examples. The contract is in spec/index.md.
package aotearoa_national_health_index

// ErrorKind is why an identifier failed validation: which rule it broke. It implements error,
// and its message never contains any part of the input, so it is safe to log. The kinds are the
// same in every identifier module of this family, and match the Rust crates' Error variants.
type ErrorKind int

// none is the internal "no rule broken" result of the validator; Validate turns it into nil.
const none ErrorKind = -1

const (
	// Characters: Characters that cannot appear in this identifier. For this identifier: a character
	// outside the identifier's alphabet, such as a letter where only digits belong, a lower-case
	// letter, or a symbol.
	Characters ErrorKind = iota

	// Length: The wrong number of characters. For this identifier: too few or too many characters once
	// separators are removed.
	Length

	// Checksum: The check digit or check letter does not match. For this identifier: the check digit
	// or check letter does not match the rest of the number, which usually means a typing mistake.
	Checksum

	// Date: An embedded date of birth that is not a real calendar date. Never reported by this
	// identifier; it exists so that every identifier package has the same error kinds.
	Date

	// Structure: Another structural rule of the scheme (an unassigned prefix, a reserved block, an
	// impossible serial). For this identifier: a rule of the scheme is broken, such as an unassigned
	// prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
	Structure
)

// Error returns a short lower-case description of the rule, the same text as the Rust crate's
// Display. It never contains any part of the input.
func (k ErrorKind) Error() string {
	switch k {
	case Characters:
		return "characters that cannot appear in this identifier"
	case Length:
		return "the wrong number of characters"
	case Checksum:
		return "the check digit or check letter does not match"
	case Date:
		return "an embedded date that is not a real calendar date"
	case Structure:
		return "a structural rule of the scheme is broken"
	}
	return "unknown error kind"
}

// String returns the kind's name, such as "Checksum".
func (k ErrorKind) String() string {
	switch k {
	case Characters:
		return "Characters"
	case Length:
		return "Length"
	case Checksum:
		return "Checksum"
	case Date:
		return "Date"
	case Structure:
		return "Structure"
	}
	return "ErrorKind(?)"
}

// Validate validates a National Health Index (NHI) Number (New Zealand). The value is first reduced
// to its Compact form; the rules then run in order and the first one broken is returned as an
// ErrorKind. It returns nil when every rule passes. A passing value is well formed; it is not proof
// that the identifier was issued.
func Validate(value string) error {
	// Separators are removed first, then the identifier's own rules run on what remains.
	if k := validateCompact(compactUnchecked(value)); k != none {
		return k
	}
	return nil
}

// IsValid reports whether Validate accepts the identifier.
func IsValid(value string) bool {
	return Validate(value) == nil
}

// Compact returns the form that is validated and stored. The identifier with its separators (space,
// dot, dash, slash) removed; nothing else is touched. It never fails: validation, not
// normalization, decides whether a value is acceptable. Applying it twice gives the same result as
// applying it once.
func Compact(value string) string {
	return compactUnchecked(value)
}

// AotearoaNationalHealthIndex is a National Health Index (NHI) Number (New Zealand) that has passed
// Validate, held in its Compact form. Make one with Parse; two spellings of one identifier give
// equal values. The zero value holds an empty string and was never validated.
type AotearoaNationalHealthIndex struct {
	value string
}

// Parse validates the identifier and keeps its Compact form. The error, when not nil, is the
// ErrorKind of the first rule broken.
func Parse(value string) (AotearoaNationalHealthIndex, error) {
	normalized := compactUnchecked(value)
	if k := validateCompact(normalized); k != none {
		return AotearoaNationalHealthIndex{}, k
	}
	return AotearoaNationalHealthIndex{value: normalized}, nil
}

// String returns the Compact form, without separators.
func (id AotearoaNationalHealthIndex) String() string {
	return id.value
}

// MarshalText returns the Compact form, so encoding/json writes the identifier as a string.
func (id AotearoaNationalHealthIndex) MarshalText() ([]byte, error) {
	return []byte(id.value), nil
}

// UnmarshalText validates the text as Parse does.
func (id *AotearoaNationalHealthIndex) UnmarshalText(text []byte) error {
	parsed, err := Parse(string(text))
	if err != nil {
		return err
	}
	*id = parsed
	return nil
}

// ---------------------------------------------------------------------------------------------
// The validator. It receives the compact form and applies the scheme's rules in order,
// returning the first rule broken, or none when every rule passes. It returns exactly what the
// Rust crate's validator returns for the same input.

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

// compactUnchecked removes separators; see Compact.
func compactUnchecked(value string) string {
	return stripSeparators(value)
}

// ---------------------------------------------------------------------------------------------
// Private helpers. Each identifier module carries its own copy of the helpers it uses, so the
// modules share no code and have no dependencies.

// stripSeparators returns the identifier with its separators (space, dot, dash, slash)
// removed; nothing else is touched.
func stripSeparators(value string) string {
	out := make([]byte, 0, len(value))
	for i := 0; i < len(value); i++ {
		switch value[i] {
		case ' ', '.', '-', '/':
		default:
			out = append(out, value[i])
		}
	}
	return string(out)
}

// isDigits reports whether s is non-empty and every byte is an ASCII digit.
func isDigits(s string) bool {
	if len(s) == 0 {
		return false
	}
	for i := 0; i < len(s); i++ {
		if s[i] < '0' || s[i] > '9' {
			return false
		}
	}
	return true
}

// isUpperAlnum reports whether s is non-empty and every byte is an ASCII digit or upper-case
// letter.
func isUpperAlnum(s string) bool {
	if len(s) == 0 {
		return false
	}
	for i := 0; i < len(s); i++ {
		c := s[i]
		if !((c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z')) {
			return false
		}
	}
	return true
}

// weightedSum returns the sum of each digit times its weight, over as many digits as both
// slices have.
func weightedSum(digits []int, weights []int) int {
	sum := 0
	for i := 0; i < len(digits) && i < len(weights); i++ {
		sum += digits[i] * weights[i]
	}
	return sum
}
