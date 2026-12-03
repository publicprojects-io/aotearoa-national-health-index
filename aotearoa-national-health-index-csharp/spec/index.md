# Spec: National Health Index (NHI) Number (New Zealand) — C#

- **Package**: `PublicProjects.AotearoaNationalHealthIndex`
- **Source**: [`src/PublicProjects.AotearoaNationalHealthIndex/AotearoaNationalHealthIndex.cs`](../src/PublicProjects.AotearoaNationalHealthIndex/AotearoaNationalHealthIndex.cs)
- **Status**: implemented
- **Twin**: the Rust crate `aotearoa-national-health-index`, whose spec has the same rules and worked examples
- **Rules source**: Lily Design System `aotearoa-national-health-index` components and validator; [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)

This file is the contract for the package and the source of truth. Where the code, the
XML documentation, the README or the tests disagree with it, this file wins: fix the other file, or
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

### `AotearoaNationalHealthIndex.Compact(string value) : string`

- The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
- Total over strings; throws `ArgumentNullException` only for null.
- Idempotent: `Compact(Compact(x)) == Compact(x)`.

| Input | `compact` |
|---|---|
| `ZZZ0016` | `ZZZ0016` |

## Contract

### `AotearoaNationalHealthIndex.Validate(string value) : AotearoaNationalHealthIndexError?`

- Validates the compact form; therefore validating `x` and validating `compact(x)` agree.
- Rules: Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against the HISO 10046 standard, so for that format only the shape is checked.
- The rules are tried in this order and the first broken is returned:

1. `AotearoaNationalHealthIndexError.Characters`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
2. `AotearoaNationalHealthIndexError.Length`: too few or too many characters once separators are removed.
3. `AotearoaNationalHealthIndexError.Structure`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
4. `AotearoaNationalHealthIndexError.Checksum`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.

- Nothing is repaired: no trimming to length, padding, re-casing or guessing.
- `null` means well formed, not issued.
- For every string, the result is the same as the Rust crate's `validate`
  (`Ok(())` ↔ `null`, `Err(Error::K)` ↔ `AotearoaNationalHealthIndexError.K`).

- `AotearoaNationalHealthIndex.IsValid(x)` is true exactly when `Validate(x)` is null; it is false for null.
- `AotearoaNationalHealthIndex.Parse(x)` throws `AotearoaNationalHealthIndexException` with `Error == e` exactly when `Validate(x) == e`; otherwise it holds `Compact(x)`.
- `AotearoaNationalHealthIndex.TryParse(x, out id)` returns false exactly when `Parse` would throw.
- `Value` and `ToString()` give the compact form; equality and hashing compare it.
- The constructor is private; `default` holds an empty string and was never validated.

### Error kinds

| Kind | Description | Reachable in this package |
|---|---|---|
| `AotearoaNationalHealthIndexError.Characters` | `characters that cannot appear in this identifier` | yes |
| `AotearoaNationalHealthIndexError.Length` | `the wrong number of characters` | yes |
| `AotearoaNationalHealthIndexError.Checksum` | `the check digit or check letter does not match` | yes |
| `AotearoaNationalHealthIndexError.Date` | `an embedded date that is not a real calendar date` | no |
| `AotearoaNationalHealthIndexError.Structure` | `a structural rule of the scheme is broken` | yes |

No error carries any part of the input.

## Worked examples

Each row is asserted by the package's tests, and by the Rust twin's.

| Input | Result |
|---|---|
| `ZZZ0016` | `null` |
| `ZZZ0024` | `null` |
| `ABC1235` | `null` |
| `ZZZ0017` | `AotearoaNationalHealthIndexError.Checksum` |
| `ZZI0016` | `AotearoaNationalHealthIndexError.Structure` |
| `zzz0016` | `AotearoaNationalHealthIndexError.Characters` |
| `ABC12DV` | `null` |
| `ABC12D1` | `AotearoaNationalHealthIndexError.Structure` |
| `ABC12OV` | `AotearoaNationalHealthIndexError.Structure` |
| `ZZZ001` | `AotearoaNationalHealthIndexError.Length` |
| `§ZZ0016` | `AotearoaNationalHealthIndexError.Characters` |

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
2. the code in `src/PublicProjects.AotearoaNationalHealthIndex/AotearoaNationalHealthIndex.cs`, and the Rust twin's;
3. the XML documentation and the README;
4. the tests, including the worked examples table above.

## References

- [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)
- Lily Design System `aotearoa-national-health-index-input` and `aotearoa-national-health-index-view` component documentation.
