/**
 * @file aotearoa_national_health_index.h
 * @brief Validate the National Health Index (NHI) Number of New Zealand (National Health Index
 *     (NHI) Number).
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
 * The rules are tried in order and the first one broken is reported:
 *
 * - AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS: a character outside the identifier's alphabet, such
 *   as a letter where only digits belong, a lower-case letter, or a symbol.
 * - AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH: too few or too many characters once separators are
 *   removed.
 * - AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE: a rule of the scheme is broken, such as an unassigned
 *   prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
 * - AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM: the check digit or check letter does not match the
 *   rest of the number, which usually means a typing mistake.
 *
 * Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
 * that passes is well formed; it does not prove that the identifier was issued.
 *
 * Strings are NUL-terminated and read as bytes (UTF-8), exactly as the Rust crate reads its
 * &str. Every function is total: it returns for any string of any length and any bytes, never
 * reads or writes out of bounds, and keeps no state, so it is safe to call from any thread.
 *
 * This library is the C twin of the Rust crate aotearoa-national-health-index: same rules, same
 * error kinds, same worked examples. The contract is in spec/index.md.
 */
#ifndef AOTEAROA_NATIONAL_HEALTH_INDEX_H
#define AOTEAROA_NATIONAL_HEALTH_INDEX_H

#include <stdbool.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * The result of validation: AOTEAROA_NATIONAL_HEALTH_INDEX_OK, or why the identifier failed (which
 * rule it broke).
 *
 * The error kinds are the same in every identifier library of this family, and match the Rust
 * crates' Error variants. Describe one with aotearoa_national_health_index_describe(); the
 * description never contains any part of the input, so it is safe to log.
 */
typedef enum aotearoa_national_health_index_result {
    /** Every rule passes: the value is well formed. */
    AOTEAROA_NATIONAL_HEALTH_INDEX_OK = 0,
    /**
     * Characters: Characters that cannot appear in this identifier. For this identifier: a
     * character outside the identifier's alphabet, such as a letter where only digits belong, a
     * lower-case letter, or a symbol.
     */
    AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS = 1,
    /**
     * Length: The wrong number of characters. For this identifier: too few or too many characters
     * once separators are removed.
     */
    AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH = 2,
    /**
     * Checksum: The check digit or check letter does not match. For this identifier: the check
     * digit or check letter does not match the rest of the number, which usually means a typing
     * mistake.
     */
    AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM = 3,
    /**
     * Date: An embedded date of birth that is not a real calendar date. Never reported by this
     * identifier; it exists so that every identifier package has the same error kinds.
     */
    AOTEAROA_NATIONAL_HEALTH_INDEX_DATE = 4,
    /**
     * Structure: Another structural rule of the scheme (an unassigned prefix, a reserved block, an
     * impossible serial). For this identifier: a rule of the scheme is broken, such as an
     * unassigned prefix, a reserved block, a region code that does not exist, or a serial that is
     * never issued.
     */
    AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE = 5,
} aotearoa_national_health_index_result;

/**
 * The size of aotearoa_national_health_index_value::compact: longer than the compact form of any
 * valid value.
 */
#define AOTEAROA_NATIONAL_HEALTH_INDEX_VALUE_CAPACITY 64

/**
 * A National Health Index (NHI) Number (New Zealand) that has passed
 * aotearoa_national_health_index_validate(), held in its compact form. Make one with
 * aotearoa_national_health_index_parse(); two spellings of one identifier give equal compact
 * strings (compare them with strcmp).
 */
typedef struct aotearoa_national_health_index_value {
    /** The compact form, NUL-terminated. */
    char compact[AOTEAROA_NATIONAL_HEALTH_INDEX_VALUE_CAPACITY];
} aotearoa_national_health_index_value;

/**
 * Validates a National Health Index (NHI) Number (New Zealand). The value is first reduced to its
 * compact form (see aotearoa_national_health_index_compact()); the rules then run in order and the
 * first one broken is returned. A passing value is well formed; it is not proof that the identifier
 * was issued.
 *
 * @param value A NUL-terminated string, read as UTF-8 bytes. NULL is rejected as
 *              AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS.
 * @return AOTEAROA_NATIONAL_HEALTH_INDEX_OK when every rule passes, otherwise the kind of the first
 *     rule broken.
 */
aotearoa_national_health_index_result aotearoa_national_health_index_validate(const char *value);

/**
 * True when aotearoa_national_health_index_validate() returns AOTEAROA_NATIONAL_HEALTH_INDEX_OK.
 *
 * @param value A NUL-terminated string, or NULL (which is not valid).
 */
bool aotearoa_national_health_index_is_valid(const char *value);

/**
 * As aotearoa_national_health_index_validate(), for a string given by its bytes and length rather
 * than NUL-terminated, so
 * it may contain NUL bytes (which no identifier allows).
 *
 * @param value  The bytes of the string; NULL is rejected as
 *               AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS.
 * @param length The number of bytes.
 */
aotearoa_national_health_index_result aotearoa_national_health_index_validate_n(const char *value, size_t length);

/**
 * True when aotearoa_national_health_index_validate_n() returns AOTEAROA_NATIONAL_HEALTH_INDEX_OK.
 *
 * @param value  The bytes of the string, or NULL (which is not valid).
 * @param length The number of bytes.
 */
bool aotearoa_national_health_index_is_valid_n(const char *value, size_t length);

/**
 * Writes the form that is validated and stored. The identifier with its separators (space, dot,
 * dash, slash) removed; nothing else is touched. It never fails: validation, not normalization,
 * decides whether a value is acceptable. Applying it twice gives the same result as applying it
 * once.
 *
 * It behaves like snprintf: it returns the length of the whole compact form (without the NUL)
 * and, when out_size is not zero, writes as much of it as fits in out_size - 1 bytes followed by
 * a NUL. The result was cut short exactly when the return value is out_size or more; a cut may
 * fall inside a multi-byte character. Nothing is written when out_size is zero.
 *
 * @param value    A NUL-terminated string; NULL compacts to the empty string.
 * @param out      The buffer to write to; may be NULL (nothing is written).
 * @param out_size The size of out in bytes.
 * @return The length of the compact form, which may be more than out_size - 1.
 */
size_t aotearoa_national_health_index_compact(const char *value, char *out, size_t out_size);

/**
 * As aotearoa_national_health_index_compact(), for a string given by its bytes and length rather
 * than NUL-terminated. A NUL
 * byte in the value is kept in the compact form like any other non-separator byte, so use the
 * returned length rather than strlen on the result.
 *
 * @param value    The bytes of the string; NULL compacts to the empty string.
 * @param length   The number of bytes.
 * @param out      The buffer to write to; may be NULL (nothing is written).
 * @param out_size The size of out in bytes.
 * @return The length of the compact form, which may be more than out_size - 1.
 */
size_t aotearoa_national_health_index_compact_n(const char *value, size_t length, char *out, size_t out_size);

/**
 * Validates the value as aotearoa_national_health_index_validate() does and, when it is valid,
 * keeps its compact form.
 *
 * @param value A NUL-terminated string, or NULL (rejected as
 *              AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS).
 * @param out   Receives the compact form when the result is AOTEAROA_NATIONAL_HEALTH_INDEX_OK, and
 *              the empty string
 *              otherwise; NULL is rejected as AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS.
 * @return The same result as aotearoa_national_health_index_validate().
 */
aotearoa_national_health_index_result aotearoa_national_health_index_parse(const char *value, aotearoa_national_health_index_value *out);

/**
 * A short lower-case description of a result, the same text as the Rust crate's Display for
 * the matching Error (and "valid" for AOTEAROA_NATIONAL_HEALTH_INDEX_OK). It never contains any
 * part of the input.
 *
 * @param result A aotearoa_national_health_index_result value.
 * @return A static string; "unknown result" for a value outside the enum.
 */
const char *aotearoa_national_health_index_describe(aotearoa_national_health_index_result result);

#ifdef __cplusplus
}
#endif

#endif /* AOTEAROA_NATIONAL_HEALTH_INDEX_H */
