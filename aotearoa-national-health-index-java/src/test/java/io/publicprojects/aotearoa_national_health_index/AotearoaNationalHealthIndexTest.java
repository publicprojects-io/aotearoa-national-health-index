package io.publicprojects.aotearoa_national_health_index;

import static io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex.*;
import static org.junit.jupiter.api.Assertions.*;

import java.util.Arrays;
import java.util.List;
import java.util.Optional;
import java.util.stream.Stream;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.MethodSource;

class AotearoaNationalHealthIndexTest {
    /** Every worked example in spec/index.md, with its documented result (null when valid). */
    static Stream<Object[]> worked() {
        return Stream.of(
            new Object[] {"ZZZ0016", null},
            new Object[] {"ZZZ0024", null},
            new Object[] {"ABC1235", null},
            new Object[] {"ZZZ0017", ErrorKind.CHECKSUM},
            new Object[] {"ZZI0016", ErrorKind.STRUCTURE},
            new Object[] {"zzz0016", ErrorKind.CHARACTERS},
            new Object[] {"ABC12DV", null},
            new Object[] {"ABC12D1", ErrorKind.STRUCTURE},
            new Object[] {"ABC12OV", ErrorKind.STRUCTURE},
            new Object[] {"ZZZ001", ErrorKind.LENGTH},
            new Object[] {"\u00a7ZZ0016", ErrorKind.CHARACTERS});
    }

    /** Asserts the result of validate for one value; a null expected kind means valid. */
    static void expect(String value, ErrorKind expected) {
        assertEquals(Optional.ofNullable(expected), validate(value), value);
    }

    @Test
    void exampleIsValidAndEveryConstructorAgrees() {
        expect("ZZZ0016", null);
        assertTrue(isValid("ZZZ0016"));
        AotearoaNationalHealthIndex id = parse("ZZZ0016");
        assertEquals(compact("ZZZ0016"), id.value());
        assertEquals("ZZZ0016", id.value());
        assertEquals(id.value(), id.toString());
        assertEquals(Optional.of(id), tryParse("ZZZ0016"));
        assertEquals(id.hashCode(), tryParse("ZZZ0016").orElseThrow().hashCode());
        assertEquals(0, id.compareTo(parse("ZZZ0016")));
    }

    @ParameterizedTest
    @MethodSource("worked")
    void workedExamples(String value, ErrorKind expected) {
        expect(value, expected);
        assertEquals(expected == null, isValid(value));
        if (expected == null) {
            assertEquals(compact(value), parse(value).value());
        } else {
            IdentifierException thrown = assertThrows(IdentifierException.class, () -> parse(value));
            assertEquals(expected, thrown.kind());
            assertTrue(tryParse(value).isEmpty());
        }
    }

    @ParameterizedTest
    @MethodSource("worked")
    void compactIsIdempotent(String value, ErrorKind expected) {
        String once = compact(value);
        assertEquals(once, compact(once));
        expect(once, expected);
    }

    @Test
    void validationIsTotal() {
        String[] chars = "ZZZ0016".codePoints().mapToObj(Character::toString).toArray(String[]::new);
        for (int i = 0; i < chars.length; i++) {
            for (String replacement : List.of("\u00e9", "\u20ac", "\ud835\udfd8", "\u0000", "a", "Z", "-", " ")) {
                String[] copy = chars.clone();
                copy[i] = replacement;
                String value = String.join("", copy);
                assertDoesNotThrow(() -> validate(value));
                assertDoesNotThrow(() -> compact(value));
            }
        }
        for (int i = 0; i + 1 < chars.length; i++) {
            for (String replacement : List.of("\u00e9", "\u00df", "\u00d1", "\ud835\udfd8")) {
                String value = String.join("", Arrays.copyOfRange(chars, 0, i)) + replacement
                        + String.join("", Arrays.copyOfRange(chars, i + 2, chars.length));
                assertDoesNotThrow(() -> validate(value));
            }
        }
        for (int n = 0; n < 40; n++) {
            for (String c : List.of("0", "9", "A", "\u00e9", "\u20ac", "\u00a7")) {
                String value = c.repeat(n);
                assertDoesNotThrow(() -> validate(value));
            }
        }
        assertThrows(NullPointerException.class, () -> validate(null));
        assertThrows(NullPointerException.class, () -> compact(null));
        assertThrows(NullPointerException.class, () -> parse(null));
    }

    @Test
    void errorsNameTheRuleAndNeverEchoTheInput() {
        expect("\u00a7ZZ0016", ErrorKind.CHARACTERS);
        IdentifierException thrown = assertThrows(IdentifierException.class, () -> parse("\u00a7ZZ0016"));
        assertEquals(ErrorKind.CHARACTERS, thrown.kind());
        assertEquals(ErrorKind.CHARACTERS.description(), thrown.getMessage());
        assertFalse(thrown.getMessage().contains("\u00a7"));
        assertEquals("the check digit or check letter does not match", ErrorKind.CHECKSUM.description());
        assertEquals(
                List.of(ErrorKind.CHARACTERS, ErrorKind.LENGTH, ErrorKind.CHECKSUM, ErrorKind.DATE, ErrorKind.STRUCTURE),
                List.of(ErrorKind.values()));
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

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
}
