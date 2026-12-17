# aotearoa-national-health-index-with-elixir

Validate the **National Health Index (NHI) Number** of **New Zealand** — National Health Index (NHI) Number (Aotearoa) — in Elixir.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Elixir twin of the Rust crate [`aotearoa-national-health-index`](https://github.com/publicprojects-io/aotearoa-national-health-index/tree/main/implementations/rust): same rules, same results.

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

Add the package to the dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:aotearoa_national_health_index, "~> 0.1.0"}
  ]
end
```

The package needs Elixir 1.15 or later and has no dependencies. Its module is `PublicProjects.AotearoaNationalHealthIndex`.

## Quick start

```elixir
iex> alias PublicProjects.AotearoaNationalHealthIndex
iex> AotearoaNationalHealthIndex.validate("ZZZ0016")
:ok
iex> AotearoaNationalHealthIndex.valid?("ZZZ0016")
true
iex> AotearoaNationalHealthIndex.validate("§ZZ0016")
{:error, :characters}
```

## Tutorial

### 1. Validate what the user typed

```elixir
iex> alias PublicProjects.AotearoaNationalHealthIndex
iex> typed = "ZZZ0016"
iex> AotearoaNationalHealthIndex.validate(typed)
:ok
iex> AotearoaNationalHealthIndex.valid?(typed)
true
```

### 2. Tell the user what is wrong

```elixir
iex> alias PublicProjects.AotearoaNationalHealthIndex
iex> message = fn
...>   :ok -> nil
...>   {:error, :characters} -> "This number contains characters that are not allowed."
...>   {:error, :length} -> "This number has the wrong number of characters."
...>   {:error, :checksum} -> "This number looks mistyped: its check digit does not match."
...>   {:error, :date} -> "The date of birth in this number is not a real date."
...>   {:error, :structure} -> "This number does not follow the issuing rules."
...> end
iex> message.(AotearoaNationalHealthIndex.validate("§ZZ0016"))
"This number contains characters that are not allowed."
```

### 3. Keep the validated value

```elixir
iex> alias PublicProjects.AotearoaNationalHealthIndex
iex> {:ok, id} = AotearoaNationalHealthIndex.parse("ZZZ0016")
iex> to_string(id)
"ZZZ0016"
iex> byte_size(to_string(id))
7
```

### 4. Normalize before storing

```elixir
iex> alias PublicProjects.AotearoaNationalHealthIndex
iex> AotearoaNationalHealthIndex.compact("ZZZ0016")
"ZZZ0016"
```

### 5. Check many values at once

```elixir
iex> alias PublicProjects.AotearoaNationalHealthIndex
iex> Enum.split_with(["ZZZ0016", "§ZZ0016", ""], &AotearoaNationalHealthIndex.valid?/1)
{["ZZZ0016"], ["§ZZ0016", ""]}
```

### 6. Catch an invalid value

```elixir
iex> alias PublicProjects.AotearoaNationalHealthIndex
iex> AotearoaNationalHealthIndex.parse("§ZZ0016")
{:error, :characters}
iex> AotearoaNationalHealthIndex.parse!("§ZZ0016")
** (PublicProjects.AotearoaNationalHealthIndex.Error) characters that cannot appear in this identifier
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `ZZZ0016` | `:ok` |
| `ZZZ0024` | `:ok` |
| `ABC1235` | `:ok` |
| `ZZZ0017` | `{:error, :checksum}` |
| `ZZI0016` | `{:error, :structure}` |
| `zzz0016` | `{:error, :characters}` |
| `ABC12DV` | `:ok` |
| `ABC12D1` | `{:error, :structure}` |
| `ABC12OV` | `{:error, :structure}` |
| `ZZZ001` | `{:error, :length}` |
| `§ZZ0016` | `{:error, :characters}` |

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
| `validate(value)` | Check a value: `:ok`, or `{:error, kind}` naming the rule it broke. |
| `valid?(value)` | Check a value when only yes or no matters. |
| `compact(value)` | The normalized form that is validated and stored. |
| `parse(value)` | `{:ok, %PublicProjects.AotearoaNationalHealthIndex{value: compact}}` or `{:error, kind}`. |
| `parse!(value)` | The validated `%PublicProjects.AotearoaNationalHealthIndex{}`, or raises `PublicProjects.AotearoaNationalHealthIndex.Error`. |
| `describe(kind)` | The fixed description of an error kind; it never contains any part of the input. |
| `%PublicProjects.AotearoaNationalHealthIndex{}` | A validated value in its compact form; `to_string/1` gives the compact form; two spellings of one identifier give equal structs. |
| `PublicProjects.AotearoaNationalHealthIndex.Error` | The exception raised by `parse!/1`; its `:kind` field is the rule broken. |
| kinds | `:characters`, `:length`, `:checksum`, `:date`, `:structure`. |

Every public function accepts any binary and never raises for one (except `parse!/1`, on purpose); a non-binary argument is a `FunctionClauseError`. Full documentation is in the module's `@doc` attributes (`h PublicProjects.AotearoaNationalHealthIndex` in IEx).

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the `@doc` documentation and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Compiles with `--warnings-as-errors` and is `mix format` clean; byte-level ASCII tests, as the Rust crate's.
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
mix test                          # unit tests, doctests, worked examples and the README examples
mix compile --warnings-as-errors
mix format --check-formatted
```

## References

- [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)
- [Specification](spec/index.md)
- Lily Design System `aotearoa-national-health-index-input` and `aotearoa-national-health-index-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
