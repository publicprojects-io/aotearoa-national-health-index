# aotearoa-national-health-index-with-c

Validate the **National Health Index (NHI) Number** of **New Zealand** — National Health Index (NHI) Number (Aotearoa) — in C.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The C twin of the Rust crate [`aotearoa-national-health-index`](https://github.com/publicprojects-io/aotearoa-national-health-index/tree/main/implementations/rust): same rules, same results.

## Introduction

Seven-character identifier (three letters, four digits) assigned to every person who uses health or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses a Modulus-23 check digit instead, to extend the identifier space.

**Where to find it:** Printed on prescriptions, hospital and GP correspondence, and visible in patient portals such as Manage My Health.

| | |
|---|---|
| Country | New Zealand (Aotearoa), ISO 3166 code `NZ` |
| Identifier | National Health Index (NHI) Number |
| Native name | National Health Index (NHI) Number |
| Check digit | yes, verified by this package |

People mistype identifiers. A check digit, where the scheme has one, catches most single-digit
mistakes and swapped neighbours; format and date rules catch much of the rest. Validating at
the point of entry turns a silent data-quality problem into an immediate, specific message.

Validation is not verification. A valid value is well formed; only the issuing authority can say
whether it was issued, and to whom.

## Installation

Copy `include/aotearoa_national_health_index.h` and `src/aotearoa_national_health_index.c` into your project, or build the static library:

```sh
make            # build/libaotearoa_national_health_index.a
make test       # unit tests, worked examples, README examples, and a sanitizer run
```

or with CMake:

```sh
cmake -S . -B build/cmake && cmake --build build/cmake && ctest --test-dir build/cmake
```

The library needs a C11 compiler and nothing else: no allocation in the common case, no global state, no locale. Include it as `#include "aotearoa_national_health_index.h"`.

## Quick start

```c
#include "aotearoa_national_health_index.h"

/* A well-formed value passes. */
aotearoa_national_health_index_validate("ZZZ0016"); /* AOTEAROA_NATIONAL_HEALTH_INDEX_OK */
aotearoa_national_health_index_is_valid("ZZZ0016"); /* true */

/* A malformed value fails with the rule it broke. */
aotearoa_national_health_index_validate("§ZZ0016"); /* AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS */
```

## Tutorial

### 1. Validate what the user typed

```c
#include <assert.h>
#include "aotearoa_national_health_index.h"

void example_validate(void) {
    const char *typed = "ZZZ0016";
    if (aotearoa_national_health_index_validate(typed) == AOTEAROA_NATIONAL_HEALTH_INDEX_OK) {
        /* Accept the value. */
    }
    assert(aotearoa_national_health_index_is_valid(typed));
}
```

### 2. Tell the user what is wrong

```c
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
```

### 3. Keep the validated value

```c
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
```

### 4. Normalize before storing

```c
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
```

### 5. Check many values at once

```c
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
```

### 6. Describe an invalid value

```c
#include <assert.h>
#include <string.h>
#include "aotearoa_national_health_index.h"

void example_describe(void) {
    aotearoa_national_health_index_result result = aotearoa_national_health_index_validate("§ZZ0016");
    assert(result == AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS);
    /* The description names the rule; it never contains any part of the input. */
    assert(strcmp(aotearoa_national_health_index_describe(result), "characters that cannot appear in this identifier") == 0);
}
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `ZZZ0016` | `AOTEAROA_NATIONAL_HEALTH_INDEX_OK` |
| `ZZZ0024` | `AOTEAROA_NATIONAL_HEALTH_INDEX_OK` |
| `ABC1235` | `AOTEAROA_NATIONAL_HEALTH_INDEX_OK` |
| `ZZZ0017` | `AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM` |
| `ZZI0016` | `AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE` |
| `zzz0016` | `AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS` |
| `ABC12DV` | `AOTEAROA_NATIONAL_HEALTH_INDEX_OK` |
| `ABC12D1` | `AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE` |
| `ABC12OV` | `AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE` |
| `ZZZ001` | `AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH` |
| `§ZZ0016` | `AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS` |

## Format

Seven-character identifier (three letters, four digits). The legacy AAANNNC format uses a Modulus-11 check digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses a Modulus-23 check digit instead, to extend the identifier space.

## Validation rules

Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against the HISO 10046 standard, so for that format only the shape is checked.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `zzz0016` |
| `AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH` | too few or too many characters once separators are removed | `ZZZ001` |
| `AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE` | a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued | `ZZI0016` |
| `AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM` | the check digit or check letter does not match the rest of the number, which usually means a typing mistake | `ZZZ0017` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `aotearoa_national_health_index_result aotearoa_national_health_index_validate(const char *value)` | Check a value: `AOTEAROA_NATIONAL_HEALTH_INDEX_OK`, or the kind of the first rule it broke. |
| `bool aotearoa_national_health_index_is_valid(const char *value)` | Check a value when only yes or no matters. |
| `size_t aotearoa_national_health_index_compact(const char *value, char *out, size_t out_size)` | Write the normalized form that is validated and stored; returns the length it needs, like `snprintf`. |
| `aotearoa_national_health_index_validate_n`, `aotearoa_national_health_index_is_valid_n`, `aotearoa_national_health_index_compact_n` | The same, for a string given by pointer and length (which may hold NUL bytes). |
| `aotearoa_national_health_index_result aotearoa_national_health_index_parse(const char *value, aotearoa_national_health_index_value *out)` | Validate and keep the compact form in a `aotearoa_national_health_index_value`. |
| `const char *aotearoa_national_health_index_describe(aotearoa_national_health_index_result result)` | A short description of the rule, which never contains any part of the input. |
| `aotearoa_national_health_index_result` | `AOTEAROA_NATIONAL_HEALTH_INDEX_OK` (0), `AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS`, `AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH`, `AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM`, `AOTEAROA_NATIONAL_HEALTH_INDEX_DATE`, `AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE`. |

Every function is total over NUL-terminated strings, of any length and any bytes, and never reads or writes out of bounds. A `NULL` value is rejected as `AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS` (and compacts to the empty string). Every public symbol starts with `aotearoa_national_health_index_` or `AOTEAROA_NATIONAL_HEALTH_INDEX_`, so this library links together with the other libraries of its family. Full documentation is in the Doxygen comments of `include/aotearoa_national_health_index.h`.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the Doxygen comments and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Built with `-std=c11 -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion`, and tested under AddressSanitizer and UndefinedBehaviorSanitizer; byte-level ASCII tests, as the Rust crate's.
- **No allocation in the common case.** The compact form is built in a 256-byte stack buffer; only a compact form longer than that (far beyond any identifier) is built on the heap, so even a very long string gets exactly the Rust crate's answer.
- **Same as Rust.** Results match the Rust crate `aotearoa-national-health-index` for every input.

## Privacy and security

A national identifier is personal data, and in many countries a sensitive one. Validate it where
it is entered; store it only where it is needed; keep it out of logs, URLs, analytics and error
messages. This package never logs, stores or transmits anything, and its errors carry no part
of the input.

## Limitations

- A valid value is well formed, not necessarily issued, current or belonging to the person who
  presents it. Only the issuing authority can confirm that.
- Only published rules are applied. The check digit is verified.
- Rules follow the scheme as documented in the references below; issuing practice can change.

## Development

```sh
make test    # unit tests, worked examples, README examples, sanitizer run
make clean
```

## References

- [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)
- [Specification](spec/index.md)
- Lily Design System `aotearoa-national-health-index-input` and `aotearoa-national-health-index-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
