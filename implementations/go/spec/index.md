# Spec: National Health Index (NHI) Number (New Zealand) — Go

- **Package**: `github.com/publicprojects-io/aotearoa-national-health-index/implementations/go`
- **Source**: [`aotearoa_national_health_index.go`](../aotearoa_national_health_index.go)
- **Status**: implemented
- **Twin**: the Rust crate `aotearoa-national-health-index`, whose spec has the same rules and worked examples
- **Rules source**: Lily Design System `aotearoa-national-health-index` components and validator; [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)

This file is the contract for the package and the source of truth. Where the code, the
Go doc comments, the README or the tests disagree with it, this file wins: fix the other file, or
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

### `Compact(value string) string`

- The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
- Total over strings; never panics.
- Idempotent: `Compact(Compact(x)) == Compact(x)`.

| Input | `compact` |
|---|---|
| `ZZZ0016` | `ZZZ0016` |

## Contract

### `Validate(value string) error`

- Validates the compact form; therefore validating `x` and validating `compact(x)` agree.
- Rules: Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against the HISO 10046 standard, so for that format only the shape is checked.
- The rules are tried in this order and the first broken is returned:

1. `Characters`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
2. `Length`: too few or too many characters once separators are removed.
3. `Structure`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
4. `Checksum`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.

- Nothing is repaired: no trimming to length, padding, re-casing or guessing.
- `nil` means well formed, not issued.
- For every string, the result is the same as the Rust crate's `validate`
  (`Ok(())` ↔ `nil`, `Err(Error::K)` ↔ the `ErrorKind` constant `K`).

- `Validate` returns either `nil` or an `ErrorKind` value.
- `IsValid(x)` is true exactly when `Validate(x)` is nil.
- `Parse(x)` returns the error `e` exactly when `Validate(x)` returns `e`; otherwise a `AotearoaNationalHealthIndex` holding `Compact(x)`.
- `AotearoaNationalHealthIndex.String()` and `MarshalText` give the compact form; `UnmarshalText` validates as `Parse` does; two values are `==` when their compact forms are equal.
- The zero `AotearoaNationalHealthIndex` holds an empty string and was never validated.

### Error kinds

| Kind | Description | Reachable in this package |
|---|---|---|
| `Characters` | `characters that cannot appear in this identifier` | yes |
| `Length` | `the wrong number of characters` | yes |
| `Checksum` | `the check digit or check letter does not match` | yes |
| `Date` | `an embedded date that is not a real calendar date` | no |
| `Structure` | `a structural rule of the scheme is broken` | yes |

No error carries any part of the input.

## Worked examples

Each row is asserted by the package's tests, and by the Rust twin's.

| Input | Result |
|---|---|
| `ZZZ0016` | `nil` |
| `ZZZ0024` | `nil` |
| `ABC1235` | `nil` |
| `ZZZ0017` | `aotearoa_national_health_index.Checksum` |
| `ZZI0016` | `aotearoa_national_health_index.Structure` |
| `zzz0016` | `aotearoa_national_health_index.Characters` |
| `ABC12DV` | `nil` |
| `ABC12D1` | `aotearoa_national_health_index.Structure` |
| `ABC12OV` | `aotearoa_national_health_index.Structure` |
| `ZZZ001` | `aotearoa_national_health_index.Length` |
| `§ZZ0016` | `aotearoa_national_health_index.Characters` |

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
2. the code in `aotearoa_national_health_index.go`, and the Rust twin's;
3. the Go doc comments and the README;
4. the tests, including the worked examples table above.

## References

- [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)
- Lily Design System `aotearoa-national-health-index-input` and `aotearoa-national-health-index-view` component documentation.
