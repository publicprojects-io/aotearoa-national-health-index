package io.publicprojects.aotearoa_national_health_index

/**
 * A National Health Index (NHI) Number (New Zealand) that has passed validate, held in its compact
 * form; its companion object holds the functions that validate one.
 *
 * Seven-character identifier (three letters, four digits) assigned to every person who uses health
 * or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check
 * digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses
 * a Modulus-23 check digit instead, to extend the identifier space.
 *
 * Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
 * AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
 * remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the
 * remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
 * letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
 * the HISO 10046 standard, so for that format only the shape is checked.
 *
 * Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
 * that passes is well formed; it does not prove that the identifier was issued.
 *
 * The constructor is private: the only ways to make a value are [parse] and [parseOrNull], and
 * both validate first, so holding one proves the value is well formed. Equality uses the compact
 * form, so two spellings of the same identifier are equal. This is a plain class rather than a
 * value class so that Java callers see ordinary method names.
 *
 * This package is the Kotlin twin of the Rust crate `aotearoa-national-health-index`: same rules,
 * same error kinds, same worked examples. The contract is in `spec/index.md`.
 *
 * ```kotlin
 * AotearoaNationalHealthIndex.validate("ZZZ0016") // null
 * AotearoaNationalHealthIndex.parse("ZZZ0016").value // "ZZZ0016"
 * ```
 *
 * @property value The identifier in its [compact] form.
 */
class AotearoaNationalHealthIndex private constructor(val value: String) : Comparable<AotearoaNationalHealthIndex> {
    /** True when both hold the same compact form. */
    override fun equals(other: Any?): Boolean = other is AotearoaNationalHealthIndex && value == other.value

    override fun hashCode(): Int = value.hashCode()

    /** Orders by the compact form. */
    override fun compareTo(other: AotearoaNationalHealthIndex): Int = value.compareTo(other.value)

    /** The [compact] form, without separators. */
    override fun toString(): String = value

    companion object {
        /**
         * Validates a National Health Index (NHI) Number (New Zealand). The value is first
         * reduced to its [compact] form; the rules then run in order and the first one broken is
         * returned. The errors this identifier can report, in that order:
         *
         * - [ErrorKind.CHARACTERS]: a character outside the identifier's alphabet, such as a letter
         *   where only digits belong, a lower-case letter, or a symbol.
         * - [ErrorKind.LENGTH]: too few or too many characters once separators are removed.
         * - [ErrorKind.STRUCTURE]: a rule of the scheme is broken, such as an unassigned prefix, a
         *   reserved block, a region code that does not exist, or a serial that is never issued.
         * - [ErrorKind.CHECKSUM]: the check digit or check letter does not match the rest of the
         *   number, which usually means a typing mistake.
         *
         * @param value the identifier as typed or stored, with or without separators
         * @return null when every rule passes, otherwise the first rule broken. A passing value is
         *     well formed; it is not proof that the identifier was issued.
         */
        @JvmStatic
        fun validate(value: String): ErrorKind? =
            // Separators are removed first, then the identifier's own rules run on what remains.
            validateCompact(compactUnchecked(value))

        /**
         * True when [validate] accepts the identifier.
         *
         * @param value the identifier as typed or stored
         */
        @JvmStatic
        fun isValid(value: String): Boolean = validate(value) == null

        /**
         * The identifier with its separators (space, dot, dash, slash) removed; nothing else is
         * touched.
         *
         * [validate] calls this first, and [AotearoaNationalHealthIndex] stores its result. It
         * never fails on a string: validation, not normalization, decides whether a value is
         * acceptable. Applying it twice gives the same result as applying it once.
         *
         * @param value the identifier as typed or stored
         * @return the compact form
         */
        @JvmStatic
        fun compact(value: String): String = compactUnchecked(value)

        /**
         * Validates the identifier and keeps its [compact] form.
         *
         * @param value the identifier as typed or stored
         * @return the validated identifier
         * @throws IdentifierException naming the first rule broken
         */
        @JvmStatic
        fun parse(value: String): AotearoaNationalHealthIndex {
            validate(value)?.let { throw IdentifierException(it) }
            return AotearoaNationalHealthIndex(compactUnchecked(value))
        }

        /**
         * Like [parse], but returns null instead of throwing for an invalid value.
         *
         * @param value the identifier as typed or stored
         * @return the validated identifier, or null
         */
        @JvmStatic
        fun parseOrNull(value: String): AotearoaNationalHealthIndex? = if (isValid(value)) AotearoaNationalHealthIndex(compactUnchecked(value)) else null

        // -------------------------------------------------------------------------------------
        // The validator. It receives the compact form and applies the scheme's rules in order,
        // returning the first rule broken, or null when every rule passes. It returns exactly
        // what the Rust crate's validator returns for the same input.

        // The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
        // A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
        private const val LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ"
        /** True when the character is one of the 24 NHI letters (so I and O are rejected). */
        private fun letter(c: Char): Boolean = LETTERS.indexOf(c) >= 0
        private fun validateCompact(s: String): ErrorKind? {
            // Anything other than digits and upper-case letters is a Characters error.
            if (!isUpperAlnum(s)) {
                return ErrorKind.CHARACTERS
            }
            // Both formats are exactly seven characters long; anything else is a Length error.
            if (s.length != 7) {
                return ErrorKind.LENGTH
            }
            // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
            // character class here, or an I or O, is a Structure error.
            if (!(letter(s[0]) && letter(s[1]) && letter(s[2]) && isDigits(s.substring(3, 5)))) {
                return ErrorKind.STRUCTURE
            }
            // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
            // is unconfirmed, so the shape alone is accepted and no check is applied.
            if (letter(s[5]) && letter(s[6])) {
                return null
            }
            // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
            // digit) are digits. A mix such as one letter and one digit fits neither format.
            if (!isDigits(s.substring(5, 7))) {
                return ErrorKind.STRUCTURE
            }
            // Value of one character: a letter is its 1-based position in LETTERS, a digit its face
            // value. Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
            val values = IntArray(6) { i ->
                val c = s[i]
                val position = LETTERS.indexOf(c)
                if (position >= 0) position + 1 else c - '0'
            }
            val remainder = weightedSum(values, intArrayOf(7, 6, 5, 4, 3, 2)) % 11
            // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
            // never issued, so this is reported as a Checksum error.
            if (remainder == 0) {
                return ErrorKind.CHECKSUM
            }
            // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
            // must equal the last digit, else a Checksum error.
            return if ((11 - remainder) % 10 == s[6] - '0') null else ErrorKind.CHECKSUM
        }

        /** Separators removed; see [compact]. */
        private fun compactUnchecked(value: String): String = stripSeparators(value)
    }
}

// ---------------------------------------------------------------------------------------------
// Private helpers. Each identifier package carries its own copy of the helpers it uses, so the
// packages share no code and have no dependencies beyond the Kotlin standard library.

/** The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched. */
private fun stripSeparators(value: String): String =
    value.filter { it != ' ' && it != '.' && it != '-' && it != '/' }

/** True when [s] is non-empty and every character is an ASCII digit. */
private fun isDigits(s: String): Boolean = s.isNotEmpty() && s.all { it in '0'..'9' }

/** True when [s] is non-empty and every character is an ASCII digit or upper-case letter. */
private fun isUpperAlnum(s: String): Boolean =
    s.isNotEmpty() && s.all { it in '0'..'9' || it in 'A'..'Z' }

/** The sum of each digit times its weight, over as many digits as both lists have. */
private fun weightedSum(digits: IntArray, weights: IntArray): Int {
    var sum = 0
    for (i in 0 until minOf(digits.size, weights.size)) {
        sum += digits[i] * weights[i]
    }
    return sum
}
