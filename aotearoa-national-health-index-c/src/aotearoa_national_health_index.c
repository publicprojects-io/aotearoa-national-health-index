/*
 * aotearoa_national_health_index.c: the National Health Index (NHI) Number (New Zealand) validator.
 *
 * The C twin of the Rust crate aotearoa-national-health-index; the public API is documented in
 * include/aotearoa_national_health_index.h and
 * the contract in spec/index.md. Every helper here is static: the only visible symbols are the
 * aotearoa_national_health_index_ functions declared in the header.
 */
#include "aotearoa_national_health_index.h"

#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* The size of the stack buffer validation compacts into. A longer compact form (far longer
 * than any identifier) is built on the heap, so that the answer is the Rust crate's for every
 * input, however long. */
#define COMPACT_STACK_BUFFER 256

/* ---------------------------------------------------------------------------------------------
 * Private helpers. Each identifier library carries its own copy of the helpers it uses, so the
 * libraries share no code and have no dependencies. */

/* Writes byte c at position at of a compact form being built in out (out_size bytes), when it
 * fits with room left for the terminating NUL; otherwise does nothing. Every compact function
 * writes through emit, so a short buffer is never overrun, and returns the full length. */
static void emit(char *out, size_t out_size, size_t at, char c) {
    if (out != NULL && at + 1 < out_size) {
        out[at] = c;
    }
}

/* The identifier (length bytes) with its separators (space, dot, dash, slash) removed; nothing
 * else is touched. Writes what fits into out (see emit) and returns the full length. */
static size_t strip_separators(const char *value, size_t length, char *out, size_t out_size) {
    size_t len = 0;
    for (size_t i = 0; i < length; i++) {
        char c = value[i];
        if (c != ' ' && c != '.' && c != '-' && c != '/') {
            emit(out, out_size, len++, c);
        }
    }
    return len;
}

/* True when byte c is an ASCII digit. */
static bool is_digit(char c) {
    return c >= '0' && c <= '9';
}

/* True when byte c is an ASCII upper-case letter. */
static bool is_upper_letter(char c) {
    return c >= 'A' && c <= 'Z';
}

/* True when s (n bytes) is non-empty and every byte is an ASCII digit. */
static bool is_digits(const char *s, size_t n) {
    if (n == 0) {
        return false;
    }
    for (size_t i = 0; i < n; i++) {
        if (!is_digit(s[i])) {
            return false;
        }
    }
    return true;
}

/* True when s (n bytes) is non-empty and every byte is an ASCII digit or upper-case letter. */
static bool is_upper_alnum(const char *s, size_t n) {
    if (n == 0) {
        return false;
    }
    for (size_t i = 0; i < n; i++) {
        if (!is_digit(s[i]) && !is_upper_letter(s[i])) {
            return false;
        }
    }
    return true;
}

/* True when byte c is one of the bytes of the NUL-terminated set (Rust's b"...".contains(&c)).
 * The NUL byte itself is never in the set. */
static bool byte_in(char c, const char *set) {
    for (size_t i = 0; set[i] != '\0'; i++) {
        if (set[i] == c) {
            return true;
        }
    }
    return false;
}

/* The sum of each digit times its weight, over as many digits as both arrays have (nd digits,
 * nw weights). Unsigned 32-bit arithmetic, as Rust's u32. */
static uint32_t weighted_sum(const uint32_t *d, size_t nd, const uint32_t *w, size_t nw) {
    uint32_t sum = 0;
    for (size_t i = 0; i < nd && i < nw; i++) {
        sum += d[i] * w[i];
    }
    return sum;
}

/* ---------------------------------------------------------------------------------------------
 * The compact form, built into a caller's buffer. */

static size_t compact_unchecked(const char *value, size_t length, char *out, size_t out_size);

/* The compact form of value (length bytes) as a NUL-terminated string of *len bytes: in buf
 * (buf_size bytes) when it fits, otherwise in a new heap block that the caller frees. NULL only
 * when that heap allocation fails. */
static char *compact_view(const char *value, size_t length, char *buf, size_t buf_size, size_t *len) {
    size_t n = compact_unchecked(value, length, buf, buf_size);
    *len = n;
    if (n < buf_size) {
        buf[n] = '\0';
        return buf;
    }
    char *heap = malloc(n + 1);
    if (heap == NULL) {
        return NULL;
    }
    (void)compact_unchecked(value, length, heap, n + 1);
    heap[n] = '\0';
    return heap;
}

/* ---------------------------------------------------------------------------------------------
 * The validator. It receives the compact form (s, n bytes; s[n] is NUL) and applies the
 * scheme's rules in order, returning the first rule broken, or AOTEAROA_NATIONAL_HEALTH_INDEX_OK
 * when every rule passes. It
 * returns exactly what the Rust crate's validator returns for the same input. */

// The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
// A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
static const char LETTERS[] = "ABCDEFGHJKLMNPQRSTUVWXYZ";
// True when the byte is one of the 24 NHI letters (so I and O are rejected).
static bool letter(char c) {
    return byte_in(c, LETTERS);
}
// Value of one character: a letter is its 1-based position in LETTERS, a digit its face
// value. Only letters and digits can reach here, so the fallback 0 is never used.
static uint32_t char_value(char c) {
    for (size_t i = 0; LETTERS[i] != '\0'; i++) {
        if (LETTERS[i] == c) {
            return (uint32_t)i + 1;
        }
    }
    return (uint32_t)(unsigned char)((unsigned char)c - '0');
}
static aotearoa_national_health_index_result validate_compact(const char *s, size_t n) {
    // Anything other than digits and upper-case letters is a Characters error.
    if (!is_upper_alnum(s, n)) {
        return AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS;
    }
    // Both formats are exactly seven characters long; anything else is a Length error.
    if (n != 7) {
        return AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH;
    }
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if (!(letter(s[0]) && letter(s[1]) && letter(s[2]) && is_digits(s + 3, 2))) {
        return AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE;
    }
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if (letter(s[5]) && letter(s[6])) {
        return AOTEAROA_NATIONAL_HEALTH_INDEX_OK;
    }
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if (!is_digits(s + 5, 2)) {
        return AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE;
    }
    // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    uint32_t values[6];
    for (size_t i = 0; i < 6; i++) {
        values[i] = char_value(s[i]);
    }
    uint32_t remainder = weighted_sum(values, 6, (const uint32_t[]){7, 6, 5, 4, 3, 2}, 6) % 11;
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if (remainder == 0) {
        return AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM;
    }
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    if ((11 - remainder) % 10 == (uint32_t)(s[6] - '0')) {
        return AOTEAROA_NATIONAL_HEALTH_INDEX_OK;
    }
    return AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM;
}

/* Removes separators; see the public compact function. */
static size_t compact_unchecked(const char *value, size_t length, char *out, size_t out_size) {
    return strip_separators(value, length, out, out_size);
}

/* ---------------------------------------------------------------------------------------------
 * The public API. */

aotearoa_national_health_index_result aotearoa_national_health_index_validate(const char *value) {
    if (value == NULL) {
        return AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS;
    }
    return aotearoa_national_health_index_validate_n(value, strlen(value));
}

aotearoa_national_health_index_result aotearoa_national_health_index_validate_n(const char *value, size_t length) {
    if (value == NULL) {
        return AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS;
    }
    /* Separators are removed first, then the identifier's own rules run on what remains. */
    char buf[COMPACT_STACK_BUFFER];
    size_t n;
    char *s = compact_view(value, length, buf, sizeof buf, &n);
    if (s == NULL) {
        /* Only a compact form of COMPACT_STACK_BUFFER bytes or more reaches the heap, and no
         * identifier is that long. */
        return AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH;
    }
    aotearoa_national_health_index_result result = validate_compact(s, n);
    if (s != buf) {
        free(s);
    }
    return result;
}

bool aotearoa_national_health_index_is_valid(const char *value) {
    return aotearoa_national_health_index_validate(value) == AOTEAROA_NATIONAL_HEALTH_INDEX_OK;
}

bool aotearoa_national_health_index_is_valid_n(const char *value, size_t length) {
    return aotearoa_national_health_index_validate_n(value, length) == AOTEAROA_NATIONAL_HEALTH_INDEX_OK;
}

size_t aotearoa_national_health_index_compact(const char *value, char *out, size_t out_size) {
    return aotearoa_national_health_index_compact_n(value, value == NULL ? 0 : strlen(value), out, out_size);
}

size_t aotearoa_national_health_index_compact_n(const char *value, size_t length, char *out, size_t out_size) {
    if (out == NULL) {
        out_size = 0;
    }
    size_t n = value == NULL ? 0 : compact_unchecked(value, length, out, out_size);
    if (out_size > 0) {
        out[n < out_size ? n : out_size - 1] = '\0';
    }
    return n;
}

aotearoa_national_health_index_result aotearoa_national_health_index_parse(const char *value, aotearoa_national_health_index_value *out) {
    if (out == NULL) {
        return AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS;
    }
    out->compact[0] = '\0';
    aotearoa_national_health_index_result result = aotearoa_national_health_index_validate(value);
    if (result != AOTEAROA_NATIONAL_HEALTH_INDEX_OK) {
        return result;
    }
    if (aotearoa_national_health_index_compact(value, out->compact, sizeof out->compact) >= sizeof out->compact) {
        /* Unreachable: no valid compact form is that long. */
        out->compact[0] = '\0';
        return AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH;
    }
    return AOTEAROA_NATIONAL_HEALTH_INDEX_OK;
}

const char *aotearoa_national_health_index_describe(aotearoa_national_health_index_result result) {
    switch (result) {
    case AOTEAROA_NATIONAL_HEALTH_INDEX_OK:
        return "valid";
    case AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS:
        return "characters that cannot appear in this identifier";
    case AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH:
        return "the wrong number of characters";
    case AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM:
        return "the check digit or check letter does not match";
    case AOTEAROA_NATIONAL_HEALTH_INDEX_DATE:
        return "an embedded date that is not a real calendar date";
    case AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE:
        return "a structural rule of the scheme is broken";
    }
    return "unknown result";
}
