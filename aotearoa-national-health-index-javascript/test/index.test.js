import assert from "node:assert/strict";
import { describe, test } from "node:test";

import { AotearoaNationalHealthIndex, compact, ERROR_MESSAGES, IdentifierError, isValid, validate } from "../src/index.js";

/** @typedef {import("../src/index.js").ValidationResult} ValidationResult */

/**
 * Every worked example in spec/index.md, with its documented result.
 *
 * @type {ReadonlyArray<readonly [string, ValidationResult]>}
 */
const WORKED = [
    ["ZZZ0016", { valid: true }],
    ["ZZZ0024", { valid: true }],
    ["ABC1235", { valid: true }],
    ["ZZZ0017", { valid: false, error: "Checksum" }],
    ["ZZI0016", { valid: false, error: "Structure" }],
    ["zzz0016", { valid: false, error: "Characters" }],
    ["ABC12DV", { valid: true }],
    ["ABC12D1", { valid: false, error: "Structure" }],
    ["ABC12OV", { valid: false, error: "Structure" }],
    ["ZZZ001", { valid: false, error: "Length" }],
    ["§ZZ0016", { valid: false, error: "Characters" }],
];

describe("@publicprojects/aotearoa-national-health-index-with-javascript", () => {
    test("the documented example is valid, and every constructor agrees with validate", () => {
        assert.deepEqual(validate("ZZZ0016"), { valid: true });
        assert.equal(isValid("ZZZ0016"), true);
        const id = AotearoaNationalHealthIndex.parse("ZZZ0016");
        assert.equal(id.value, compact("ZZZ0016"));
        assert.equal(id.value, "ZZZ0016");
        assert.equal(String(id), id.value);
        assert.equal(JSON.parse(JSON.stringify(id)), id.value);
        assert.equal(AotearoaNationalHealthIndex.tryParse("ZZZ0016")?.equals(id), true);
        assert.equal(AotearoaNationalHealthIndex.parse(compact("ZZZ0016")).equals(id), true);
        assert.equal(id.equals(null), false);
        assert.equal(id.equals(undefined), false);
        assert.equal(id.equals(id.value), false);
        assert.equal(id.equals({}), false);
    });

    for (const [value, expected] of WORKED) {
        test(`worked example ${JSON.stringify(value)}`, () => {
            assert.deepEqual(validate(value), expected);
            assert.equal(isValid(value), expected.valid);
            if (expected.valid) {
                assert.equal(AotearoaNationalHealthIndex.parse(value).value, compact(value));
            } else {
                assert.throws(() => AotearoaNationalHealthIndex.parse(value), { name: "IdentifierError", kind: expected.error });
                assert.equal(AotearoaNationalHealthIndex.tryParse(value), undefined);
            }
        });
    }

    test("compact is idempotent, and validating a value or its compact form agrees", () => {
        for (const [value] of WORKED) {
            const once = compact(value);
            assert.equal(compact(once), once);
            assert.deepEqual(validate(once), validate(value));
        }
    });

    test("validation is total: no string throws", () => {
        const example = [..."ZZZ0016"];
        for (let i = 0; i < example.length; i++) {
            for (const replacement of ["é", "€", "𝟘", "\u0000", "a", "Z", "-", " "]) {
                const chars = [...example];
                chars[i] = replacement;
                assert.doesNotThrow(() => validate(chars.join("")));
                assert.doesNotThrow(() => compact(chars.join("")));
            }
        }
        for (let i = 0; i + 1 < example.length; i++) {
            for (const replacement of ["é", "ß", "Ñ", "𝟘"]) {
                const chars = [...example];
                chars.splice(i, 2, replacement);
                assert.doesNotThrow(() => validate(chars.join("")));
            }
        }
        for (let n = 0; n < 40; n++) {
            for (const c of ["0", "9", "A", "é", "€", "§"]) {
                assert.doesNotThrow(() => validate(c.repeat(n)));
            }
        }
        // A lone surrogate is a JavaScript string too.
        assert.doesNotThrow(() => validate("\ud800" + "ZZZ0016"));
    });

    test("errors name the rule and never echo the input", () => {
        assert.deepEqual(validate("§ZZ0016"), { valid: false, error: "Characters" });
        assert.throws(() => AotearoaNationalHealthIndex.parse("§ZZ0016"), IdentifierError);
        try {
            AotearoaNationalHealthIndex.parse("§ZZ0016");
            assert.fail("expected an IdentifierError");
        } catch (error) {
            assert.ok(error instanceof IdentifierError);
            assert.equal(error.kind, "Characters");
            assert.equal(error.message, ERROR_MESSAGES.Characters);
            assert.equal(error.message.includes("§"), false);
        }
        assert.equal(AotearoaNationalHealthIndex.tryParse("§ZZ0016"), undefined);
        assert.equal(ERROR_MESSAGES.Checksum, "the check digit or check letter does not match");
        assert.equal(Object.isFrozen(ERROR_MESSAGES), true);
    });

    test("a value that is not a string is a programming error", () => {
        // @ts-expect-error: a number is not a string.
        assert.throws(() => validate(42), { name: "TypeError", message: /^validate:/ });
        // @ts-expect-error: a number is not a string.
        assert.throws(() => isValid(42), { name: "TypeError", message: /^isValid:/ });
        // @ts-expect-error: null is not a string.
        assert.throws(() => compact(null), { name: "TypeError", message: /^compact:/ });
        // @ts-expect-error: undefined is not a string.
        assert.throws(() => AotearoaNationalHealthIndex.parse(undefined), { name: "TypeError", message: /^AotearoaNationalHealthIndex\.parse:/ });
        // @ts-expect-error: undefined is not a string.
        assert.throws(() => AotearoaNationalHealthIndex.tryParse(undefined), { name: "TypeError", message: /^AotearoaNationalHealthIndex\.tryParse:/ });
    });

    test("the constructor is private", () => {
        // @ts-expect-error: the constructor is private.
        assert.throws(() => new AotearoaNationalHealthIndex(Symbol("AotearoaNationalHealthIndex"), "ZZZ0016"), TypeError);
    });
});

describe("@publicprojects/aotearoa-national-health-index-with-javascript: scheme-specific cases", () => {
    test("checks the original format", () => {
        // A valid original-format number whose check digit matches.
        assert.deepEqual(validate("ZZZ0024"), { valid: true });
        // Another valid number with ordinary letters, from the published test range.
        assert.deepEqual(validate("ABC1235"), { valid: true });
        // The same payload as a valid number with a wrong final digit fails the check.
        assert.deepEqual(validate("ZZZ0017"), { valid: false, error: "Checksum" });
        // The letter I is not in the NHI alphabet, so the shape is wrong.
        assert.deepEqual(validate("ZZI0016"), { valid: false, error: "Structure" });
        // Lower-case letters are not accepted.
        assert.deepEqual(validate("zzz0016"), { valid: false, error: "Characters" });
    });
    test("accepts the new format shape", () => {
        // AAANNAX: the new format is accepted on shape alone.
        assert.deepEqual(validate("ABC12DV"), { valid: true });
        // A letter then a digit at the end fits neither format.
        assert.deepEqual(validate("ABC12D1"), { valid: false, error: "Structure" });
        // The letter O is excluded from the alphabet in the new format too.
        assert.deepEqual(validate("ABC12OV"), { valid: false, error: "Structure" });
    });

    test("covers worked cases", () => {
        assert.deepEqual(validate("ZZZ001"), { valid: false, error: "Length" });
    });
});
