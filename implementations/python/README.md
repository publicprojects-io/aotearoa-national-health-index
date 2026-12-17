# aotearoa-national-health-index-with-python

Validate the **National Health Index (NHI) Number** of **New Zealand** — National Health Index (NHI) Number (Aotearoa) — in Python.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Python twin of the Rust crate [`aotearoa-national-health-index`](https://github.com/publicprojects-io/aotearoa-national-health-index/tree/main/implementations/rust): same rules, same results.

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

```sh
pip install publicprojects-aotearoa-national-health-index
```

The package needs Python 3.10 or later and has no dependencies. Import it as `publicprojects_aotearoa_national_health_index`; it ships type information (`py.typed`), so mypy and other type checkers see its full API.

## Quick start

```python
from publicprojects_aotearoa_national_health_index import ErrorKind, is_valid, validate

# A well-formed value passes.
validate("ZZZ0016")  # None
is_valid("ZZZ0016")  # True

# A malformed value fails with the rule it broke.
validate("§ZZ0016") is ErrorKind.CHARACTERS  # True
```

## Tutorial

### 1. Validate what the user typed

```python
from publicprojects_aotearoa_national_health_index import is_valid, validate

typed = "ZZZ0016"
if validate(typed) is None:
    # Accept the value.
    pass
assert is_valid(typed)
```

### 2. Tell the user what is wrong

```python
from publicprojects_aotearoa_national_health_index import ErrorKind, validate

messages = {
    ErrorKind.CHARACTERS: "This number contains characters that are not allowed.",
    ErrorKind.LENGTH: "This number has the wrong number of characters.",
    ErrorKind.CHECKSUM: "This number looks mistyped: its check digit does not match.",
    ErrorKind.DATE: "The date of birth in this number is not a real date.",
    ErrorKind.STRUCTURE: "This number does not follow the issuing rules.",
}

error = validate("§ZZ0016")
assert error is not None
assert messages[error] == "This number contains characters that are not allowed."
```

### 3. Keep the validated value

```python
from publicprojects_aotearoa_national_health_index import AotearoaNationalHealthIndex

number = AotearoaNationalHealthIndex.parse("ZZZ0016")
assert number.value == "ZZZ0016"
assert str(number) == "ZZZ0016"
assert f"stored {len(number.value)} characters" == "stored 7 characters"
```

### 4. Normalize before storing

```python
from publicprojects_aotearoa_national_health_index import compact

assert compact("ZZZ0016") == "ZZZ0016"
```

### 5. Check many values at once

```python
from publicprojects_aotearoa_national_health_index import is_valid, validate

inputs = ["ZZZ0016", "§ZZ0016", ""]
accepted = [value for value in inputs if is_valid(value)]
assert accepted == ["ZZZ0016"]

problems = sum(1 for value in inputs if validate(value) is not None)
assert problems == 2
```

### 6. Catch an invalid value

```python
from publicprojects_aotearoa_national_health_index import (
    AotearoaNationalHealthIndex,
    ErrorKind,
    IdentifierError,
)

try:
    AotearoaNationalHealthIndex.parse("§ZZ0016")
except IdentifierError as error:
    assert error.kind is ErrorKind.CHARACTERS
    assert str(error) == ErrorKind.CHARACTERS.description
else:
    raise AssertionError("expected IdentifierError")

assert AotearoaNationalHealthIndex.try_parse("§ZZ0016") is None
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `ZZZ0016` | `None` |
| `ZZZ0024` | `None` |
| `ABC1235` | `None` |
| `ZZZ0017` | `ErrorKind.CHECKSUM` |
| `ZZI0016` | `ErrorKind.STRUCTURE` |
| `zzz0016` | `ErrorKind.CHARACTERS` |
| `ABC12DV` | `None` |
| `ABC12D1` | `ErrorKind.STRUCTURE` |
| `ABC12OV` | `ErrorKind.STRUCTURE` |
| `ZZZ001` | `ErrorKind.LENGTH` |
| `§ZZ0016` | `ErrorKind.CHARACTERS` |

## Format

Seven-character identifier (three letters, four digits). The legacy AAANNNC format uses a Modulus-11 check digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses a Modulus-23 check digit instead, to extend the identifier space.

## Validation rules

Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against the HISO 10046 standard, so for that format only the shape is checked.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `ErrorKind.CHARACTERS` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `zzz0016` |
| `ErrorKind.LENGTH` | too few or too many characters once separators are removed | `ZZZ001` |
| `ErrorKind.STRUCTURE` | a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued | `ZZI0016` |
| `ErrorKind.CHECKSUM` | the check digit or check letter does not match the rest of the number, which usually means a typing mistake | `ZZZ0017` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `validate(value: str) -> ErrorKind | None` | Check a value; on failure, name the rule it broke. |
| `is_valid(value: str) -> bool` | Check a value when only yes or no matters. |
| `compact(value: str) -> str` | The normalized form that is validated and stored. |
| `AotearoaNationalHealthIndex` | A validated, immutable value: `AotearoaNationalHealthIndex(value)` or `AotearoaNationalHealthIndex.parse(value)` (raise `IdentifierError`), `AotearoaNationalHealthIndex.try_parse(value)` (returns `None`), `.value`, `str()`; equality, hashing and ordering use the compact form. |
| `ErrorKind` | Enum `CHARACTERS`, `LENGTH`, `CHECKSUM`, `DATE`, `STRUCTURE`; `.description` gives a fixed description. |
| `IdentifierError` | Raised by `parse`; `.kind` names the rule. Subclass of `ValueError`. |

A value that is not a `str` is a programming error, not invalid data: every function raises `TypeError` for it. Full documentation is in the docstrings (`help(publicprojects_aotearoa_national_health_index)`).

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the docstrings and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Fully typed (`mypy --strict`), `ruff` clean; ASCII-only character tests (never `str.isdigit`, which accepts other scripts), as the Rust crate's byte tests.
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
pytest                  # unit tests, worked examples and the README examples
mypy                    # strict type check of src and tests
ruff check && ruff format --check
```

## References

- [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)
- [Specification](spec/index.md)
- Lily Design System `aotearoa-national-health-index-input` and `aotearoa-national-health-index-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
