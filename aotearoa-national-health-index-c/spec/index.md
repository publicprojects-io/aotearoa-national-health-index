# Spec: National Health Index (NHI) Number (New Zealand) — C

- **Package**: `aotearoa-national-health-index-with-c`
- **Source**: [`src/aotearoa_national_health_index.c`](../src/aotearoa_national_health_index.c)
- **Status**: implemented
- **Twin**: the Rust crate `aotearoa-national-health-index`, whose spec has the same rules and worked examples
- **Rules source**: Lily Design System `aotearoa-national-health-index` components and validator; [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)

This file is the contract for the package and the source of truth. Where the code, the
Doxygen comments, the README or the tests disagree with it, this file wins: fix the other file, or
change this spec on purpose and bring the others, and the Rust twin, into line in the same change.

## Identifier

| | |
|---|---|
| Country | New Zealand (Aotearoa) |
| ISO 3166 code | `NZ` |
| Identifier | National Health Index (NHI) Number |
| Native name | National Health Index (NHI) Number |
| Check digit | yes |

Seven-character identifier (three letters, four digits) assigned to every person who uses health or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses a Modulus-23 check digit instead, to extend the identifier space.

Where a person finds it: Printed on prescriptions, hospital and GP correspondence, and visible in patient portals such as Manage My Health.

## Format

Seven-character identifier (three letters, four digits). The legacy AAANNNC format uses a Modulus-11 check digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses a Modulus-23 check digit instead, to extend the identifier space.

## Normalization

### `size_t aotearoa_national_health_index_compact(const char *value, char *out, size_t out_size)`

- The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
- Total over strings; `NULL` compacts to the empty string; returns the full length and writes at most `out_size` bytes, NUL included.
- Idempotent: `compact(compact(x)) == compact(x)`.

| Input | `compact` |
|---|---|
| `ZZZ0016` | `ZZZ0016` |

## Contract

### `aotearoa_national_health_index_result aotearoa_national_health_index_validate(const char *value)`

- Validates the compact form; therefore validating `x` and validating `compact(x)` agree.
- Rules: Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against the HISO 10046 standard, so for that format only the shape is checked.
- The rules are tried in this order and the first broken is returned:

1. `AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
2. `AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH`: too few or too many characters once separators are removed.
3. `AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
4. `AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.

- Nothing is repaired: no trimming to length, padding, re-casing or guessing.
- `AOTEAROA_NATIONAL_HEALTH_INDEX_OK` means well formed, not issued.
- For every string, the result is the same as the Rust crate's `validate`
  (`Ok(())` ↔ `AOTEAROA_NATIONAL_HEALTH_INDEX_OK`, `Err(Error::K)` ↔ `AOTEAROA_NATIONAL_HEALTH_INDEX_K`).

- `aotearoa_national_health_index_validate` returns `AOTEAROA_NATIONAL_HEALTH_INDEX_OK` (zero) or exactly one of the five error kinds; `NULL` gives `AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS`.
- `aotearoa_national_health_index_is_valid(x)` is true exactly when `aotearoa_national_health_index_validate(x)` is `AOTEAROA_NATIONAL_HEALTH_INDEX_OK`.
- `aotearoa_national_health_index_compact(x, out, size)` returns the length of the compact form and, when `out` is not `NULL` and `size` is not zero, writes as much of it as fits followed by a NUL (as `snprintf` does); `out` may be `NULL` (then nothing is written).
- `aotearoa_national_health_index_parse(x, &v)` returns what `aotearoa_national_health_index_validate(x)` returns; on `AOTEAROA_NATIONAL_HEALTH_INDEX_OK`, `v.compact` holds the compact form, otherwise the empty string.
- `aotearoa_national_health_index_describe(k)` returns the fixed description of `k`, the same text as the Rust crate's `Display`.

### Error kinds

| Kind | Description | Reachable in this package |
|---|---|---|
| `AOTEAROA_NATIONAL_HEALTH_INDEX_CHARACTERS` | `characters that cannot appear in this identifier` | yes |
| `AOTEAROA_NATIONAL_HEALTH_INDEX_LENGTH` | `the wrong number of characters` | yes |
| `AOTEAROA_NATIONAL_HEALTH_INDEX_CHECKSUM` | `the check digit or check letter does not match` | yes |
| `AOTEAROA_NATIONAL_HEALTH_INDEX_DATE` | `an embedded date that is not a real calendar date` | no |
| `AOTEAROA_NATIONAL_HEALTH_INDEX_STRUCTURE` | `a structural rule of the scheme is broken` | yes |

No error carries any part of the input.

## Worked examples

Each row is asserted by the package's tests, and by the Rust twin's.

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

## Invariants

- Pure: no I/O, no global state, no locale; the same input always gives the same result.
- Total: no string makes validation fail with anything other than an error kind, including empty
  strings, multi-byte characters at any position and strings of any length.
- No runtime dependencies, no code shared with other packages.
- Errors never echo the input.

## Out of scope

- Whether the identifier was issued, is current, or belongs to a particular person.
- Formatting an identifier for display with separators.
- Other identifiers issued by the same authority with a different shape.

## Change workflow

A change to a rule, a signature or an error condition updates, together and in the same change:

1. this file, and the Rust twin's spec;
2. the code in `src/aotearoa_national_health_index.c`, and the Rust twin's;
3. the Doxygen comments and the README;
4. the tests, including the worked examples table above.

## References

- [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)
- Lily Design System `aotearoa-national-health-index-input` and `aotearoa-national-health-index-view` component documentation.
