/**
 * # National Health Index (NHI) Number — New Zealand
 *
 * Validate the National Health Index (NHI) Number of New Zealand (National Health Index (NHI)
 * Number).
 *
 * Seven-character identifier (three letters, four digits) assigned to every person who uses health
 * or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check
 * digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses
 * a Modulus-23 check digit instead, to extend the identifier space.
 *
 * **Where to find it:** Printed on prescriptions, hospital and GP correspondence, and visible in
 * patient portals such as Manage My Health.
 *
 * | | |
 * |---|---|
 * | Country | New Zealand (Aotearoa), ISO 3166 code `NZ` |
 * | Identifier | National Health Index (NHI) Number |
 * | Native name | National Health Index (NHI) Number |
 * | Check digit | yes, verified by this package |
 *
 * ## Format
 *
 * Seven-character identifier (three letters, four digits). The legacy AAANNNC format uses a
 * Modulus-11 check digit over the six preceding characters; an expanded AAANNAX format (issued from
 * July 2026) uses a Modulus-23 check digit instead, to extend the identifier space.
 *
 * ## Validation rules
 *
 * Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
 * AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
 * remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the
 * remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
 * letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
 * the HISO 10046 standard, so for that format only the shape is checked.
 *
 * The rules are tried in order and the first one broken is reported:
 *
 * - `"Characters"`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
 * - `"Length"`: too few or too many characters once separators are removed.
 * - `"Structure"`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
 * - `"Checksum"`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
 *
 * Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
 * that passes is well formed; it does not prove that the identifier was issued.
 *
 * ## Example
 *
 * ```js
 * import { validate, AotearoaNationalHealthIndex } from "@publicprojects/aotearoa-national-health-index-with-javascript";
 *
 * validate("ZZZ0016"); // { valid: true }
 * AotearoaNationalHealthIndex.parse("ZZZ0016").value; // "ZZZ0016"
 * ```
 *
 * This package is the JavaScript twin of the Rust crate `aotearoa-national-health-index`: same
 * rules, same error
 * kinds, same worked examples. The contract is in `spec/index.md`.
 *
 * @module
 */

/**
 * The rule an identifier broke. The kinds are the same in every identifier package of this
 * family, and match the Rust crates' `Error` variants.
 *
 * - `"Characters"`: reported for a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
 * - `"Length"`: reported for too few or too many characters once separators are removed.
 * - `"Checksum"`: reported for the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
 * - `"Date"`: never reported by this identifier.
 * - `"Structure"`: reported for a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
 *
 * @typedef {"Characters" | "Length" | "Checksum" | "Date" | "Structure"} ErrorKind
 */

/**
 * The result of {@link validate}: valid, or invalid with the first rule broken.
 *
 * @typedef {{ readonly valid: true } | { readonly valid: false; readonly error: ErrorKind }} ValidationResult
 */

/**
 * A short lower-case description of each {@link ErrorKind}, the same text as the Rust crate's
 * `Display`. Suitable for a log line or as the basis of a user-facing message; it never contains
 * any part of the input.
 *
 * @example
 * ```js
 * ERROR_MESSAGES.Checksum; // "the check digit or check letter does not match"
 * ```
 *
 * @type {Readonly<Record<ErrorKind, string>>}
 */
export const ERROR_MESSAGES = Object.freeze({
    Characters: "characters that cannot appear in this identifier",
    Length: "the wrong number of characters",
    Checksum: "the check digit or check letter does not match",
    Date: "an embedded date that is not a real calendar date",
    Structure: "a structural rule of the scheme is broken",
});

/**
 * Thrown by {@link AotearoaNationalHealthIndex.parse} for a value that {@link validate} rejects. Its `kind` names
 * the rule broken and its `message` is {@link ERROR_MESSAGES}`[kind]`; neither contains any
 * part of the input, so it is safe to log.
 *
 * @example
 * ```js
 * try {
 *     AotearoaNationalHealthIndex.parse("§ZZ0016");
 * } catch (error) {
 *     if (error instanceof IdentifierError) error.kind; // "Characters"
 * }
 * ```
 */
export class IdentifierError extends Error {
    /**
     * @param {ErrorKind} kind - The rule the value broke.
     */
    constructor(kind) {
        super(ERROR_MESSAGES[kind]);
        this.name = "IdentifierError";
        /**
         * The rule the value broke.
         *
         * @readonly
         * @type {ErrorKind}
         */
        this.kind = kind;
    }
}

/**
 * The one valid result, shared because it carries no data.
 *
 * @type {ValidationResult}
 */
const VALID = Object.freeze({ valid: true });

/**
 * A value that is not a string is a programming error, not invalid data, so it throws.
 *
 * @param {unknown} value - The argument to check.
 * @param {string} name - The function name, for the error message.
 * @returns {string} The value, now known to be a string.
 * @throws {TypeError} when `value` is not a string.
 */
function requireString(value, name) {
    if (typeof value !== "string") {
        throw new TypeError(`${name}: expected a string, got ${typeof value}`);
    }
    return value;
}

/**
 * Validates a National Health Index (NHI) Number (New Zealand).
 *
 * Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
 * AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
 * remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the
 * remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
 * letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
 * the HISO 10046 standard, so for that format only the shape is checked.
 *
 * The value is first reduced to its {@link compact} form; the rules then run in order and the
 * first one broken is returned. The errors this identifier can report, in that order:
 *
 * - `"Characters"`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
 * - `"Length"`: too few or too many characters once separators are removed.
 * - `"Structure"`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
 * - `"Checksum"`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
 *
 * @example
 * ```js
 * validate("ZZZ0016"); // { valid: true }
 * validate("§ZZ0016"); // { valid: false, error: "Characters" }
 * ```
 *
 * @param {string} value - The identifier as typed or stored, with or without separators.
 * @returns {ValidationResult} `{ valid: true }`, or `{ valid: false, error }` naming the first
 *   rule broken. A valid value is well formed; it is not proof that the identifier was issued.
 * @throws {TypeError} when `value` is not a string.
 */
export function validate(value) {
    // Separators are removed first, then the identifier's own rules run on what remains.
    const error = validateCompact(compactUnchecked(requireString(value, "validate")));
    return error === null ? VALID : Object.freeze({ valid: false, error });
}

/**
 * True when {@link validate} accepts the identifier. Use it where only a yes or no is needed,
 * such as filtering a list; use {@link validate} when the reason matters.
 *
 * @example
 * ```js
 * isValid("ZZZ0016"); // true
 * isValid(""); // false
 * ```
 *
 * @param {string} value - The identifier as typed or stored.
 * @returns {boolean} Whether the identifier is well formed.
 * @throws {TypeError} when `value` is not a string.
 */
export function isValid(value) {
    return validateCompact(compactUnchecked(requireString(value, "isValid"))) === null;
}

/**
 * The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
 *
 * {@link validate} calls this first, and {@link AotearoaNationalHealthIndex} stores its result. It never fails on
 * a string: validation, not normalization, decides whether a value is acceptable. Applying it
 * twice gives the same result as applying it once.
 *
 * @example
 * ```js
 * compact("ZZZ0016"); // "ZZZ0016"
 * ```
 *
 * @param {string} value - The identifier as typed or stored.
 * @returns {string} The compact form.
 * @throws {TypeError} when `value` is not a string.
 */
export function compact(value) {
    return compactUnchecked(requireString(value, "compact"));
}

/** Proves that a call to the {@link AotearoaNationalHealthIndex} constructor comes from this module. */
const CONSTRUCT = Symbol("AotearoaNationalHealthIndex");

/**
 * A National Health Index (NHI) Number (New Zealand) that has passed {@link validate}, held in its
 * {@link compact} form.
 *
 * The constructor is private: the only ways to make one are {@link AotearoaNationalHealthIndex.parse} and
 * {@link AotearoaNationalHealthIndex.tryParse}, and both validate first, so holding a `AotearoaNationalHealthIndex` proves the value
 * is well formed. Two spellings of one identifier give equal values.
 *
 * @example
 * ```js
 * const id = AotearoaNationalHealthIndex.parse("ZZZ0016");
 * id.value; // "ZZZ0016"
 * String(id); // "ZZZ0016"
 * JSON.stringify({ id }); // "{\"id\":\"ZZZ0016\"}"
 * ```
 */
export class AotearoaNationalHealthIndex {
    /** @type {string} */
    #value;

    /**
     * Private: use {@link AotearoaNationalHealthIndex.parse} or {@link AotearoaNationalHealthIndex.tryParse}.
     *
     * @private
     * @param {symbol} token - The module's private construction token.
     * @param {string} value - The compact form of a valid identifier.
     * @throws {TypeError} when called from outside this module.
     */
    constructor(token, value) {
        if (token !== CONSTRUCT) {
            throw new TypeError("AotearoaNationalHealthIndex: use AotearoaNationalHealthIndex.parse or AotearoaNationalHealthIndex.tryParse");
        }
        this.#value = value;
    }

    /**
     * Validates the identifier and keeps its {@link compact} form.
     *
     * @example
     * ```js
     * AotearoaNationalHealthIndex.parse("ZZZ0016").value; // "ZZZ0016"
     * ```
     *
     * @param {string} value - The identifier as typed or stored.
     * @returns {AotearoaNationalHealthIndex} The validated identifier.
     * @throws {IdentifierError} naming the first rule broken; see {@link validate}.
     * @throws {TypeError} when `value` is not a string.
     */
    static parse(value) {
        const normalized = compactUnchecked(requireString(value, "AotearoaNationalHealthIndex.parse"));
        const error = validateCompact(normalized);
        if (error !== null) throw new IdentifierError(error);
        return new AotearoaNationalHealthIndex(CONSTRUCT, normalized);
    }

    /**
     * Like {@link AotearoaNationalHealthIndex.parse}, but returns `undefined` instead of throwing for an invalid
     * value.
     *
     * @example
     * ```js
     * AotearoaNationalHealthIndex.tryParse("§ZZ0016"); // undefined
     * ```
     *
     * @param {string} value - The identifier as typed or stored.
     * @returns {AotearoaNationalHealthIndex | undefined} The validated identifier, or `undefined` when it is invalid.
     * @throws {TypeError} when `value` is not a string.
     */
    static tryParse(value) {
        const normalized = compactUnchecked(requireString(value, "AotearoaNationalHealthIndex.tryParse"));
        return validateCompact(normalized) === null ? new AotearoaNationalHealthIndex(CONSTRUCT, normalized) : undefined;
    }

    /**
     * The identifier in its {@link compact} form.
     *
     * @returns {string}
     */
    get value() {
        return this.#value;
    }

    /**
     * True when both hold the same identifier (compared in {@link compact} form).
     *
     * @param {unknown} other - The identifier to compare with.
     * @returns {boolean}
     */
    equals(other) {
        return other instanceof AotearoaNationalHealthIndex && this.#value === other.#value;
    }

    /**
     * The {@link compact} form, without separators.
     *
     * @returns {string}
     */
    toString() {
        return this.#value;
    }

    /**
     * The {@link compact} form, so `JSON.stringify` writes the identifier as a string.
     *
     * @returns {string}
     */
    toJSON() {
        return this.#value;
    }
}

// ---------------------------------------------------------------------------------------------
// The validator. It receives the compact form and applies the scheme's rules in order,
// returning the first rule broken, or null when every rule passes. It returns exactly what the
// Rust crate's validator returns for the same input.

/**
 * The scheme's rules, applied in order to the compact form: the first rule broken, or `null`
 * when every rule passes. Returns exactly what the Rust crate's `validate_compact` returns.
 *
 * @param {string} s
 * @returns {ErrorKind | null}
 */
function validateCompact(s) {
    // The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
    // A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
    const LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ";
    // Anything other than digits and upper-case letters is a Characters error.
    if (!isUpperAlnum(s)) return "Characters";
    // Both formats are exactly seven characters long; anything else is a Length error.
    if (s.length !== 7) return "Length";
    // True when the character is one of the 24 NHI letters (so I and O are rejected).
    /** @type {(c: string) => boolean} */
    const letter = (c) => c.length === 1 && LETTERS.includes(c);
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if (!([...s.slice(0, 3)].every(letter) && isDigits(s.slice(3, 5)))) return "Structure";
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if (letter(s[5] ?? "") && letter(s[6] ?? "")) return null;
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if (!isDigits(s.slice(5, 7))) return "Structure";
    // Value of one character: a letter is its 1-based position in LETTERS, a digit its face
    // value. Only letters and digits can reach here, so the digit branch only sees digits.
    /** @type {(c: string) => number} */
    const value = (c) => {
        const i = LETTERS.indexOf(c);
        return i >= 0 ? i + 1 : c.charCodeAt(0) - 48;
    };
    // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    const values = [...s.slice(0, 6)].map(value);
    const remainder = weightedSum(values, [7, 6, 5, 4, 3, 2]) % 11;
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if (remainder === 0) return "Checksum";
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    return (11 - remainder) % 10 === s.charCodeAt(6) - 48 ? null : "Checksum";
}

/**
 * Separators removed; see the exported `compact`.
 *
 * @param {string} value
 * @returns {string}
 */
function compactUnchecked(value) {
    return stripSeparators(value);
}

// ---------------------------------------------------------------------------------------------
// Private helpers. Each identifier package carries its own copy of the helpers it uses, so the
// packages share no code and have no dependencies.

/**
 * The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
 *
 * @param {string} value
 * @returns {string}
 */
function stripSeparators(value) {
    return value.replace(/[ .\-/]/g, "");
}

/**
 * True when `s` is non-empty and every character is an ASCII digit.
 *
 * @param {string} s
 * @returns {boolean}
 */
function isDigits(s) {
    return /^[0-9]+$/.test(s);
}

/**
 * True when `s` is non-empty and every character is an ASCII digit or upper-case letter.
 *
 * @param {string} s
 * @returns {boolean}
 */
function isUpperAlnum(s) {
    return /^[0-9A-Z]+$/.test(s);
}

/**
 * The sum of each digit times its weight, over as many digits as both lists have.
 *
 * @param {readonly number[]} digits
 * @param {readonly number[]} weights
 * @returns {number}
 */
function weightedSum(digits, weights) {
    let sum = 0;
    const n = Math.min(digits.length, weights.length);
    for (let i = 0; i < n; i++) sum += (digits[i] ?? 0) * (weights[i] ?? 0);
    return sum;
}
