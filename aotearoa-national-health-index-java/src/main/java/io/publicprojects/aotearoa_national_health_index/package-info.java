/**
 * Validate the National Health Index (NHI) Number of New Zealand (National Health Index (NHI) Number).
 *
 * <p>Seven-character identifier (three letters, four digits) assigned to every person who uses health
 * or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check
 * digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses
 * a Modulus-23 check digit instead, to extend the identifier space.
 *
 * <p>Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
 * AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
 * remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the
 * remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
 * letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
 * the HISO 10046 standard, so for that format only the shape is checked.
 *
 * <p>The rules are tried in order and the first one broken is reported:
 *
 * <ul>
 *   <li>{@link ErrorKind#CHARACTERS}: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.</li>
 *   <li>{@link ErrorKind#LENGTH}: too few or too many characters once separators are removed.</li>
 *   <li>{@link ErrorKind#STRUCTURE}: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.</li>
 *   <li>{@link ErrorKind#CHECKSUM}: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.</li>
 * </ul>
 *
 * <p>Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A
 * value that passes is well formed; it does not prove that the identifier was issued.
 *
 * <p>This package is the Java twin of the Rust crate {@code aotearoa-national-health-index}: same rules, same error
 * kinds, same worked examples. The contract is in {@code spec/index.md}.
 */
package io.publicprojects.aotearoa_national_health_index;
