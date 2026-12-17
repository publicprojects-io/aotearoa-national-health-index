# aotearoa-national-health-index-with-ruby

Validate the **National Health Index (NHI) Number** of **New Zealand** — National Health Index (NHI) Number (Aotearoa) — in Ruby.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Ruby twin of the Rust crate [`aotearoa-national-health-index`](https://github.com/publicprojects-io/aotearoa-national-health-index/tree/main/implementations/rust): same rules, same results.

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
gem install publicprojects-aotearoa-national-health-index
```

Or in a Gemfile:

```ruby
gem "publicprojects-aotearoa-national-health-index"
```

The gem needs Ruby 3.0 or later and has no dependencies. Load it with `require "publicprojects/aotearoa_national_health_index"`; everything lives in the module `PublicProjects::AotearoaNationalHealthIndex`, so gems of this family can be loaded together.

## Quick start

```ruby
require "publicprojects/aotearoa_national_health_index"

# A well-formed value passes.
PublicProjects::AotearoaNationalHealthIndex.validate("ZZZ0016") # => nil
PublicProjects::AotearoaNationalHealthIndex.valid?("ZZZ0016") # => true

# A malformed value fails with the rule it broke.
PublicProjects::AotearoaNationalHealthIndex.validate("§ZZ0016") # => :characters
```

## Tutorial

### 1. Validate what the user typed

```ruby
require "publicprojects/aotearoa_national_health_index"

typed = "ZZZ0016"
PublicProjects::AotearoaNationalHealthIndex.validate(typed) # => nil
PublicProjects::AotearoaNationalHealthIndex.valid?(typed) # => true
```

### 2. Tell the user what is wrong

```ruby
require "publicprojects/aotearoa_national_health_index"

messages = {
  characters: "This number contains characters that are not allowed.",
  length: "This number has the wrong number of characters.",
  checksum: "This number looks mistyped: its check digit does not match.",
  date: "The date of birth in this number is not a real date.",
  structure: "This number does not follow the issuing rules."
}

error = PublicProjects::AotearoaNationalHealthIndex.validate("§ZZ0016")
error # => :characters
messages.fetch(error) # => "This number contains characters that are not allowed."
```

### 3. Keep the validated value

```ruby
require "publicprojects/aotearoa_national_health_index"

number = PublicProjects::AotearoaNationalHealthIndex::Identifier.parse("ZZZ0016")
number.value # => "ZZZ0016"
number.to_s # => "ZZZ0016"
"stored #{number.value.length} characters" # => "stored 7 characters"
```

### 4. Normalize before storing

```ruby
require "publicprojects/aotearoa_national_health_index"

PublicProjects::AotearoaNationalHealthIndex.compact("ZZZ0016") # => "ZZZ0016"
```

### 5. Check many values at once

```ruby
require "publicprojects/aotearoa_national_health_index"

inputs = ["ZZZ0016", "§ZZ0016", ""]
inputs.select { |value| PublicProjects::AotearoaNationalHealthIndex.valid?(value) } # => ["ZZZ0016"]
inputs.count { |value| PublicProjects::AotearoaNationalHealthIndex.validate(value) } # => 2
```

### 6. Catch an invalid value

```ruby
require "publicprojects/aotearoa_national_health_index"

error =
  begin
    PublicProjects::AotearoaNationalHealthIndex::Identifier.parse("§ZZ0016")
  rescue PublicProjects::AotearoaNationalHealthIndex::Error => e
    e
  end
error.kind # => :characters
error.message # => "characters that cannot appear in this identifier"
PublicProjects::AotearoaNationalHealthIndex.describe(:characters) # => "characters that cannot appear in this identifier"

PublicProjects::AotearoaNationalHealthIndex::Identifier.try_parse("§ZZ0016") # => nil
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `ZZZ0016` | `nil` |
| `ZZZ0024` | `nil` |
| `ABC1235` | `nil` |
| `ZZZ0017` | `:checksum` |
| `ZZI0016` | `:structure` |
| `zzz0016` | `:characters` |
| `ABC12DV` | `nil` |
| `ABC12D1` | `:structure` |
| `ABC12OV` | `:structure` |
| `ZZZ001` | `:length` |
| `§ZZ0016` | `:characters` |

## Format

Seven-character identifier (three letters, four digits). The legacy AAANNNC format uses a Modulus-11 check digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses a Modulus-23 check digit instead, to extend the identifier space.

## Validation rules

Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against the HISO 10046 standard, so for that format only the shape is checked.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `:characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `zzz0016` |
| `:length` | too few or too many characters once separators are removed | `ZZZ001` |
| `:structure` | a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued | `ZZI0016` |
| `:checksum` | the check digit or check letter does not match the rest of the number, which usually means a typing mistake | `ZZZ0017` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `PublicProjects::AotearoaNationalHealthIndex.validate(value) -> Symbol or nil` | Check a value; on failure, name the rule it broke. |
| `PublicProjects::AotearoaNationalHealthIndex.valid?(value) -> true or false` | Check a value when only yes or no matters. |
| `PublicProjects::AotearoaNationalHealthIndex.compact(value) -> String` | The normalized form that is validated and stored. |
| `PublicProjects::AotearoaNationalHealthIndex.describe(kind) -> String` | A fixed description of an error kind. |
| `PublicProjects::AotearoaNationalHealthIndex::Identifier` | A validated, frozen value: `.parse(value)` or `.new(value)` (raise `Error`), `.try_parse(value)` (returns `nil`), `#value`, `#to_s`; `==`, `eql?`, `hash` and `<=>` use the compact form. |
| `PublicProjects::AotearoaNationalHealthIndex::Error` | Raised by `parse`; `#kind` names the rule (`:characters`, `:length`, `:checksum`, `:date`, `:structure`). Subclass of `ArgumentError`. |
| `PublicProjects::AotearoaNationalHealthIndex::KINDS` | The five error kinds, in order. |

A value that is not a `String` is a programming error, not invalid data: every function raises `TypeError` for it. Input is read as UTF-8: a string in another encoding is converted, and invalid bytes never raise (they are reported as `:characters` like any other character outside the scheme). Full documentation is in the YARD comments (`yard doc`).

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the YARD documentation comments and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Warning-free under `ruby -w`; frozen string literals; ASCII-only character tests (explicit ranges such as `[0-9]`, never `[[:digit:]]`, which accepts other scripts), as the Rust crate's byte tests.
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
rake test               # unit tests, worked examples and the README examples
ruby -wc lib/**/*.rb     # syntax and warnings
gem build *.gemspec
```

## References

- [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)
- [Specification](spec/index.md)
- Lily Design System `aotearoa-national-health-index-input` and `aotearoa-national-health-index-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
