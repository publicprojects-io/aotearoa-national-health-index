/*
 * Tests for aotearoa_national_health_index: worked examples, compaction, totality, the README examples and the scheme's own
 * cases. A plain C program with no framework: it prints every failed check and exits non-zero.
 */
#undef NDEBUG
#include <assert.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "aotearoa_national_health_index.h"

static int failures = 0;

static void check_at(bool ok, const char *what, int line) {
    if (!ok) {
        fprintf(stderr, "line %d: check failed: %s\n", line, what);
        failures++;
    }
}

/* CHECK(condition) records a failure, with its line, when the condition is false. */
#define CHECK(condition) check_at((condition), #condition, __LINE__)

static const char *const result_names[] = {"Ok", "Characters", "Length", "Checksum", "Date", "Structure"};

static const char *name_of(aotearoa_national_health_index_result result) {
    return (unsigned)result < 6 ? result_names[result] : "?";
}

static void expect_at(const char *value, aotearoa_national_health_index_result want, int line) {
    aotearoa_national_health_index_result got = aotearoa_national_health_index_validate(value);
    if (got != want) {
        fprintf(stderr, "line %d: validate(\"%s\") = %s, want %s\n", line, value, name_of(got), name_of(want));
        failures++;
    }
}

/* expect(value, want) asserts the result of validation for one value. */
#define expect(value, want) expect_at((value), (want), __LINE__)

static void expect_compact_at(const char *value, const char *want, int line) {
    char out[1024];
    size_t n = aotearoa_national_health_index_compact(value, out, sizeof out);
    if (n != strlen(want) || strcmp(out, want) != 0) {
        fprintf(stderr, "line %d: compact(\"%s\") = \"%s\", want \"%s\"\n", line, value, out, want);
        failures++;
    }
}

/* expect_compact(value, want) asserts the compact form of one value. */
#define expect_compact(value, want) expect_compact_at((value), (want), __LINE__)

/* Every worked example in spec/index.md, with its documented result. */
static const struct {
    const char *value;
    aotearoa_national_health_index_result want;
} worked[] = {
    {"ZZZ0016", AOTEAROA_NATIONAL_HEALTH_INDEX_OK},
    {"ZZZ0024", AOTEAROA_NATIONAL_HEALTH_INDEX_OK},
    {"ABC1235", AOTEAROA_NATIONAL_HEALTH_INDEX_OK},
    {"ZZZ0017", AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM},
    {"ZZI0016", AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE},
    {"zzz0016", AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS},
    {"ABC12DV", AOTEAROA_NATIONAL_HEALTH_INDEX_OK},
    {"ABC12D1", AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE},
    {"ABC12OV", AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE},
    {"ZZZ001", AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH},
    {"§ZZ0016", AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS},
};

#define WORKED_COUNT (sizeof worked / sizeof worked[0])

static void test_example_is_valid_and_every_constructor_agrees(void) {
    expect("ZZZ0016", AOTEAROA_NATIONAL_HEALTH_INDEX_OK);
    CHECK(aotearoa_national_health_index_is_valid("ZZZ0016"));
    aotearoa_national_health_index_value id;
    CHECK(aotearoa_national_health_index_parse("ZZZ0016", &id) == AOTEAROA_NATIONAL_HEALTH_INDEX_OK);
    CHECK(strcmp(id.compact, "ZZZ0016") == 0);
    aotearoa_national_health_index_value again;
    CHECK(aotearoa_national_health_index_parse(id.compact, &again) == AOTEAROA_NATIONAL_HEALTH_INDEX_OK);
    CHECK(strcmp(id.compact, again.compact) == 0);
    CHECK(aotearoa_national_health_index_parse("ZZZ0016", NULL) == AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS);
    CHECK(aotearoa_national_health_index_parse(NULL, NULL) == AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS);
    CHECK(aotearoa_national_health_index_parse(NULL, &again) == AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS && again.compact[0] == '\0');
}

static void test_worked_examples(void) {
    for (size_t i = 0; i < WORKED_COUNT; i++) {
        const char *value = worked[i].value;
        aotearoa_national_health_index_result want = worked[i].want;
        expect(value, want);
        CHECK(aotearoa_national_health_index_is_valid(value) == (want == AOTEAROA_NATIONAL_HEALTH_INDEX_OK));
        aotearoa_national_health_index_value id;
        CHECK(aotearoa_national_health_index_parse(value, &id) == want);
        if (want == AOTEAROA_NATIONAL_HEALTH_INDEX_OK) {
            char out[1024];
            aotearoa_national_health_index_compact(value, out, sizeof out);
            CHECK(strcmp(id.compact, out) == 0);
        } else {
            CHECK(id.compact[0] == '\0');
        }
    }
}

static void test_compact_is_idempotent(void) {
    expect_compact("ZZZ0016", "ZZZ0016");
    for (size_t i = 0; i < WORKED_COUNT; i++) {
        char once[1024];
        char twice[1024];
        aotearoa_national_health_index_compact(worked[i].value, once, sizeof once);
        aotearoa_national_health_index_compact(once, twice, sizeof twice);
        CHECK(strcmp(once, twice) == 0);
        expect(once, worked[i].want);
    }
}

static void test_compact_behaves_like_snprintf(void) {
    for (size_t i = 0; i < WORKED_COUNT; i++) {
        const char *value = worked[i].value;
        char full[1024];
        size_t n = aotearoa_national_health_index_compact(value, full, sizeof full);
        CHECK(n == strlen(full));
        CHECK(aotearoa_national_health_index_compact(value, NULL, 0) == n);
        for (size_t size = 1; size <= n + 2; size++) {
            char out[1040];
            memset(out, '#', sizeof out);
            CHECK(aotearoa_national_health_index_compact(value, out, size) == n);
            size_t kept = n < size ? n : size - 1;
            CHECK(strncmp(out, full, kept) == 0 && out[kept] == '\0');
            CHECK(out[size] == '#');
        }
    }
    char out[4] = "###";
    CHECK(aotearoa_national_health_index_compact(NULL, out, sizeof out) == 0 && out[0] == '\0');
    CHECK(aotearoa_national_health_index_compact("ZZZ0016", NULL, 8) == strlen("ZZZ0016"));
    CHECK(aotearoa_national_health_index_compact_n("ZZZ0016", strlen("ZZZ0016"), NULL, 8) == strlen("ZZZ0016"));
    CHECK(aotearoa_national_health_index_validate(NULL) == AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS && !aotearoa_national_health_index_is_valid(NULL));
}

/* Validates and compacts one value; the results must be in range and agree with each other. */
static void exercise(const char *value) {
    aotearoa_national_health_index_result result = aotearoa_national_health_index_validate(value);
    CHECK((unsigned)result <= (unsigned)AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE);
    CHECK(aotearoa_national_health_index_is_valid(value) == (result == AOTEAROA_NATIONAL_HEALTH_INDEX_OK));
    char small[8];
    size_t n = aotearoa_national_health_index_compact(value, small, sizeof small);
    char *full = malloc(n + 1);
    CHECK(full != NULL);
    if (full != NULL) {
        CHECK(aotearoa_national_health_index_compact(value, full, n + 1) == n && strlen(full) <= n);
        CHECK(aotearoa_national_health_index_validate(full) == result);
        free(full);
    }
}

static void test_validation_is_total(void) {
    static const char *const singles[] = {"\xc3\xa9", "\xe2\x82\xac", "\xf0\x9d\x9f\x98", "\001", "a", "Z", "-", " "};
    static const char *const doubles[] = {"\xc3\xa9", "\xc3\x9f", "\xc3\x91", "\xf0\x9d\x9f\x98"};
    const char *example = "ZZZ0016";
    size_t n = strlen(example);
    char buf[512];
    /* Replace each character (code point) of the example, and each pair, by multi-byte ones. */
    for (size_t i = 0; i < n;) {
        size_t len = 1;
        while (i + len < n && ((unsigned char)example[i + len] & 0xC0u) == 0x80u) {
            len++;
        }
        for (size_t k = 0; k < sizeof singles / sizeof singles[0]; k++) {
            snprintf(buf, sizeof buf, "%.*s%s%s", (int)i, example, singles[k], example + i + len);
            exercise(buf);
        }
        size_t next = i + len;
        if (next < n) {
            size_t len2 = 1;
            while (next + len2 < n && ((unsigned char)example[next + len2] & 0xC0u) == 0x80u) {
                len2++;
            }
            for (size_t k = 0; k < sizeof doubles / sizeof doubles[0]; k++) {
                snprintf(buf, sizeof buf, "%.*s%s%s", (int)i, example, doubles[k], example + next + len2);
                exercise(buf);
            }
        }
        i = next;
    }
    /* Repeated characters of every length up to 40. */
    static const char *const fills[] = {"0", "9", "A", "\xc3\xa9", "\xe2\x82\xac", "\xc2\xa7"};
    for (size_t k = 0; k < sizeof fills / sizeof fills[0]; k++) {
        buf[0] = '\0';
        for (size_t count = 0; count < 40; count++) {
            exercise(buf);
            strcat(buf, fills[k]);
        }
    }
    /* Very long strings, with and without separators: the heap path of validation. */
    static const char *const units[] = {"0", "1-", "A ", "\xc3\xa9", "ZZZ0016"};
    for (size_t k = 0; k < sizeof units / sizeof units[0]; k++) {
        size_t unit = strlen(units[k]);
        size_t total = 300000 / unit * unit;
        char *big = malloc(total + 1);
        CHECK(big != NULL);
        if (big == NULL) {
            continue;
        }
        for (size_t at = 0; at < total; at += unit) {
            memcpy(big + at, units[k], unit);
        }
        big[total] = '\0';
        exercise(big);
        free(big);
    }
    /* A NUL byte inside a string given with its length. */
    aotearoa_national_health_index_result nul_res = aotearoa_national_health_index_validate_n("ZZZ0016" "\0", 8);
    CHECK(nul_res != AOTEAROA_NATIONAL_HEALTH_INDEX_OK && (unsigned)nul_res <= (unsigned)AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE);
    CHECK(!aotearoa_national_health_index_is_valid_n("ZZZ0016" "\0", 8));
    CHECK(aotearoa_national_health_index_validate_n(NULL, 0) == AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS && !aotearoa_national_health_index_is_valid_n(NULL, 0));
    CHECK(aotearoa_national_health_index_validate_n("ZZZ0016", strlen("ZZZ0016")) == AOTEAROA_NATIONAL_HEALTH_INDEX_OK);
    CHECK(aotearoa_national_health_index_is_valid_n("ZZZ0016", strlen("ZZZ0016")));
    char nul_out[8];
    CHECK(aotearoa_national_health_index_compact_n("\0", 1, nul_out, sizeof nul_out) == 1 && nul_out[0] == '\0');
    /* Invalid UTF-8 is a string too. */
    exercise("\xff\xfe");
    exercise("\x80");
    exercise("");
}

static void test_errors_name_the_rule_and_never_echo_the_input(void) {
    CHECK(aotearoa_national_health_index_validate("§ZZ0016") == AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS);
    const char *text = aotearoa_national_health_index_describe(aotearoa_national_health_index_validate("§ZZ0016"));
    CHECK(strcmp(text, "characters that cannot appear in this identifier") == 0);
    CHECK(strstr(text, "\xc2\xa7") == NULL);
    CHECK(strcmp(aotearoa_national_health_index_describe(AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM), "the check digit or check letter does not match") == 0);
    CHECK(strcmp(aotearoa_national_health_index_describe(AOTEAROA_NATIONAL_HEALTH_INDEX_OK), "valid") == 0);
    CHECK(strcmp(aotearoa_national_health_index_describe((aotearoa_national_health_index_result)99), "unknown result") == 0);
    CHECK(AOTEAROA_NATIONAL_HEALTH_INDEX_OK == 0 && AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS == 1 && AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH == 2 && AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM == 3 && AOTEAROA_NATIONAL_HEALTH_INDEX_DATE == 4 && AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE == 5);
}

/* ---------------------------------------------------------------------------------------------
 * The README's code examples, compiled and run here so that the README cannot drift from the
 * code. Generated from the same snippets as the README. */

/* README: 1. Validate what the user typed */
#include <assert.h>
#include "aotearoa_national_health_index.h"

void example_validate(void) {
    const char *typed = "ZZZ0016";
    if (aotearoa_national_health_index_validate(typed) == AOTEAROA_NATIONAL_HEALTH_INDEX_OK) {
        /* Accept the value. */
    }
    assert(aotearoa_national_health_index_is_valid(typed));
}

/* README: 2. Tell the user what is wrong */
#include <assert.h>
#include <string.h>
#include "aotearoa_national_health_index.h"

static const char *message(aotearoa_national_health_index_result result) {
    switch (result) {
    case AOTEAROA_NATIONAL_HEALTH_INDEX_OK:
        return "";
    case AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS:
        return "This number contains characters that are not allowed.";
    case AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH:
        return "This number has the wrong number of characters.";
    case AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM:
        return "This number looks mistyped: its check digit does not match.";
    case AOTEAROA_NATIONAL_HEALTH_INDEX_DATE:
        return "The date of birth in this number is not a real date.";
    case AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE:
        return "This number does not follow the issuing rules.";
    }
    return "This number is not valid.";
}

void example_message(void) {
    assert(strcmp(message(aotearoa_national_health_index_validate("§ZZ0016")), "This number contains characters that are not allowed.") == 0);
}

/* README: 3. Keep the validated value */
#include <assert.h>
#include <string.h>
#include "aotearoa_national_health_index.h"

void example_parse(void) {
    aotearoa_national_health_index_value id;
    if (aotearoa_national_health_index_parse("ZZZ0016", &id) == AOTEAROA_NATIONAL_HEALTH_INDEX_OK) {
        /* id.compact holds the compact form, ready to store. */
        assert(strcmp(id.compact, "ZZZ0016") == 0);
    }
}

/* README: 4. Normalize before storing */
#include <assert.h>
#include <string.h>
#include "aotearoa_national_health_index.h"

void example_compact(void) {
    char out[64];
    /* Returns the length the compact form needs, like snprintf. */
    size_t needed = aotearoa_national_health_index_compact("ZZZ0016", out, sizeof out);
    assert(needed < sizeof out);
    assert(strcmp(out, "ZZZ0016") == 0);
}

/* README: 5. Check many values at once */
#include <assert.h>
#include "aotearoa_national_health_index.h"

void example_many(void) {
    const char *inputs[] = {"ZZZ0016", "§ZZ0016", ""};
    size_t accepted = 0;
    size_t problems = 0;
    for (size_t i = 0; i < sizeof inputs / sizeof inputs[0]; i++) {
        if (aotearoa_national_health_index_is_valid(inputs[i])) {
            accepted++;
        } else {
            problems++;
        }
    }
    assert(accepted == 1 && problems == 2);
}

/* README: 6. Describe an invalid value */
#include <assert.h>
#include <string.h>
#include "aotearoa_national_health_index.h"

void example_describe(void) {
    aotearoa_national_health_index_result result = aotearoa_national_health_index_validate("§ZZ0016");
    assert(result == AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS);
    /* The description names the rule; it never contains any part of the input. */
    assert(strcmp(aotearoa_national_health_index_describe(result), "characters that cannot appear in this identifier") == 0);
}

/* ---------------------------------------------------------------------------------------------
 * Scheme-specific cases, ported from the Rust crate's tests. */

static void test_checks_the_original_format(void) {
    // A valid original-format number whose check digit matches.
    expect("ZZZ0024", AOTEAROA_NATIONAL_HEALTH_INDEX_OK);
    // Another valid number with ordinary letters, from the published test range.
    expect("ABC1235", AOTEAROA_NATIONAL_HEALTH_INDEX_OK);
    // The same payload as a valid number with a wrong final digit fails the check.
    expect("ZZZ0017", AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM);
    // The letter I is not in the NHI alphabet, so the shape is wrong.
    expect("ZZI0016", AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE);
    // Lower-case letters are not accepted.
    expect("zzz0016", AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS);
}
static void test_accepts_the_new_format_shape(void) {
    // AAANNAX: the new format is accepted on shape alone.
    expect("ABC12DV", AOTEAROA_NATIONAL_HEALTH_INDEX_OK);
    // A letter then a digit at the end fits neither format.
    expect("ABC12D1", AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE);
    // The letter O is excluded from the alphabet in the new format too.
    expect("ABC12OV", AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE);
}

static void test_covers_worked_cases(void) {
    expect("ZZZ001", AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH);
}

int main(void) {
    test_example_is_valid_and_every_constructor_agrees();
    test_worked_examples();
    test_compact_is_idempotent();
    test_compact_behaves_like_snprintf();
    test_validation_is_total();
    test_errors_name_the_rule_and_never_echo_the_input();
    example_validate();
    example_message();
    example_parse();
    example_compact();
    example_many();
    example_describe();
    test_checks_the_original_format();
    test_accepts_the_new_format_shape();
    test_covers_worked_cases();
    if (failures != 0) {
        fprintf(stderr, "aotearoa_national_health_index: %d check(s) failed\n", failures);
        return EXIT_FAILURE;
    }
    printf("aotearoa_national_health_index: all tests passed\n");
    return EXIT_SUCCESS;
}
