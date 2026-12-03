# National Health Index (NHI) Number (New Zealand)

Validate the **National Health Index (NHI) Number** of **New Zealand** — National Health Index (NHI) Number (Aotearoa) across
15 programming languages, backed by a single language-neutral specification.

## At a glance

| | |
|---|---|
| Country | New Zealand (Aotearoa), ISO 3166 code `NZ` |
| Identifier | National Health Index (NHI) Number |
| Native name | National Health Index (NHI) Number |
| Example | `ZZZ0016` (compact form `ZZZ0016`) |
| Check digit | yes, verified by every package |
| Error kinds reported | `Characters`, `Length`, `Structure`, `Checksum` |

Seven-character identifier (three letters, four digits) assigned to every person who uses health or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses a Modulus-23 check digit instead, to extend the identifier space.

**Where to find it:** Printed on prescriptions, hospital and GP correspondence, and visible in patient portals such as Manage My Health.

## Format and validation rules

**Format:** Seven-character identifier (three letters, four digits). The legacy AAANNNC format uses a Modulus-11 check digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses a Modulus-23 check digit instead, to extend the identifier space.

**Rules:** Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against the HISO 10046 standard, so for that format only the shape is checked.

Validation is not verification: a valid value is well formed, not proof that the identifier was
issued or belongs to a particular person.

## Specification

- [Language-neutral specification](../specifications/aotearoa-national-health-index-with-specifications/spec/index.md)
- [Algorithm (pseudocode)](../specifications/aotearoa-national-health-index-with-specifications/spec/algorithm.md)
- [Test vectors (JSON)](../specifications/aotearoa-national-health-index-with-specifications/test-vectors.json)
- [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)

## Implementations

Every package is standalone, has zero runtime dependencies, and agrees with the Rust reference
crate on every input:

| Language | Package | Documentation | Package spec |
|---|---|---|---|
| C | [`aotearoa-national-health-index-c`](aotearoa-national-health-index-c/) | [README](aotearoa-national-health-index-c/README.md) | [spec](aotearoa-national-health-index-c/spec/index.md) |
| C++ | [`aotearoa-national-health-index-cpp`](aotearoa-national-health-index-cpp/) | [README](aotearoa-national-health-index-cpp/README.md) | [spec](aotearoa-national-health-index-cpp/spec/index.md) |
| C# | [`aotearoa-national-health-index-csharp`](aotearoa-national-health-index-csharp/) | [README](aotearoa-national-health-index-csharp/README.md) | [spec](aotearoa-national-health-index-csharp/spec/index.md) |
| Elixir | [`aotearoa-national-health-index-elixir`](aotearoa-national-health-index-elixir/) | [README](aotearoa-national-health-index-elixir/README.md) | [spec](aotearoa-national-health-index-elixir/spec/index.md) |
| Go | [`aotearoa-national-health-index-go`](aotearoa-national-health-index-go/) | [README](aotearoa-national-health-index-go/README.md) | [spec](aotearoa-national-health-index-go/spec/index.md) |
| Java | [`aotearoa-national-health-index-java`](aotearoa-national-health-index-java/) | [README](aotearoa-national-health-index-java/README.md) | [spec](aotearoa-national-health-index-java/spec/index.md) |
| JavaScript | [`aotearoa-national-health-index-javascript`](aotearoa-national-health-index-javascript/) | [README](aotearoa-national-health-index-javascript/README.md) | [spec](aotearoa-national-health-index-javascript/spec/index.md) |
| Kotlin | [`aotearoa-national-health-index-kotlin`](aotearoa-national-health-index-kotlin/) | [README](aotearoa-national-health-index-kotlin/README.md) | [spec](aotearoa-national-health-index-kotlin/spec/index.md) |
| PHP | [`aotearoa-national-health-index-php`](aotearoa-national-health-index-php/) | [README](aotearoa-national-health-index-php/README.md) | [spec](aotearoa-national-health-index-php/spec/index.md) |
| Python | [`aotearoa-national-health-index-python`](aotearoa-national-health-index-python/) | [README](aotearoa-national-health-index-python/README.md) | [spec](aotearoa-national-health-index-python/spec/index.md) |
| Ruby | [`aotearoa-national-health-index-ruby`](aotearoa-national-health-index-ruby/) | [README](aotearoa-national-health-index-ruby/README.md) | [spec](aotearoa-national-health-index-ruby/spec/index.md) |
| Rust | [`aotearoa-national-health-index-rust`](aotearoa-national-health-index-rust/) | [README](aotearoa-national-health-index-rust/README.md) | [spec](aotearoa-national-health-index-rust/spec/index.md) |
| Swift | [`aotearoa-national-health-index-swift`](aotearoa-national-health-index-swift/) | [README](aotearoa-national-health-index-swift/README.md) | [spec](aotearoa-national-health-index-swift/spec/index.md) |
| TypeScript | [`aotearoa-national-health-index-typescript`](aotearoa-national-health-index-typescript/) | [README](aotearoa-national-health-index-typescript/README.md) | [spec](aotearoa-national-health-index-typescript/spec/index.md) |
| Zig | [`aotearoa-national-health-index-zig`](aotearoa-national-health-index-zig/) | [README](aotearoa-national-health-index-zig/README.md) | [spec](aotearoa-national-health-index-zig/spec/index.md) |

## Privacy and security

A national identifier is personal data. Validate it at the point of entry, store it only where
needed, and keep it out of logs, URLs, analytics, and error messages. None of these packages log,
store, or transmit input, and their errors carry no part of the rejected value.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](../LICENSE.md).
