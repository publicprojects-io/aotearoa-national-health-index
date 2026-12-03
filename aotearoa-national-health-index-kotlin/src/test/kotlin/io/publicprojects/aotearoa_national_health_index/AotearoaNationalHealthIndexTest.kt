package io.publicprojects.aotearoa_national_health_index

import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex.Companion.compact
import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex.Companion.isValid
import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex.Companion.parse
import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex.Companion.parseOrNull
import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex.Companion.validate
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class AotearoaNationalHealthIndexTest {
    /** Every worked example in spec/index.md, with its documented result (null when valid). */
    private val worked: List<Pair<String, ErrorKind?>> = listOf(
            "ZZZ0016" to null,
            "ZZZ0024" to null,
            "ABC1235" to null,
            "ZZZ0017" to ErrorKind.CHECKSUM,
            "ZZI0016" to ErrorKind.STRUCTURE,
            "zzz0016" to ErrorKind.CHARACTERS,
            "ABC12DV" to null,
            "ABC12D1" to ErrorKind.STRUCTURE,
            "ABC12OV" to ErrorKind.STRUCTURE,
            "ZZZ001" to ErrorKind.LENGTH,
            "\u00a7ZZ0016" to ErrorKind.CHARACTERS,
    )

    /** Asserts the result of validate for one value; a null expected kind means valid. */
    private fun expect(value: String, expected: ErrorKind?) {
        assertEquals(expected, validate(value), value)
    }

    @Test
    fun exampleIsValidAndEveryConstructorAgrees() {
        expect("ZZZ0016", null)
        assertTrue(isValid("ZZZ0016"))
        val id = parse("ZZZ0016")
        assertEquals(compact("ZZZ0016"), id.value)
        assertEquals("ZZZ0016", id.value)
        assertEquals(id.value, id.toString())
        assertEquals(id, parseOrNull("ZZZ0016"))
        assertEquals(id.hashCode(), assertNotNull(parseOrNull("ZZZ0016")).hashCode())
        assertEquals(0, id.compareTo(parse("ZZZ0016")))
    }

    @Test
    fun workedExamples() {
        for ((value, expected) in worked) {
            expect(value, expected)
            assertEquals(expected == null, isValid(value), value)
            if (expected == null) {
                assertEquals(compact(value), parse(value).value, value)
            } else {
                val thrown = assertFailsWith<IdentifierException>(value) { parse(value) }
                assertEquals(expected, thrown.kind, value)
                assertNull(parseOrNull(value), value)
            }
        }
    }

    @Test
    fun compactIsIdempotent() {
        for ((value, expected) in worked) {
            val once = compact(value)
            assertEquals(once, compact(once), value)
            expect(once, expected)
        }
    }

    @Test
    fun validationIsTotal() {
        val chars = "ZZZ0016".codePoints().toArray().map { String(Character.toChars(it)) }
        for (i in chars.indices) {
            for (replacement in listOf("\u00e9", "\u20ac", "\ud835\udfd8", "\u0000", "a", "Z", "-", " ")) {
                val value = chars.toMutableList().also { it[i] = replacement }.joinToString("")
                validate(value)
                compact(value)
            }
        }
        for (i in 0 until chars.size - 1) {
            for (replacement in listOf("\u00e9", "\u00df", "\u00d1", "\ud835\udfd8")) {
                val value = chars.subList(0, i).joinToString("") + replacement +
                    chars.subList(i + 2, chars.size).joinToString("")
                validate(value)
            }
        }
        for (n in 0 until 40) {
            for (c in listOf("0", "9", "A", "\u00e9", "\u20ac", "\u00a7")) {
                validate(c.repeat(n))
            }
        }
    }

    @Test
    fun errorsNameTheRuleAndNeverEchoTheInput() {
        expect("\u00a7ZZ0016", ErrorKind.CHARACTERS)
        val thrown = assertFailsWith<IdentifierException> { parse("\u00a7ZZ0016") }
        assertEquals(ErrorKind.CHARACTERS, thrown.kind)
        assertEquals(ErrorKind.CHARACTERS.description, thrown.message)
        assertFalse(assertNotNull(thrown.message).contains("\u00a7"))
        assertEquals("the check digit or check letter does not match", ErrorKind.CHECKSUM.description)
        assertEquals(
            listOf(ErrorKind.CHARACTERS, ErrorKind.LENGTH, ErrorKind.CHECKSUM, ErrorKind.DATE, ErrorKind.STRUCTURE),
            ErrorKind.entries.toList(),
        )
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    @Test
    fun checksTheOriginalFormat() {
        // A valid original-format number whose check digit matches.
        expect("ZZZ0024", null)
        // Another valid number with ordinary letters, from the published test range.
        expect("ABC1235", null)
        // The same payload as a valid number with a wrong final digit fails the check.
        expect("ZZZ0017", ErrorKind.CHECKSUM)
        // The letter I is not in the NHI alphabet, so the shape is wrong.
        expect("ZZI0016", ErrorKind.STRUCTURE)
        // Lower-case letters are not accepted.
        expect("zzz0016", ErrorKind.CHARACTERS)
    }
    @Test
    fun acceptsTheNewFormatShape() {
        // AAANNAX: the new format is accepted on shape alone.
        expect("ABC12DV", null)
        // A letter then a digit at the end fits neither format.
        expect("ABC12D1", ErrorKind.STRUCTURE)
        // The letter O is excluded from the alphabet in the new format too.
        expect("ABC12OV", ErrorKind.STRUCTURE)
    }

    @Test
    fun coversWorkedCases() {
        expect("ZZZ001", ErrorKind.LENGTH)
    }
}
