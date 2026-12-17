package io.publicprojects.aotearoa_national_health_index;

import java.util.Objects;
import java.util.Optional;

/**
 * A National Health Index (NHI) Number (New Zealand) that has passed validate, held in its compact
 * form, together with the static methods that validate one.
 *
 * <p>Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
 * AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
 * remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the
 * remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
 * letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
 * the HISO 10046 standard, so for that format only the shape is checked.
 *
 * <p>The constructor is private: the only ways to make a value are {@link #parse(String)} and
 * {@link #tryParse(String)}, and both validate first, so holding one proves the value is well
 * formed. Equality uses the compact form, so two spellings of the same identifier are equal.
 *
 * <pre>{@code
 * AotearoaNationalHealthIndex.validate("ZZZ0016"); // Optional.empty
 * AotearoaNationalHealthIndex.parse("ZZZ0016").value(); // "ZZZ0016"
 * }</pre>
 */
public final class AotearoaNationalHealthIndex implements Comparable<AotearoaNationalHealthIndex> {
    private final String value;

    private AotearoaNationalHealthIndex(String value) {
        this.value = value;
    }

    /**
     * Validates a National Health Index (NHI) Number (New Zealand). The value is first reduced to
     * its {@link #compact(String)} form; the rules then run in order and the first one broken is
     * returned. The errors this identifier can report, in that order:
     *
     * <ul>
     *   <li>{@link ErrorKind#CHARACTERS}: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.</li>
     *   <li>{@link ErrorKind#LENGTH}: too few or too many characters once separators are removed.</li>
     *   <li>{@link ErrorKind#STRUCTURE}: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.</li>
     *   <li>{@link ErrorKind#CHECKSUM}: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.</li>
     * </ul>
     *
     * @param value the identifier as typed or stored, with or without separators
     * @return empty when every rule passes, otherwise the first rule broken. A passing value is
     *     well formed; it is not proof that the identifier was issued.
     * @throws NullPointerException if {@code value} is null
     */
    public static Optional<ErrorKind> validate(String value) {
        Objects.requireNonNull(value, "value");
        // Separators are removed first, then the identifier's own rules run on what remains.
        return Optional.ofNullable(validateCompact(compactUnchecked(value)));
    }

    /**
     * True when {@link #validate(String)} accepts the identifier.
     *
     * @param value the identifier as typed or stored
     * @return whether the identifier is well formed
     * @throws NullPointerException if {@code value} is null
     */
    public static boolean isValid(String value) {
        return validate(value).isEmpty();
    }

    /**
     * The identifier with its separators (space, dot, dash, slash) removed; nothing else is
     * touched.
     *
     * <p>{@link #validate(String)} calls this first, and {@link AotearoaNationalHealthIndex} stores its result. It
     * never fails on a string: validation, not normalization, decides whether a value is
     * acceptable. Applying it twice gives the same result as applying it once.
     *
     * @param value the identifier as typed or stored
     * @return the compact form
     * @throws NullPointerException if {@code value} is null
     */
    public static String compact(String value) {
        Objects.requireNonNull(value, "value");
        return compactUnchecked(value);
    }

    /**
     * Validates the identifier and keeps its {@link #compact(String)} form.
     *
     * @param value the identifier as typed or stored
     * @return the validated identifier
     * @throws IdentifierException naming the first rule broken
     * @throws NullPointerException if {@code value} is null
     */
    public static AotearoaNationalHealthIndex parse(String value) {
        Objects.requireNonNull(value, "value");
        String normalized = compactUnchecked(value);
        ErrorKind error = validateCompact(normalized);
        if (error != null) {
            throw new IdentifierException(error);
        }
        return new AotearoaNationalHealthIndex(normalized);
    }

    /**
     * Like {@link #parse(String)}, but returns an empty {@code Optional} instead of throwing
     * for an invalid value.
     *
     * @param value the identifier as typed or stored
     * @return the validated identifier, or empty
     * @throws NullPointerException if {@code value} is null
     */
    public static Optional<AotearoaNationalHealthIndex> tryParse(String value) {
        Objects.requireNonNull(value, "value");
        String normalized = compactUnchecked(value);
        return validateCompact(normalized) == null ? Optional.of(new AotearoaNationalHealthIndex(normalized)) : Optional.empty();
    }

    /**
     * The identifier in its {@link #compact(String)} form.
     *
     * @return the compact form
     */
    public String value() {
        return value;
    }

    /** True when both hold the same compact form. */
    @Override
    public boolean equals(Object other) {
        return other instanceof AotearoaNationalHealthIndex that && value.equals(that.value);
    }

    @Override
    public int hashCode() {
        return value.hashCode();
    }

    /** Orders by the compact form. */
    @Override
    public int compareTo(AotearoaNationalHealthIndex other) {
        return value.compareTo(other.value);
    }

    /** The {@link #compact(String)} form, without separators. */
    @Override
    public String toString() {
        return value;
    }

    // -----------------------------------------------------------------------------------------
    // The validator. It receives the compact form and applies the scheme's rules in order,
    // returning the first rule broken, or null when every rule passes. It returns exactly what
    // the Rust crate's validator returns for the same input.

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

    /** Separators removed; see {@link #compact(String)}. */
    private static String compactUnchecked(String value) {
        return stripSeparators(value);
    }

    // -----------------------------------------------------------------------------------------
    // Private helpers. Each identifier package carries its own copy of the helpers it uses, so
    // the packages share no code and have no dependencies.

    /** The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched. */
    private static String stripSeparators(String value) {
        StringBuilder out = new StringBuilder(value.length());
        for (int i = 0; i < value.length(); i++) {
            char c = value.charAt(i);
            if (c != ' ' && c != '.' && c != '-' && c != '/') {
                out.append(c);
            }
        }
        return out.toString();
    }

    /** True when {@code s} is non-empty and every character is an ASCII digit. */
    private static boolean isDigits(String s) {
        if (s.isEmpty()) {
            return false;
        }
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c < '0' || c > '9') {
                return false;
            }
        }
        return true;
    }

    /** True when {@code s} is non-empty and every character is an ASCII digit or upper-case letter. */
    private static boolean isUpperAlnum(String s) {
        if (s.isEmpty()) {
            return false;
        }
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (!((c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z'))) {
                return false;
            }
        }
        return true;
    }

    /** The sum of each digit times its weight, over as many digits as both lists have. */
    private static int weightedSum(int[] digits, int[] weights) {
        int sum = 0;
        int n = Math.min(digits.length, weights.length);
        for (int i = 0; i < n; i++) {
            sum += digits[i] * weights[i];
        }
        return sum;
    }
}
