package aotearoa_national_health_index

import (
	"encoding/json"
	"errors"
	"strings"
	"testing"
)

// worked holds every worked example in spec/index.md, with its documented result (none when
// valid).
var worked = []struct {
	value string
	want  ErrorKind
}{
	{"ZZZ0016", none},
	{"ZZZ0024", none},
	{"ABC1235", none},
	{"ZZZ0017", Checksum},
	{"ZZI0016", Structure},
	{"zzz0016", Characters},
	{"ABC12DV", none},
	{"ABC12D1", Structure},
	{"ABC12OV", Structure},
	{"ZZZ001", Length},
	{"§ZZ0016", Characters},
}

// expect asserts the result of Validate for one value; want none means valid.
func expect(t *testing.T, value string, want ErrorKind) {
	t.Helper()
	err := Validate(value)
	if want == none {
		if err != nil {
			t.Errorf("Validate(%q) = %v, want nil", value, err)
		}
		return
	}
	if !errors.Is(err, want) {
		t.Errorf("Validate(%q) = %v, want %v", value, err, want)
	}
}

func TestExampleIsValidAndEveryConstructorAgrees(t *testing.T) {
	expect(t, "ZZZ0016", none)
	if !IsValid("ZZZ0016") {
		t.Fatal("IsValid(example) = false")
	}
	id, err := Parse("ZZZ0016")
	if err != nil {
		t.Fatal(err)
	}
	if id.String() != Compact("ZZZ0016") || id.String() != "ZZZ0016" {
		t.Errorf("Parse(example) = %q", id.String())
	}
	again, _ := Parse(Compact("ZZZ0016"))
	if id != again {
		t.Error("two spellings of one identifier differ")
	}
	data, err := json.Marshal(id)
	if err != nil || string(data) != "\"ZZZ0016\"" {
		t.Errorf("json.Marshal = %s, %v", data, err)
	}
	var decoded AotearoaNationalHealthIndex
	if err := json.Unmarshal(data, &decoded); err != nil || decoded != id {
		t.Errorf("json.Unmarshal = %v, %v", decoded, err)
	}
	var badDecoded AotearoaNationalHealthIndex
	if err := json.Unmarshal([]byte("\"§ZZ0016\""), &badDecoded); !errors.Is(err, Characters) {
		t.Errorf("json.Unmarshal(bad) = %v, want Characters", err)
	}
	if err := json.Unmarshal([]byte("123"), &badDecoded); err == nil {
		t.Error("json.Unmarshal(123) unexpectedly succeeded")
	}
}

func TestWorkedExamples(t *testing.T) {
	for _, w := range worked {
		expect(t, w.value, w.want)
		if IsValid(w.value) != (w.want == none) {
			t.Errorf("IsValid(%q) disagrees with Validate", w.value)
		}
		id, err := Parse(w.value)
		if w.want == none {
			if err != nil || id.String() != Compact(w.value) {
				t.Errorf("Parse(%q) = %v, %v", w.value, id, err)
			}
		} else if !errors.Is(err, w.want) {
			t.Errorf("Parse(%q) error = %v, want %v", w.value, err, w.want)
		}
	}
}

func TestCompactIsIdempotent(t *testing.T) {
	for _, w := range worked {
		once := Compact(w.value)
		if Compact(once) != once {
			t.Errorf("Compact is not idempotent for %q", w.value)
		}
		expect(t, once, w.want)
	}
}

func TestValidationIsTotal(t *testing.T) {
	chars := []rune("ZZZ0016")
	for i := range chars {
		for _, r := range []rune{'é', '€', '𝟘', 0, 'a', 'Z', '-', ' '} {
			copied := append([]rune(nil), chars...)
			copied[i] = r
			_ = Validate(string(copied))
			_ = Compact(string(copied))
		}
	}
	for i := 0; i+1 < len(chars); i++ {
		for _, r := range []rune{'é', 'ß', 'Ñ', '𝟘'} {
			value := string(chars[:i]) + string(r) + string(chars[i+2:])
			_ = Validate(value)
		}
	}
	for n := 0; n < 40; n++ {
		for _, c := range []string{"0", "9", "A", "é", "€", "§"} {
			_ = Validate(strings.Repeat(c, n))
		}
	}
	// Overlong UTF-8, surrogates, sub-digit bytes, and invalid UTF-8 are strings too.
	for _, edge := range []string{"\xff\xfe", "\xc0\xa0", "\xed\xa0\x80", "\x00\x01\x1f\xff"} {
		_ = Validate(edge)
		_ = Compact(edge)
	}
}

func TestErrorsNameTheRuleAndNeverEchoTheInput(t *testing.T) {
	err := Validate("§ZZ0016")
	var kind ErrorKind
	if !errors.As(err, &kind) || kind != Characters {
		t.Fatalf("Validate(bad) = %v", err)
	}
	if err.Error() != "characters that cannot appear in this identifier" || strings.Contains(err.Error(), "§") {
		t.Errorf("message = %q", err.Error())
	}
	if Checksum.Error() != "the check digit or check letter does not match" {
		t.Errorf("Checksum.Error() = %q", Checksum.Error())
	}
	for i, k := range []ErrorKind{Characters, Length, Checksum, Date, Structure} {
		if int(k) != i || k.String() == "ErrorKind(?)" {
			t.Errorf("kind %d = %v", i, k)
		}
	}
}

// Scheme-specific cases, ported from the Rust crate's tests.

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
