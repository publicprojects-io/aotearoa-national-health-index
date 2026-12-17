# aotearoa-national-health-index-with-java

Validate the **National Health Index (NHI) Number** of **New Zealand** — National Health Index (NHI) Number (Aotearoa) — in Java.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Java twin of the Rust crate [`aotearoa-national-health-index`](https://github.com/publicprojects-io/aotearoa-national-health-index/tree/main/implementations/rust): same rules, same results.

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

Maven:

```xml
<dependency>
  <groupId>io.publicprojects</groupId>
  <artifactId>aotearoa-national-health-index-with-java</artifactId>
  <version>0.1.0</version>
</dependency>
```

Gradle:

```kotlin
implementation("io.publicprojects:aotearoa-national-health-index-with-java:0.1.0")
```

The package needs Java 17 or later. Its Java package is `io.publicprojects.aotearoa_national_health_index` (the JPMS module has the same name), so it can be used alongside the other identifier packages of this family.

## Quick start

```java
import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex;

// A well-formed value passes.
AotearoaNationalHealthIndex.validate("ZZZ0016"); // Optional.empty
AotearoaNationalHealthIndex.isValid("ZZZ0016"); // true

// A malformed value fails with the rule it broke.
AotearoaNationalHealthIndex.validate("\u00a7ZZ0016"); // Optional[CHARACTERS]
```

## Tutorial

### 1. Validate what the user typed

```java
import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex;
import io.publicprojects.aotearoa_national_health_index.ErrorKind;
import io.publicprojects.aotearoa_national_health_index.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

String typed = "ZZZ0016";
if (AotearoaNationalHealthIndex.validate(typed).isEmpty()) {
    // Accept the value.
}
assertTrue(AotearoaNationalHealthIndex.isValid(typed));
```

### 2. Tell the user what is wrong

```java
import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex;
import io.publicprojects.aotearoa_national_health_index.ErrorKind;
import io.publicprojects.aotearoa_national_health_index.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

java.util.function.Function<ErrorKind, String> message = error -> switch (error) {
        case CHARACTERS -> "This number contains characters that are not allowed.";
        case LENGTH -> "This number has the wrong number of characters.";
        case CHECKSUM -> "This number looks mistyped: its check digit does not match.";
        case DATE -> "The date of birth in this number is not a real date.";
        case STRUCTURE -> "This number does not follow the issuing rules.";
};

Optional<ErrorKind> error = AotearoaNationalHealthIndex.validate("\u00a7ZZ0016");
assertEquals("This number contains characters that are not allowed.", error.map(message).orElse(""));
```

### 3. Keep the validated value

```java
import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex;
import io.publicprojects.aotearoa_national_health_index.ErrorKind;
import io.publicprojects.aotearoa_national_health_index.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

AotearoaNationalHealthIndex id = AotearoaNationalHealthIndex.parse("ZZZ0016");
assertEquals("ZZZ0016", id.value());
assertEquals("stored 7 characters", "stored " + id.value().length() + " characters");
```

### 4. Normalize before storing

```java
import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex;
import io.publicprojects.aotearoa_national_health_index.ErrorKind;
import io.publicprojects.aotearoa_national_health_index.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

assertEquals("ZZZ0016", AotearoaNationalHealthIndex.compact("ZZZ0016"));
```

### 5. Check many values at once

```java
import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex;
import io.publicprojects.aotearoa_national_health_index.ErrorKind;
import io.publicprojects.aotearoa_national_health_index.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

List<String> inputs = List.of("ZZZ0016", "\u00a7ZZ0016", "");
List<String> accepted = inputs.stream().filter(AotearoaNationalHealthIndex::isValid).toList();
assertEquals(List.of("ZZZ0016"), accepted);

long problems = inputs.stream().map(AotearoaNationalHealthIndex::validate).filter(Optional::isPresent).count();
assertEquals(2, problems);
```

### 6. Catch an invalid value

```java
import io.publicprojects.aotearoa_national_health_index.AotearoaNationalHealthIndex;
import io.publicprojects.aotearoa_national_health_index.ErrorKind;
import io.publicprojects.aotearoa_national_health_index.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

IdentifierException thrown = assertThrows(IdentifierException.class, () -> AotearoaNationalHealthIndex.parse("\u00a7ZZ0016"));
assertEquals(ErrorKind.CHARACTERS, thrown.kind());
assertTrue(AotearoaNationalHealthIndex.tryParse("\u00a7ZZ0016").isEmpty());
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `ZZZ0016` | `Optional.empty()` |
| `ZZZ0024` | `Optional.empty()` |
| `ABC1235` | `Optional.empty()` |
| `ZZZ0017` | `Optional.of(ErrorKind.CHECKSUM)` |
| `ZZI0016` | `Optional.of(ErrorKind.STRUCTURE)` |
| `zzz0016` | `Optional.of(ErrorKind.CHARACTERS)` |
| `ABC12DV` | `Optional.empty()` |
| `ABC12D1` | `Optional.of(ErrorKind.STRUCTURE)` |
| `ABC12OV` | `Optional.of(ErrorKind.STRUCTURE)` |
| `ZZZ001` | `Optional.of(ErrorKind.LENGTH)` |
| `§ZZ0016` | `Optional.of(ErrorKind.CHARACTERS)` |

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
| `AotearoaNationalHealthIndex.validate(String) : Optional<ErrorKind>` | Check a value; on failure, name the rule it broke. |
| `AotearoaNationalHealthIndex.isValid(String) : boolean` | Check a value when only yes or no matters. |
| `AotearoaNationalHealthIndex.compact(String) : String` | The normalized form that is validated and stored. |
| `AotearoaNationalHealthIndex` | A validated value: `parse` (throws), `tryParse` (returns `Optional`), `value`, `toString`, `equals`, `hashCode`, `compareTo`. |
| `ErrorKind` | `CHARACTERS`, `LENGTH`, `CHECKSUM`, `DATE`, `STRUCTURE`; `description()` gives a fixed description. |
| `IdentifierException` | Thrown by `parse`; `kind()` names the rule. Extends `IllegalArgumentException`. |

A null string is a programming error, not invalid data: every method throws `NullPointerException` for it. Full documentation is in the Javadoc.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the Javadoc and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Compiled with `-Xlint:all -Werror`; the class is final and immutable.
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
mvn verify        # compile with all lint warnings as errors, then run the tests
mvn javadoc:javadoc
```

## References

- [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)
- [Specification](spec/index.md)
- Lily Design System `aotearoa-national-health-index-input` and `aotearoa-national-health-index-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
