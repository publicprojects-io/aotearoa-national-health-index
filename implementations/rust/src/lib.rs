//! # National Health Index (NHI) Number — New Zealand
//!
//! Validate the National Health Index (NHI) Number of New Zealand.
//!
//! Seven-character identifier (three letters, four digits) assigned to every person who uses health
//! or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check
//! digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses
//! a Modulus-23 check digit instead, to extend the identifier space.
//!
//! **Where to find it:** Printed on prescriptions, hospital and GP correspondence, and visible in
//! patient portals such as Manage My Health.
//!
//! |  |  |
//! |---|---|
//! | Country | New Zealand (Aotearoa), ISO 3166 code `NZ` |
//! | Identifier | National Health Index (NHI) Number |
//! | Native name | National Health Index (NHI) Number |
//! | Check digit | yes, verified by this crate |
//! | Errors this crate can report | [`Error::Characters`], [`Error::Length`], [`Error::Structure`], [`Error::Checksum`] |
//!
//! ## Format
//!
//! Seven-character identifier (three letters, four digits). The legacy AAANNNC format uses a
//! Modulus-11 check digit over the six preceding characters; an expanded AAANNAX format (issued
//! from July 2026) uses a Modulus-23 check digit instead, to extend the identifier space.
//!
//! ## Validation rules
//!
//! Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
//! AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
//! remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus
//! the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
//! letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
//! the HISO 10046 standard, so for that format only the shape is checked.
//!
//! The rules are tried in order and the first one broken is reported:
//!
//! - [`Error::Characters`]: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
//! - [`Error::Length`]: too few or too many characters once separators are removed.
//! - [`Error::Structure`]: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
//! - [`Error::Checksum`]: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
//!
//! A string that breaks a rule is invalid data, so it is reported, never repaired: nothing is
//! trimmed to length, padded, re-cased or guessed. A value that passes is well formed; it does not
//! prove that the identifier was issued, or that it belongs to the person presenting it.
//!
//! ## Normalization
//!
//! The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
//! See [`compact`].
//!
//! ## Quick start
//!
//! ```
//! use aotearoa_national_health_index::{is_valid, validate, Error};
//!
//! assert_eq!(validate("ZZZ0016"), Ok(()));
//! assert!(is_valid("ZZZ0016"));
//! assert_eq!(validate("§ZZ0016"), Err(Error::Characters));
//! ```
//!
//! ## Handling errors
//!
//! Every [`Error`] variant names the rule that failed, so a form can say exactly what is wrong.
//!
//! ```
//! use aotearoa_national_health_index::{validate, Error};
//!
//! match validate("ZZZ0016") {
//!     Ok(()) => println!("valid"),
//!     Err(Error::Characters) => println!("characters: {error_text}", error_text = Error::Characters),
//!     Err(Error::Length) => println!("length: {error_text}", error_text = Error::Length),
//!     Err(Error::Structure) => println!("structure: {error_text}", error_text = Error::Structure),
//!     Err(Error::Checksum) => println!("checksum: {error_text}", error_text = Error::Checksum),
//!     Err(other) => println!("invalid: {other}"),
//! }
//! ```
//!
//! ## Keeping a validated value
//!
//! [`AotearoaNationalHealthIndex`] holds an identifier that has passed [`validate`], in its
//! [`compact`] form, so code that
//! receives one never needs to validate it again.
//!
//! ```
//! use aotearoa_national_health_index::AotearoaNationalHealthIndex;
//!
//! let id: AotearoaNationalHealthIndex = "ZZZ0016".parse()?;
//! assert_eq!(id.as_str(), "ZZZ0016");
//! # Ok::<(), aotearoa_national_health_index::Error>(())
//! ```
//!
//! ## Worked examples
//!
//! ```
//! use aotearoa_national_health_index::{validate, Error};
//!
//! assert_eq!(validate("ZZZ0016"), Ok(()));
//! assert_eq!(validate("ZZZ0024"), Ok(()));
//! assert_eq!(validate("ABC1235"), Ok(()));
//! assert_eq!(validate("ZZZ0017"), Err(Error::Checksum));
//! assert_eq!(validate("ZZI0016"), Err(Error::Structure));
//! assert_eq!(validate("zzz0016"), Err(Error::Characters));
//! assert_eq!(validate("ABC12DV"), Ok(()));
//! assert_eq!(validate("ABC12D1"), Err(Error::Structure));
//! assert_eq!(validate("ABC12OV"), Err(Error::Structure));
//! assert_eq!(validate("ZZZ001"), Err(Error::Length));
//! assert_eq!(validate("§ZZ0016"), Err(Error::Characters));
//! ```
//!
//! ## Privacy
//!
//! A national identifier is personal data. Validate it where it is entered, store it only where
//! it is needed, and keep it out of logs, URLs and error messages. This crate never logs, stores or
//! transmits anything; [`Error`] values carry no part of the input.
//!
//! ## Specification
//!
//! The contract this crate implements, with every rule and worked example, is in `spec/index.md`
//! in the crate's source. The spec is the source of truth: a change to a rule changes the spec,
//! the code, this documentation and the tests together.
//!
//! ## References
//!
//! - [NHI Number](https://en.wikipedia.org/wiki/NHI_Number)
//! - Lily Design System `aotearoa-national-health-index-input` and `aotearoa-national-health-index-view` components, whose documented format
//!   and validator this crate follows.
//!
#![forbid(unsafe_code)]
#![deny(missing_docs)]
#![deny(clippy::pedantic)]

use core::fmt;
use core::str::FromStr;

/// Why an identifier failed validation: which rule it broke.
///
/// [`validate`] reports the first rule broken. The variants are the same in every identifier
/// crate of this family, so code that handles several identifiers can treat their errors alike.
/// An `Error` carries no part of the rejected input, so it is safe to log.
///
/// # Examples
///
/// ```
/// use aotearoa_national_health_index::{validate, Error};
///
/// let error = validate("§ZZ0016").unwrap_err();
/// assert_eq!(error, Error::Characters);
/// assert_eq!(error.to_string(), "characters that cannot appear in this identifier");
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    /// Characters that cannot appear in this identifier. This crate reports it for a character
    /// outside the identifier's alphabet, such as a letter where only digits belong, a lower-case
    /// letter, or a symbol.
    ///
    /// ```
    /// assert_eq!(aotearoa_national_health_index::validate("zzz0016"), Err(aotearoa_national_health_index::Error::Characters));
    /// ```
    Characters,

    /// The wrong number of characters. This crate reports it for too few or too many characters
    /// once separators are removed.
    ///
    /// ```
    /// assert_eq!(aotearoa_national_health_index::validate("ZZZ001"), Err(aotearoa_national_health_index::Error::Length));
    /// ```
    Length,

    /// The check digit or check letter does not match. This crate reports it for the check digit or
    /// check letter does not match the rest of the number, which usually means a typing mistake.
    ///
    /// ```
    /// assert_eq!(aotearoa_national_health_index::validate("ZZZ0017"), Err(aotearoa_national_health_index::Error::Checksum));
    /// ```
    Checksum,

    /// An embedded date of birth that is not a real calendar date. This identifier's rules never
    /// report this variant; it exists so that every identifier crate has the same error type.
    Date,

    /// Another structural rule of the scheme (an unassigned prefix, a reserved block, an impossible
    /// serial). This crate reports it for a rule of the scheme is broken, such as an unassigned
    /// prefix, a reserved block, a region code that does not exist, or a serial that is never
    /// issued.
    ///
    /// ```
    /// assert_eq!(aotearoa_national_health_index::validate("ZZI0016"), Err(aotearoa_national_health_index::Error::Structure));
    /// ```
    Structure,
}

/// Writes a short lower-case description of the rule that failed, suitable for a log line or
/// as the basis of a user-facing message.
impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(match self {
            Self::Characters => "characters that cannot appear in this identifier",
            Self::Length => "the wrong number of characters",
            Self::Checksum => "the check digit or check letter does not match",
            Self::Date => "an embedded date that is not a real calendar date",
            Self::Structure => "a structural rule of the scheme is broken",
        })
    }
}

/// `Error` is a standard error, so it works with `?`, `Box<dyn std::error::Error>` and error
/// reporting crates.
impl std::error::Error for Error {}

/// Short alias used by the validator below, so that each rule reads `Err(E::Checksum)`.
type E = Error;

/// Validates a National Health Index (NHI) Number (New Zealand).
///
/// Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
/// AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
/// remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus
/// the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
/// letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
/// the HISO 10046 standard, so for that format only the shape is checked.
///
/// The value is first reduced to its [`compact`] form; the rules then run in order and the
/// first one broken is returned.
///
/// # Arguments
///
/// * `value` — the identifier as typed or stored, with or without separators.
///
/// # Returns
///
/// `Ok(())` when every rule passes. A passing value is well formed; it is not proof that the
/// identifier was issued.
///
/// # Errors
///
/// - [`Error::Characters`]: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
/// - [`Error::Length`]: too few or too many characters once separators are removed.
/// - [`Error::Structure`]: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
/// - [`Error::Checksum`]: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
///
/// # Examples
///
/// ```
/// use aotearoa_national_health_index::{validate, Error};
///
/// assert_eq!(validate("ZZZ0016"), Ok(()));
/// assert_eq!(validate("§ZZ0016"), Err(Error::Characters));
/// ```
pub fn validate(value: &str) -> Result<(), Error> {
    // Separators are removed first, then the identifier's own rules run on what remains.
    validate_compact(&compact(value))
}

/// True when [`validate`] accepts the identifier.
///
/// Use it where only a yes or no is needed, such as filtering a list; use [`validate`] when the
/// reason for a rejection matters.
///
/// # Examples
///
/// ```
/// use aotearoa_national_health_index::is_valid;
///
/// assert!(is_valid("ZZZ0016"));
/// assert!(!is_valid(""));
/// ```
#[must_use]
pub fn is_valid(value: &str) -> bool {
    validate(value).is_ok()
}

/// A National Health Index (NHI) Number (New Zealand) that has passed [`validate`], held in its
/// [`compact`] form.
///
/// The only ways to make one are [`AotearoaNationalHealthIndex::parse`], [`str::parse`] and [`TryFrom<&str>`], and each
/// validates first, so holding a `AotearoaNationalHealthIndex` proves the value is well formed. Equality, ordering
/// and hashing use the compact form, so two spellings of the same identifier compare equal.
///
/// # Examples
///
/// ```
/// use aotearoa_national_health_index::AotearoaNationalHealthIndex;
///
/// let id: AotearoaNationalHealthIndex = "ZZZ0016".parse()?;
/// assert_eq!(id.as_str(), "ZZZ0016");
/// assert_eq!(id.to_string(), "ZZZ0016");
/// # Ok::<(), aotearoa_national_health_index::Error>(())
/// ```
#[derive(Debug, Clone, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AotearoaNationalHealthIndex(String);

impl AotearoaNationalHealthIndex {
    /// Validates the identifier and keeps its [`compact`] form.
    ///
    /// # Errors
    ///
    /// The first rule the identifier breaks, as an [`Error`]; see [`validate`].
    ///
    /// # Examples
    ///
    /// ```
    /// use aotearoa_national_health_index::{AotearoaNationalHealthIndex, Error};
    ///
    /// assert!(AotearoaNationalHealthIndex::parse("ZZZ0016").is_ok());
    /// assert_eq!(AotearoaNationalHealthIndex::parse("§ZZ0016"), Err(Error::Characters));
    /// ```
    pub fn parse(value: &str) -> Result<Self, Error> {
        let normalized = compact(value);
        validate_compact(&normalized)?;
        Ok(Self(normalized))
    }

    /// The identifier in its [`compact`] form.
    ///
    /// # Examples
    ///
    /// ```
    /// let id = aotearoa_national_health_index::AotearoaNationalHealthIndex::parse("ZZZ0016").unwrap();
    /// assert_eq!(id.as_str(), "ZZZ0016");
    /// ```
    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }

    /// The identifier in its [`compact`] form, as an owned string.
    ///
    /// # Examples
    ///
    /// ```
    /// let id = aotearoa_national_health_index::AotearoaNationalHealthIndex::parse("ZZZ0016").unwrap();
    /// assert_eq!(id.into_string(), "ZZZ0016");
    /// ```
    #[must_use]
    pub fn into_string(self) -> String {
        self.0
    }
}

/// Parses with [`AotearoaNationalHealthIndex::parse`], so `"...".parse::<AotearoaNationalHealthIndex>()` validates.
impl FromStr for AotearoaNationalHealthIndex {
    type Err = Error;

    fn from_str(value: &str) -> Result<Self, Error> {
        Self::parse(value)
    }
}

/// Converts with [`AotearoaNationalHealthIndex::parse`], so `AotearoaNationalHealthIndex::try_from("...")` validates.
impl TryFrom<&str> for AotearoaNationalHealthIndex {
    type Error = Error;

    fn try_from(value: &str) -> Result<Self, Error> {
        Self::parse(value)
    }
}

/// Writes the [`compact`] form, without separators.
impl fmt::Display for AotearoaNationalHealthIndex {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}

/// Borrows the [`compact`] form.
impl AsRef<str> for AotearoaNationalHealthIndex {
    fn as_ref(&self) -> &str {
        &self.0
    }
}

/// The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
///
/// [`validate`] calls this first, and [`AotearoaNationalHealthIndex`] stores its result. It never fails and never
/// panics: validation, not normalization, decides whether the value is acceptable. Applying it
/// twice gives the same result as applying it once.
///
/// # Examples
///
/// ```
/// assert_eq!(aotearoa_national_health_index::compact("ZZZ0016"), "ZZZ0016");
/// ```
#[must_use]
pub fn compact(value: &str) -> String {
    strip_separators(value)
}

// ---------------------------------------------------------------------------------------------
// The validator. It receives the compact form and applies the scheme's rules in order,
// returning the first rule broken. Every slice it takes is preceded by a character or
// length check, so slicing never splits a multi-byte character and never panics.

fn validate_compact(s: &str) -> Result<(), E> {
    // The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
    // A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
    const LETTERS: &[u8] = b"ABCDEFGHJKLMNPQRSTUVWXYZ";
    // Anything other than digits and upper-case letters is a Characters error.
    if !is_upper_alnum(s) {
        return Err(E::Characters);
    }
    // Both formats are exactly seven characters long; anything else is a Length error.
    if s.len() != 7 {
        return Err(E::Length);
    }
    let b = s.as_bytes();
    // True when the byte is one of the 24 NHI letters (so I and O are rejected).
    let letter = |c: u8| LETTERS.contains(&c);
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if !(b[..3].iter().all(|&c| letter(c)) && is_digits(&s[3..5])) {
        return Err(E::Structure);
    }
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if letter(b[5]) && letter(b[6]) {
        return Ok(());
    }
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if !is_digits(&s[5..7]) {
        return Err(E::Structure);
    }
    // Value of one character: a letter is its 1-based position in LETTERS, a digit its face
    // value. Only letters and digits can reach here, so the fallback 0 is never used.
    let value = |c: u8| match LETTERS.iter().position(|&l| l == c) {
        Some(i) => u32::try_from(i).unwrap_or(0) + 1,
        None => u32::from(c - b'0'),
    };
    // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    let values: Vec<u32> = b[..6].iter().map(|&c| value(c)).collect();
    let remainder = weighted_sum(&values, &[7, 6, 5, 4, 3, 2]) % 11;
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if remainder == 0 {
        return Err(E::Checksum);
    }
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    if (11 - remainder) % 10 == u32::from(b[6] - b'0') {
        Ok(())
    } else {
        Err(E::Checksum)
    }
}

// ---------------------------------------------------------------------------------------------
// Private helpers. Each identifier crate carries its own copy of the helpers it uses, so the
// crates share no code and have no dependencies.

/// The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
fn strip_separators(value: &str) -> String {
    value
        .chars()
        .filter(|c| !matches!(c, ' ' | '.' | '-' | '/'))
        .collect()
}

/// True when `s` is non-empty and every character is an ASCII digit.
fn is_digits(s: &str) -> bool {
    !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit())
}

/// True when `s` is non-empty and every character is an ASCII digit or upper-case letter.
fn is_upper_alnum(s: &str) -> bool {
    !s.is_empty()
        && s.bytes()
            .all(|b| b.is_ascii_digit() || b.is_ascii_uppercase())
}

/// The sum of each digit times its weight, over as many digits as there are weights.
fn weighted_sum(digits: &[u32], weights: &[u32]) -> u32 {
    digits.iter().zip(weights).map(|(d, w)| d * w).sum()
}

/// The README's code examples, compiled and run as doctests so that the README cannot drift
/// from the code.
#[cfg(doctest)]
#[doc = include_str!("../README.md")]
pub struct ReadmeDoctests;

#[cfg(test)]
mod tests {
    use super::*;

    /// The documented example is valid, and every constructor agrees with `validate`.
    #[test]
    fn example_is_valid() {
        assert_eq!(validate("ZZZ0016"), Ok(()));
        assert!(is_valid("ZZZ0016"));
        let id = AotearoaNationalHealthIndex::parse("ZZZ0016").unwrap();
        assert_eq!(id.as_str(), compact("ZZZ0016"));
        assert_eq!(id.as_str(), "ZZZ0016");
        assert_eq!(id.to_string(), id.as_ref());
        assert_eq!(
            AotearoaNationalHealthIndex::try_from("ZZZ0016"),
            Ok(id.clone())
        );
        assert_eq!(
            "ZZZ0016".parse::<AotearoaNationalHealthIndex>(),
            Ok(id.clone())
        );
        assert_eq!(id.into_string(), compact("ZZZ0016"));
    }

    /// Every worked example in the spec gives the documented result.
    #[test]
    fn worked_examples() {
        assert_eq!(validate("ZZZ0016"), Ok(()));
        assert_eq!(validate("ZZZ0024"), Ok(()));
        assert_eq!(validate("ABC1235"), Ok(()));
        assert_eq!(validate("ZZZ0017"), Err(E::Checksum));
        assert_eq!(validate("ZZI0016"), Err(E::Structure));
        assert_eq!(validate("zzz0016"), Err(E::Characters));
        assert_eq!(validate("ABC12DV"), Ok(()));
        assert_eq!(validate("ABC12D1"), Err(E::Structure));
        assert_eq!(validate("ABC12OV"), Err(E::Structure));
        assert_eq!(validate("ZZZ001"), Err(E::Length));
        assert_eq!(validate("§ZZ0016"), Err(E::Characters));
    }

    /// Invariant: `compact` is idempotent, and validating a value or its compact form agrees.
    #[test]
    fn compact_is_idempotent() {
        for (value, _) in WORKED {
            let once = compact(value);
            assert_eq!(compact(&once), once);
            assert_eq!(validate(value), validate(&once));
        }
    }

    /// Invariant: validation is total. No input panics, including multi-byte characters at
    /// every position and strings of every length up to well past the identifier's.
    #[test]
    fn never_panics() {
        let example: Vec<char> = "ZZZ0016".chars().collect();
        for i in 0..example.len() {
            for replacement in ['é', '€', '𝟘', '\u{0}', 'a', 'Z', '-', ' '] {
                let mut chars = example.clone();
                chars[i] = replacement;
                let value: String = chars.iter().collect();
                let _ = validate(&value);
                let _ = compact(&value);
            }
        }
        // A two-byte character in place of two one-byte characters keeps the byte length the
        // same, which catches a validator that checks the length in bytes and then slices.
        for i in 0..example.len().saturating_sub(1) {
            for replacement in ['é', 'ß', 'Ñ'] {
                let mut chars = example.clone();
                chars[i] = replacement;
                chars.remove(i + 1);
                let _ = validate(&chars.iter().collect::<String>());
            }
        }
        for n in 0..40 {
            for c in ['0', '9', 'A', 'é', '€', '§'] {
                let _ = validate(&c.to_string().repeat(n));
            }
        }
    }

    /// Invariant: an `Error` displays as a fixed description and never echoes the input.
    #[test]
    fn errors_do_not_echo_input() {
        let error = validate("§ZZ0016").unwrap_err();
        assert_eq!(error, E::Characters);
        assert!(!error.to_string().contains('§'));
        assert_eq!(
            E::Checksum.to_string(),
            "the check digit or check letter does not match"
        );
    }

    /// The worked examples, shared by the tests above.
    const WORKED: &[(&str, Result<(), Error>)] = &[
        ("ZZZ0016", Ok(())),
        ("ZZZ0024", Ok(())),
        ("ABC1235", Ok(())),
        ("ZZZ0017", Err(Error::Checksum)),
        ("ZZI0016", Err(Error::Structure)),
        ("zzz0016", Err(Error::Characters)),
        ("ABC12DV", Ok(())),
        ("ABC12D1", Err(Error::Structure)),
        ("ABC12OV", Err(Error::Structure)),
        ("ZZZ001", Err(Error::Length)),
        ("§ZZ0016", Err(Error::Characters)),
    ];

    /// The `WORKED` table and the assertions in `worked_examples` agree.
    #[test]
    fn worked_table() {
        for (value, expected) in WORKED {
            assert_eq!(validate(value), *expected, "{value}");
        }
    }

    #[test]
    fn checks_the_original_format() {
        // A valid original-format number whose check digit matches.
        assert_eq!(validate("ZZZ0024"), Ok(()));
        // Another valid number with ordinary letters, from the published test range.
        assert_eq!(validate("ABC1235"), Ok(()));
        // The same payload as a valid number with a wrong final digit fails the check.
        assert_eq!(validate("ZZZ0017"), Err(E::Checksum));
        // The letter I is not in the NHI alphabet, so the shape is wrong.
        assert_eq!(validate("ZZI0016"), Err(E::Structure));
        // Lower-case letters are not accepted.
        assert_eq!(validate("zzz0016"), Err(E::Characters));
    }
    #[test]
    fn accepts_the_new_format_shape() {
        // AAANNAX: the new format is accepted on shape alone.
        assert_eq!(validate("ABC12DV"), Ok(()));
        // A letter then a digit at the end fits neither format.
        assert_eq!(validate("ABC12D1"), Err(E::Structure));
        // The letter O is excluded from the alphabet in the new format too.
        assert_eq!(validate("ABC12OV"), Err(E::Structure));
    }

    #[test]
    fn covers_worked_cases() {
        assert_eq!(validate("ZZZ001"), Err(E::Length));
    }
}
