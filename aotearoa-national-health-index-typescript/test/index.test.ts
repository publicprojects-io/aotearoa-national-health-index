import { describe, expect, test } from "vitest";

import { compact, ERROR_MESSAGES, IdentifierError, isValid, validate, AotearoaNationalHealthIndex, type ValidationResult } from "../src/index.js";

/** Every worked example in spec/index.md, with its documented result. */
const WORKED: ReadonlyArray<readonly [string, ValidationResult]> = [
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

describe("@publicprojects/aotearoa-national-health-index-with-typescript", () => {
    test("the documented example is valid, and every constructor agrees with validate", () => {
        expect(validate("ZZZ0016")).toEqual({ valid: true });
        expect(isValid("ZZZ0016")).toBe(true);
        const id = AotearoaNationalHealthIndex.parse("ZZZ0016");
        expect(id.value).toBe(compact("ZZZ0016"));
        expect(id.value).toBe("ZZZ0016");
        expect(String(id)).toBe(id.value);
        expect(JSON.parse(JSON.stringify(id))).toBe(id.value);
        expect(AotearoaNationalHealthIndex.tryParse("ZZZ0016")?.equals(id)).toBe(true);
        expect(id.equals(id)).toBe(true);
        expect(id.equals(AotearoaNationalHealthIndex.parse(compact("ZZZ0016")))).toBe(true);
        expect(id.equals(null)).toBe(false);
        expect(id.equals(undefined)).toBe(false);
        expect(id.equals(id.value)).toBe(false);
        expect(id.equals({})).toBe(false);
    });

    test.each(WORKED)("worked example %j", (value, expected) => {
        expect(validate(value)).toEqual(expected);
        expect(isValid(value)).toBe(expected.valid);
        if (expected.valid) {
            expect(AotearoaNationalHealthIndex.parse(value).value).toBe(compact(value));
        } else {
            expect(() => AotearoaNationalHealthIndex.parse(value)).toThrow(IdentifierError);
            try {
                AotearoaNationalHealthIndex.parse(value);
            } catch (error) {
                expect((error as IdentifierError).kind).toBe(expected.error);
            }
            expect(AotearoaNationalHealthIndex.tryParse(value)).toBeUndefined();
        }
    });

    test("compact is idempotent, and validating a value or its compact form agrees", () => {
        for (const [value] of WORKED) {
            const once = compact(value);
            expect(compact(once)).toBe(once);
            expect(validate(once)).toEqual(validate(value));
        }
    });

    test("validation is total: no string throws", () => {
        const example = [..."ZZZ0016"];
        for (let i = 0; i < example.length; i++) {
            for (const replacement of ["é", "€", "𝟘", "\u0000", "a", "Z", "-", " "]) {
                const chars = [...example];
                chars[i] = replacement;
                expect(() => validate(chars.join(""))).not.toThrow();
                expect(() => compact(chars.join(""))).not.toThrow();
            }
        }
        for (let i = 0; i + 1 < example.length; i++) {
            for (const replacement of ["é", "ß", "Ñ"]) {
                const chars = [...example];
                chars.splice(i, 2, replacement);
                expect(() => validate(chars.join(""))).not.toThrow();
            }
        }
        for (let n = 0; n < 40; n++) {
            for (const c of ["0", "9", "A", "é", "€", "§"]) {
                expect(() => validate(c.repeat(n))).not.toThrow();
            }
        }
        expect(() => validate("\ud800" + "ZZZ0016")).not.toThrow();
    });

    test("errors name the rule and never echo the input", () => {
        const result = validate("§ZZ0016");
        expect(result).toEqual({ valid: false, error: "Characters" });
        expect(() => AotearoaNationalHealthIndex.parse("§ZZ0016")).toThrow(IdentifierError);
        try {
            AotearoaNationalHealthIndex.parse("§ZZ0016");
        } catch (error) {
            expect(error).toBeInstanceOf(IdentifierError);
            expect((error as IdentifierError).kind).toBe("Characters");
            expect((error as IdentifierError).message).toBe(ERROR_MESSAGES.Characters);
            expect((error as IdentifierError).message).not.toContain("§");
        }
        expect(AotearoaNationalHealthIndex.tryParse("§ZZ0016")).toBeUndefined();
        expect(ERROR_MESSAGES.Checksum).toBe("the check digit or check letter does not match");
        expect(Object.isFrozen(ERROR_MESSAGES)).toBe(true);
    });

    test("a value that is not a string is a programming error", () => {
        expect(() => validate(42 as unknown as string)).toThrow(/^validate:/);
        expect(() => isValid(42 as unknown as string)).toThrow(/^isValid:/);
        expect(() => compact(null as unknown as string)).toThrow(/^compact:/);
        expect(() => AotearoaNationalHealthIndex.parse(undefined as unknown as string)).toThrow(/^AotearoaNationalHealthIndex\.parse:/);
        expect(() => AotearoaNationalHealthIndex.tryParse(undefined as unknown as string)).toThrow(/^AotearoaNationalHealthIndex\.tryParse:/);
    });
});

describe("@publicprojects/aotearoa-national-health-index-with-typescript: scheme-specific cases", () => {
    test("checks the original format", () => {
        // A valid original-format number whose check digit matches.
        expect(validate("ZZZ0024")).toEqual({ valid: true });
        // Another valid number with ordinary letters, from the published test range.
        expect(validate("ABC1235")).toEqual({ valid: true });
        // The same payload as a valid number with a wrong final digit fails the check.
        expect(validate("ZZZ0017")).toEqual({ valid: false, error: "Checksum" });
        // The letter I is not in the NHI alphabet, so the shape is wrong.
        expect(validate("ZZI0016")).toEqual({ valid: false, error: "Structure" });
        // Lower-case letters are not accepted.
        expect(validate("zzz0016")).toEqual({ valid: false, error: "Characters" });
    });
    test("accepts the new format shape", () => {
        // AAANNAX: the new format is accepted on shape alone.
        expect(validate("ABC12DV")).toEqual({ valid: true });
        // A letter then a digit at the end fits neither format.
        expect(validate("ABC12D1")).toEqual({ valid: false, error: "Structure" });
        // The letter O is excluded from the alphabet in the new format too.
        expect(validate("ABC12OV")).toEqual({ valid: false, error: "Structure" });
    });

    test("covers worked cases", () => {
        expect(validate("ZZZ001")).toEqual({ valid: false, error: "Length" });
    });
});
