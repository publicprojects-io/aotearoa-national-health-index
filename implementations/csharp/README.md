# PublicProjects.AotearoaNationalHealthIndex

Validate the **National Health Index (NHI) Number** of **New Zealand** — National Health Index (NHI) Number (Aotearoa) — in C#.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The C# twin of the Rust crate [`aotearoa-national-health-index`](https://github.com/publicprojects-io/aotearoa-national-health-index/tree/main/implementations/rust): same rules, same results.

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
dotnet add package PublicProjects.AotearoaNationalHealthIndex
```

The package targets .NET 8 or later. Everything is in the `PublicProjects` namespace, under names unique to this identifier, so it can be used alongside the other identifier packages of this family.

## Quick start

```csharp
using PublicProjects;

// A well-formed value passes.
AotearoaNationalHealthIndex.Validate("ZZZ0016"); // null
AotearoaNationalHealthIndex.IsValid("ZZZ0016"); // true

// A malformed value fails with the rule it broke.
AotearoaNationalHealthIndex.Validate("\u00a7ZZ0016"); // AotearoaNationalHealthIndexError.Characters
```

## Tutorial

### 1. Validate what the user typed

```csharp
using PublicProjects;
using Xunit;

var typed = "ZZZ0016";
if (AotearoaNationalHealthIndex.Validate(typed) is null)
{
    // Accept the value.
}
Assert.True(AotearoaNationalHealthIndex.IsValid(typed));
```

### 2. Tell the user what is wrong

```csharp
using PublicProjects;
using Xunit;

static string Message(AotearoaNationalHealthIndexError error) => error switch
{
        AotearoaNationalHealthIndexError.Characters => "This number contains characters that are not allowed.",
        AotearoaNationalHealthIndexError.Length => "This number has the wrong number of characters.",
        AotearoaNationalHealthIndexError.Checksum => "This number looks mistyped: its check digit does not match.",
        AotearoaNationalHealthIndexError.Date => "The date of birth in this number is not a real date.",
        AotearoaNationalHealthIndexError.Structure => "This number does not follow the issuing rules.",
    _ => "This number is not valid.",
};

var error = AotearoaNationalHealthIndex.Validate("\u00a7ZZ0016");
Assert.Equal("This number contains characters that are not allowed.", error is { } e ? Message(e) : "");
```

### 3. Keep the validated value

```csharp
using PublicProjects;
using Xunit;

static string Record(AotearoaNationalHealthIndex id) => $"stored {id.Value.Length} characters";

var id = AotearoaNationalHealthIndex.Parse("ZZZ0016");
Assert.Equal("ZZZ0016", id.Value);
Assert.Equal("stored 7 characters", Record(id));
```

### 4. Normalize before storing

```csharp
using PublicProjects;
using Xunit;

Assert.Equal("ZZZ0016", AotearoaNationalHealthIndex.Compact("ZZZ0016"));
```

### 5. Check many values at once

```csharp
using PublicProjects;
using Xunit;

string[] inputs = ["ZZZ0016", "\u00a7ZZ0016", ""];
var accepted = inputs.Where(AotearoaNationalHealthIndex.IsValid).ToArray();
Assert.Equal(new[] { "ZZZ0016" }, accepted);

var problems = inputs.Select(AotearoaNationalHealthIndex.Validate).Where(error => error is not null).ToArray();
Assert.Equal(2, problems.Length);
```

### 6. Catch an invalid value

```csharp
using PublicProjects;
using Xunit;

var thrown = Assert.Throws<AotearoaNationalHealthIndexException>(() => AotearoaNationalHealthIndex.Parse("\u00a7ZZ0016"));
Assert.Equal(AotearoaNationalHealthIndexError.Characters, thrown.Error);
Assert.False(AotearoaNationalHealthIndex.TryParse("\u00a7ZZ0016", out _));
```

## Examples

Every row below is a test in this package.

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

## Format

Seven-character identifier (three letters, four digits). The legacy AAANNNC format uses a Modulus-11 check digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses a Modulus-23 check digit instead, to extend the identifier space.

## Validation rules

Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against the HISO 10046 standard, so for that format only the shape is checked.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `AotearoaNationalHealthIndexError.Characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `zzz0016` |
| `AotearoaNationalHealthIndexError.Length` | too few or too many characters once separators are removed | `ZZZ001` |
| `AotearoaNationalHealthIndexError.Structure` | a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued | `ZZI0016` |
| `AotearoaNationalHealthIndexError.Checksum` | the check digit or check letter does not match the rest of the number, which usually means a typing mistake | `ZZZ0017` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `AotearoaNationalHealthIndex.Validate(string) : AotearoaNationalHealthIndexError?` | Check a value; on failure, name the rule it broke. |
| `AotearoaNationalHealthIndex.IsValid(string?) : bool` | Check a value when only yes or no matters. |
| `AotearoaNationalHealthIndex.Compact(string) : string` | The normalized form that is validated and stored. |
| `AotearoaNationalHealthIndex` | A validated value: `Parse` (throws), `TryParse`, `Value`, `ToString`, equality; implements `IParsable`. |
| `AotearoaNationalHealthIndexError` | `Characters`, `Length`, `Checksum`, `Date`, `Structure`. |
| `AotearoaNationalHealthIndex.Describe(AotearoaNationalHealthIndexError) : string` | A fixed description of each error kind. |
| `AotearoaNationalHealthIndexException` | Thrown by `Parse`; `Error` names the rule. Extends `FormatException`. |

A null string is a programming error, not invalid data: `Validate`, `Compact` and `Parse` throw `ArgumentNullException`, while `IsValid` and `TryParse` return false. Full documentation is in the XML documentation comments.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the XML documentation and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Nullable reference types, warnings as errors, and the recommended .NET analyzers; trimming- and AOT-compatible.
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
dotnet test     # unit tests, worked examples and the README examples
dotnet pack -c Release
```

## References

- [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)
- [Specification](spec/index.md)
- Lily Design System `aotearoa-national-health-index-input` and `aotearoa-national-health-index-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
