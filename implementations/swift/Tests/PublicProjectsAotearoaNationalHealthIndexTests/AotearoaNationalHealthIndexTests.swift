import Foundation
import XCTest
import PublicProjectsAotearoaNationalHealthIndex

final class AotearoaNationalHealthIndexTests: XCTestCase {
    /// Every worked example in spec/index.md, with its documented result (nil when valid).
    let worked: [(String, ErrorKind?)] = [
        ("ZZZ0016", nil),
        ("ZZZ0024", nil),
        ("ABC1235", nil),
        ("ZZZ0017", .checksum),
        ("ZZI0016", .structure),
        ("zzz0016", .characters),
        ("ABC12DV", nil),
        ("ABC12D1", .structure),
        ("ABC12OV", .structure),
        ("ZZZ001", .length),
        ("§ZZ0016", .characters),
    ]

    /// Asserts the result of `validate` for one value; nil means valid.
    func expect(_ value: String, _ want: ErrorKind?, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(AotearoaNationalHealthIndex.validate(value), want, "validate(\(value.debugDescription))", file: file, line: line)
    }

    /// Asserts that two strings have the same UTF-8 bytes (String == would allow canonical
    /// equivalents).
    func sameBytes(_ a: String, _ b: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(Array(a.utf8), Array(b.utf8), "\(a.debugDescription) != \(b.debugDescription)", file: file, line: line)
    }

    func testExampleIsValidAndEveryConstructorAgrees() throws {
        expect("ZZZ0016", nil)
        XCTAssertTrue(AotearoaNationalHealthIndex.isValid("ZZZ0016"))
        let id = try AotearoaNationalHealthIndex.parse("ZZZ0016")
        sameBytes(id.value, AotearoaNationalHealthIndex.compact("ZZZ0016"))
        sameBytes(id.value, "ZZZ0016")
        sameBytes(id.description, id.value)
        XCTAssertEqual(AotearoaNationalHealthIndex("ZZZ0016"), id)
        XCTAssertEqual(AotearoaNationalHealthIndex(id.description), id)
        XCTAssertEqual(try AotearoaNationalHealthIndex.parse(AotearoaNationalHealthIndex.compact("ZZZ0016")), id, "two spellings of one identifier differ")
        XCTAssertEqual(Set([id, try AotearoaNationalHealthIndex.parse(AotearoaNationalHealthIndex.compact("ZZZ0016"))]).count, 1)
        XCTAssertFalse(id < id)
        let data = try JSONEncoder().encode([id])
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        XCTAssertEqual(String(decoding: try encoder.encode([id]), as: UTF8.self), "[\"ZZZ0016\"]")
        XCTAssertEqual(try JSONDecoder().decode([AotearoaNationalHealthIndex].self, from: data), [id])
        XCTAssertThrowsError(try JSONDecoder().decode([AotearoaNationalHealthIndex].self, from: Data("[\"§ZZ0016\"]".utf8)))
    }

    func testWorkedExamples() {
        for (value, want) in worked {
            expect(value, want)
            XCTAssertEqual(AotearoaNationalHealthIndex.isValid(value), want == nil, "isValid(\(value.debugDescription)) disagrees with validate")
            XCTAssertEqual(AotearoaNationalHealthIndex(value) == nil, want != nil)
            do {
                let id = try AotearoaNationalHealthIndex.parse(value)
                XCTAssertNil(want, "parse(\(value.debugDescription)) accepted")
                sameBytes(id.value, AotearoaNationalHealthIndex.compact(value))
            } catch {
                XCTAssertEqual(error as? ErrorKind, want, "parse(\(value.debugDescription)) threw \(error)")
            }
        }
    }

    func testCompactIsIdempotent() {
        for (value, want) in worked {
            let once = AotearoaNationalHealthIndex.compact(value)
            sameBytes(AotearoaNationalHealthIndex.compact(once), once)
            expect(once, want)
        }
    }

    func testValidationIsTotal() {
        let scalars = Array("ZZZ0016".unicodeScalars)
        let replacements: [Unicode.Scalar] = ["é", "€", "𝟘", "\u{0}", "a", "Z", "-", " ", "\u{301}"]
        for i in scalars.indices {
            for r in replacements {
                var copied = scalars
                copied[i] = r
                let value = String(String.UnicodeScalarView(copied))
                _ = AotearoaNationalHealthIndex.validate(value)
                _ = AotearoaNationalHealthIndex.compact(value)
                _ = AotearoaNationalHealthIndex(value)
            }
        }
        for i in 0..<max(scalars.count - 1, 0) {
            for r in ["é", "ß", "Ñ", "𝟘", "e\u{301}", "🇬🇧"] {
                let value = String(String.UnicodeScalarView(scalars[..<i])) + r + String(String.UnicodeScalarView(scalars[(i + 2)...]))
                _ = AotearoaNationalHealthIndex.validate(value)
            }
        }
        for n in 0..<40 {
            for c in ["0", "9", "A", "é", "€", "§"] {
                _ = AotearoaNationalHealthIndex.validate(String(repeating: c, count: n))
            }
        }
        // Swift strings are always valid Unicode; decoding invalid UTF-8 gives U+FFFD.
        _ = AotearoaNationalHealthIndex.validate(String(decoding: [0xFF, 0xFE], as: UTF8.self))
    }

    func testErrorsNameTheRuleAndNeverEchoTheInput() {
        let error = AotearoaNationalHealthIndex.validate("§ZZ0016")
        XCTAssertEqual(error, .characters)
        XCTAssertEqual(error?.description, "characters that cannot appear in this identifier")
        XCTAssertFalse(String(describing: error).contains("§"))
        XCTAssertEqual(ErrorKind.checksum.description, "the check digit or check letter does not match")
        XCTAssertEqual(ErrorKind.allCases.map(\.rawValue), ["Characters", "Length", "Checksum", "Date", "Structure"])
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    func testChecksTheOriginalFormat() {
        // A valid original-format number whose check digit matches.
        expect("ZZZ0024", nil)
        // Another valid number with ordinary letters, from the published test range.
        expect("ABC1235", nil)
        // The same payload as a valid number with a wrong final digit fails the check.
        expect("ZZZ0017", .checksum)
        // The letter I is not in the NHI alphabet, so the shape is wrong.
        expect("ZZI0016", .structure)
        // Lower-case letters are not accepted.
        expect("zzz0016", .characters)
    }
    func testAcceptsTheNewFormatShape() {
        // AAANNAX: the new format is accepted on shape alone.
        expect("ABC12DV", nil)
        // A letter then a digit at the end fits neither format.
        expect("ABC12D1", .structure)
        // The letter O is excluded from the alphabet in the new format too.
        expect("ABC12OV", .structure)
    }

    func testCoversWorkedCases() {
        expect("ZZZ001", .length)
    }
}
