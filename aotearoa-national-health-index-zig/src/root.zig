//! Validate the National Health Index (NHI) Number of New Zealand (National Health Index (NHI) Number).
//!
//! Seven-character identifier (three letters, four digits) assigned to every person who uses health
//! or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check
//! digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses
//! a Modulus-23 check digit instead, to extend the identifier space.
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
//! - `.characters`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
//! - `.length`: too few or too many characters once separators are removed.
//! - `.structure`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
//! - `.checksum`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
//!
//! Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
//! that passes is well formed; it does not prove that the identifier was issued.
//!
//! This package is the Zig twin of the Rust crate aotearoa-national-health-index: same rules, same
//! error kinds, same worked examples. The contract is in spec/index.md. It needs only the Zig
//! standard library.
//!
//! ```zig
//! const id = @import("aotearoa_national_health_index");
//! _ = id.validate("ZZZ0016"); // null
//! const parsed = try id.Identifier.parse("ZZZ0016");
//! _ = parsed.value(); // "ZZZ0016"
//! ```

const std = @import("std");

/// Why an identifier failed validation: which rule it broke.
///
/// The kinds are the same in every identifier package of this family, and match the Rust
/// crates' Error variants. Neither a kind nor its description contains any part of the input,
/// so both are safe to log.
pub const ErrorKind = enum {
    /// Characters: Characters that cannot appear in this identifier. For this identifier: a
    /// character outside the identifier's alphabet, such as a letter where only digits belong, a
    /// lower-case letter, or a symbol.
    characters,

    /// Length: The wrong number of characters. For this identifier: too few or too many characters
    /// once separators are removed.
    length,

    /// Checksum: The check digit or check letter does not match. For this identifier: the check
    /// digit or check letter does not match the rest of the number, which usually means a typing
    /// mistake.
    checksum,

    /// Date: An embedded date of birth that is not a real calendar date. Never reported by this
    /// identifier; it exists so that every identifier package has the same error kinds.
    date,

    /// Structure: Another structural rule of the scheme (an unassigned prefix, a reserved block, an
    /// impossible serial). For this identifier: a rule of the scheme is broken, such as an
    /// unassigned prefix, a reserved block, a region code that does not exist, or a serial that is
    /// never issued.
    structure,

    /// A short lower-case description of the rule, the same text as the Rust crate's Display.
    /// It never contains any part of the input.
    pub fn description(self: ErrorKind) []const u8 {
        return switch (self) {
            .characters => "characters that cannot appear in this identifier",
            .length => "the wrong number of characters",
            .checksum => "the check digit or check letter does not match",
            .date => "an embedded date that is not a real calendar date",
            .structure => "a structural rule of the scheme is broken",
        };
    }

    /// The member of `ParseError` for this kind.
    pub fn toError(self: ErrorKind) ParseError {
        return switch (self) {
            .characters => error.Characters,
            .length => error.Length,
            .checksum => error.Checksum,
            .date => error.Date,
            .structure => error.Structure,
        };
    }

    /// The kind for a member of `ParseError`.
    pub fn fromError(err: ParseError) ErrorKind {
        return switch (err) {
            error.Characters => .characters,
            error.Length => .length,
            error.Checksum => .checksum,
            error.Date => .date,
            error.Structure => .structure,
        };
    }
};

/// The errors `Identifier.parse` returns: one per `ErrorKind`, converted with
/// `ErrorKind.toError` and `ErrorKind.fromError`.
pub const ParseError = error{ Characters, Length, Checksum, Date, Structure };

// ---------------------------------------------------------------------------------------------
// Implementation details: the validator and the helpers it uses. Not part of the API.
//
// The validator receives the compact form and applies the scheme's rules in order, returning the
// first rule broken, or null when every rule passes. It returns exactly what the Rust crate's
// validator returns for the same input. Each identifier package carries its own copy of the
// helpers it uses, so the packages share no code and have no dependencies.

/// Writes the identifier with its separators (space, dot, dash, slash) removed into `out`
/// (at least `value.len` bytes) and returns the written part; nothing else is touched.
fn stripSeparators(value: []const u8, out: []u8) []u8 {
    var n: usize = 0;
    for (value) |c| {
        if (c != ' ' and c != '.' and c != '-' and c != '/') {
            out[n] = c;
            n += 1;
        }
    }
    return out[0..n];
}

/// True when the byte `c` is an ASCII digit.
fn isAsciiDigit(c: u8) bool {
    return c >= '0' and c <= '9';
}

/// True when the byte `c` is an ASCII upper-case letter.
fn isAsciiUpper(c: u8) bool {
    return c >= 'A' and c <= 'Z';
}

/// The value of a byte as a decimal digit: wrapping unsigned `c -% '0'`, matching Rust's
/// `wrapping_sub(b'0')` so non-digit bytes never go negative.
fn digitValue(c: u8) i64 {
    return @as(i64, c -% '0');
}

/// True when `s` is non-empty and every byte is an ASCII digit.
fn isDigits(s: []const u8) bool {
    if (s.len == 0) return false;
    for (s) |c| {
        if (!isAsciiDigit(c)) return false;
    }
    return true;
}

/// True when `s` is non-empty and every byte is an ASCII digit or upper-case letter.
fn isUpperAlnum(s: []const u8) bool {
    if (s.len == 0) return false;
    for (s) |c| {
        if (!isAsciiDigit(c) and !isAsciiUpper(c)) return false;
    }
    return true;
}

/// The sum of each digit times its weight, over as many digits as both lists have.
fn weightedSum(digits: []const i64, weights: []const i64) i64 {
    var sum: i64 = 0;
    const n = @min(digits.len, weights.len);
    for (digits[0..n], weights[0..n]) |d, w| {
        sum += d * w;
    }
    return sum;
}

/// True when the byte `c` is one of the bytes of `set`, as Rust's `b"ABC".contains(&c)`.
fn byteIn(c: u8, set: []const u8) bool {
    return std.mem.indexOfScalar(u8, set, c) != null;
}

/// The longest compact form a valid value can have.
const max_compact_length: usize = 7;

// The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
// A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
const letters = "ABCDEFGHJKLMNPQRSTUVWXYZ";

/// True when the byte is one of the 24 NHI letters (so I and O are rejected).
fn letter(c: u8) bool {
    return byteIn(c, letters);
}

/// Value of one character: a letter is its 1-based position in the NHI alphabet, a digit its
/// face value. Only letters and digits can reach here, so the fallback 0 is never used.
fn charValue(c: u8) i64 {
    if (std.mem.indexOfScalar(u8, letters, c)) |i| return @as(i64, @intCast(i)) + 1;
    return if (isAsciiDigit(c)) digitValue(c) else 0;
}

fn validateCompact(s: []const u8) ?ErrorKind {
    // Anything other than digits and upper-case letters is a Characters error.
    if (!isUpperAlnum(s)) return .characters;
    // Both formats are exactly seven characters long; anything else is a Length error.
    if (s.len != 7) return .length;
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if (!(letter(s[0]) and letter(s[1]) and letter(s[2]) and isDigits(s[3..5]))) return .structure;
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if (letter(s[5]) and letter(s[6])) return null;
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if (!isDigits(s[5..7])) return .structure;
    // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    var values: [6]i64 = undefined;
    for (s[0..6], 0..) |c, i| values[i] = charValue(c);
    const remainder = @mod(weightedSum(&values, &.{ 7, 6, 5, 4, 3, 2 }), 11);
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if (remainder == 0) return .checksum;
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    if (@mod(11 - remainder, 10) == digitValue(s[6])) return null;
    return .checksum;
}

/// Separators removed; see `compact`.
fn compactUnchecked(value: []const u8, out: []u8) []u8 {
    return stripSeparators(value, out);
}

/// How many bytes the compact form can be longer than the input: none.
const compact_growth: usize = 0;

/// Inputs up to this many bytes are compacted in a stack buffer; longer ones in a temporary
/// buffer from `std.heap.page_allocator`.
const stack_buffer_len: usize = 256;

/// Calls `f(context, compact form of value)` and returns its result, with the compact form in a
/// stack buffer, or for long input in a temporary heap buffer.
fn withCompact(value: []const u8, comptime R: type, context: anytype, comptime f: fn (@TypeOf(context), []const u8) R) R {
    var stack: [stack_buffer_len + compact_growth]u8 = undefined;
    const need = compactBufferLen(value.len);
    if (need <= stack.len) {
        return f(context, compactUnchecked(value, stack[0..need]));
    }
    const heap = std.heap.page_allocator.alloc(u8, need) catch @panic("out of memory");
    defer std.heap.page_allocator.free(heap);
    return f(context, compactUnchecked(value, heap));
}

/// Validates the compact form and, when it is valid and `into` is not null, stores it there.
fn validateInto(into: ?*Identifier, s: []const u8) ?ErrorKind {
    if (validateCompact(s)) |kind| return kind;
    if (into) |dest| {
        // A valid compact form is never longer than max_compact_length (validateCompact checks
        // the length), so it always fits.
        if (s.len > Identifier.capacity) @panic("valid value longer than its capacity");
        @memcpy(dest.bytes[0..s.len], s);
        dest.len = @intCast(s.len);
    }
    return null;
}

// ---------------------------------------------------------------------------------------------
// Public API.

/// Validates a National Health Index (NHI) Number (New Zealand).
///
/// The value is first reduced to its `compact` form; the rules then run in order and the first
/// one broken is returned. The errors this identifier can report, in that order:
///
/// - `.characters`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
/// - `.length`: too few or too many characters once separators are removed.
/// - `.structure`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
/// - `.checksum`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
///
/// Returns null when every rule passes, otherwise the first rule broken. A passing value is well
/// formed; it is not proof that the identifier was issued. The value is read as bytes.
pub fn validate(value: []const u8) ?ErrorKind {
    // Separators are removed first, then the identifier's own rules run on what remains.
    return withCompact(value, ?ErrorKind, @as(?*Identifier, null), validateInto);
}

/// True when `validate` accepts the identifier.
pub fn isValid(value: []const u8) bool {
    return validate(value) == null;
}

/// The number of bytes `compact` may write for a value of `len` bytes: the size its `out`
/// buffer needs. Usable at comptime to size an array.
pub fn compactBufferLen(len: usize) usize {
    return len + compact_growth;
}

/// The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
///
/// Writes the compact form into `out`, which must hold at least `compactBufferLen(value.len)`
/// bytes (it panics otherwise), and returns the written part of `out`. `validate` calls this
/// first, and `Identifier` stores its result. It never fails: validation, not normalization,
/// decides whether a value is acceptable. Applying it twice gives the same result as applying it
/// once.
pub fn compact(value: []const u8, out: []u8) []u8 {
    if (out.len < compactBufferLen(value.len)) @panic("compact: the output buffer is too small");
    return compactUnchecked(value, out);
}

/// The compact form of `value` (see `compact`) in memory from `allocator`, which the caller
/// frees.
pub fn compactAlloc(allocator: std.mem.Allocator, value: []const u8) std.mem.Allocator.Error![]u8 {
    const buffer = try allocator.alloc(u8, compactBufferLen(value.len));
    errdefer allocator.free(buffer);
    const n = compactUnchecked(value, buffer).len;
    return allocator.realloc(buffer, n);
}

/// A National Health Index (NHI) Number (New Zealand) that has passed `validate`, held in its
/// `compact` form in a fixed inline buffer: copying it copies the value, and it needs no allocator
/// and no deinit.
///
/// Make one only with `parse`, which validates first, so holding one proves the value is well
/// formed. Do not set the fields directly.
pub const Identifier = struct {
    /// The longest compact form a valid value can have, in bytes.
    pub const capacity: usize = max_compact_length;

    /// The compact form is `bytes[0..len]`.
    bytes: [capacity]u8,
    len: u8,

    /// Validates the identifier and keeps its `compact` form; the error names the first rule
    /// broken.
    pub fn parse(input: []const u8) ParseError!Identifier {
        var result: Identifier = .{ .bytes = undefined, .len = 0 };
        if (withCompact(input, ?ErrorKind, @as(?*Identifier, &result), validateInto)) |kind| {
            return kind.toError();
        }
        return result;
    }

    /// The identifier in its compact form; the slice points into `self`.
    pub fn value(self: *const Identifier) []const u8 {
        return self.bytes[0..self.len];
    }

    /// True when both hold the same compact form.
    pub fn eql(self: *const Identifier, other: *const Identifier) bool {
        return std.mem.eql(u8, self.value(), other.value());
    }

    /// Writes the compact form, for `{f}` in a format string.
    pub fn format(self: *const Identifier, writer: *std.Io.Writer) std.Io.Writer.Error!void {
        try writer.writeAll(self.value());
    }
};

// ---------------------------------------------------------------------------------------------
// Tests: the worked examples of spec/index.md, the properties every identifier package of this
// family shares, and the scheme-specific cases ported from the Rust crate. The README examples
// are in readme_test.zig.

/// Asserts the result of `validate` for one value; null means valid.
fn expect(value: []const u8, want: ?ErrorKind) !void {
    std.testing.expectEqual(want, validate(value)) catch |err| {
        std.debug.print("validate(\"{s}\")\n", .{value});
        return err;
    };
}

/// Asserts the compact form of one value.
fn expectCompact(value: []const u8, want: []const u8) !void {
    const got = try compactAlloc(std.testing.allocator, value);
    defer std.testing.allocator.free(got);
    try std.testing.expectEqualStrings(want, got);
}

const WorkedExample = struct { value: []const u8, want: ?ErrorKind };

/// Every worked example in spec/index.md, with its documented result (null when valid).
const worked = [_]WorkedExample{
    .{ .value = "ZZZ0016", .want = null },
    .{ .value = "ZZZ0024", .want = null },
    .{ .value = "ABC1235", .want = null },
    .{ .value = "ZZZ0017", .want = .checksum },
    .{ .value = "ZZI0016", .want = .structure },
    .{ .value = "zzz0016", .want = .characters },
    .{ .value = "ABC12DV", .want = null },
    .{ .value = "ABC12D1", .want = .structure },
    .{ .value = "ABC12OV", .want = .structure },
    .{ .value = "ZZZ001", .want = .length },
    .{ .value = "§ZZ0016", .want = .characters },
};

/// Appends `part` to `buffer` at `n.*`.
fn append(buffer: []u8, n: *usize, part: []const u8) void {
    @memcpy(buffer[n.* .. n.* + part.len], part);
    n.* += part.len;
}

/// The byte length of the UTF-8 character that starts at `s[i]`.
fn charLen(s: []const u8, i: usize) usize {
    var j = i + 1;
    while (j < s.len and s[j] & 0xC0 == 0x80) j += 1;
    return j - i;
}

test "example is valid and every constructor agrees" {
    try expect("ZZZ0016", null);
    try std.testing.expect(isValid("ZZZ0016"));
    const parsed = try Identifier.parse("ZZZ0016");
    try expectCompact("ZZZ0016", parsed.value());
    try std.testing.expectEqualStrings("ZZZ0016", parsed.value());
    const again = try Identifier.parse(parsed.value());
    try std.testing.expect(parsed.eql(&again));
    var printed: [Identifier.capacity]u8 = undefined;
    try std.testing.expectEqualStrings("ZZZ0016", try std.fmt.bufPrint(&printed, "{f}", .{parsed}));
    try std.testing.expect(7 <= Identifier.capacity);
}

test "worked examples" {
    for (worked) |w| {
        try expect(w.value, w.want);
        try std.testing.expectEqual(w.want == null, isValid(w.value));
        if (Identifier.parse(w.value)) |parsed| {
            try std.testing.expect(w.want == null);
            try expectCompact(w.value, parsed.value());
        } else |err| {
            try std.testing.expectEqual(w.want, ErrorKind.fromError(err));
        }
    }
}

test "compact is idempotent" {
    for (worked) |w| {
        const once = try compactAlloc(std.testing.allocator, w.value);
        defer std.testing.allocator.free(once);
        try expectCompact(once, once);
        try expect(once, w.want);
    }
}

test "validation is total" {
    const example = "ZZZ0016";
    const replacements = [_][]const u8{ "\xc3\xa9", "\xe2\x82\xac", "\xf0\x9d\x9f\x98", "\x00", "a", "Z", "-", " " };
    const wide = [_][]const u8{ "\xc3\xa9", "\xc3\x9f", "\xc3\x91", "\xf0\x9d\x9f\x98" };
    var buffer: [512]u8 = undefined;
    var out: [512]u8 = undefined;
    var i: usize = 0;
    while (i < example.len) : (i += charLen(example, i)) {
        const next = i + charLen(example, i);
        for (replacements) |r| {
            var n: usize = 0;
            append(&buffer, &n, example[0..i]);
            append(&buffer, &n, r);
            append(&buffer, &n, example[next..]);
            _ = validate(buffer[0..n]);
            _ = compact(buffer[0..n], &out);
            _ = Identifier.parse(buffer[0..n]) catch {};
        }
        // A two-byte or four-byte character in place of two characters.
        if (next < example.len) {
            const after = next + charLen(example, next);
            for (wide) |r| {
                var n: usize = 0;
                append(&buffer, &n, example[0..i]);
                append(&buffer, &n, r);
                append(&buffer, &n, example[after..]);
                _ = validate(buffer[0..n]);
            }
        }
    }
    const units = [_][]const u8{ "0", "9", "A", "\xc3\xa9", "\xe2\x82\xac", "\xc2\xa7" };
    for (0..40) |count| {
        for (units) |unit| {
            var n: usize = 0;
            for (0..count) |_| append(&buffer, &n, unit);
            _ = validate(buffer[0..n]);
            _ = compact(buffer[0..n], &out);
            _ = Identifier.parse(buffer[0..n]) catch {};
        }
    }
    // Long input, overlong/control bytes, and bytes that are not UTF-8 at all, are strings too.
    const long: [100000]u8 = @splat('9');
    _ = validate(&long);
    _ = validate("\xff\xfe");
    _ = compact("\xff\xfe", &out);
    for ([_][]const u8{ "\xc0\xa0", "\xe0\x80\xa0", "\xf0\x80\x80\xa0", "\xed\xa0\x80", "\xf4\x90\x80\x80", "\x00\x01\x1f\x2f\x80\xff" }) |edge| {
        _ = validate(edge);
        _ = compact(edge, &out);
        _ = Identifier.parse(edge) catch {};
    }
    _ = validate("");
}

test "errors name the rule and never echo the input" {
    try std.testing.expectEqual(ErrorKind.characters, validate("§ZZ0016").?);
    try std.testing.expectError(error.Characters, Identifier.parse("§ZZ0016"));
    try std.testing.expectEqualStrings("the check digit or check letter does not match", ErrorKind.checksum.description());
    const kinds = [_]ErrorKind{ .characters, .length, .checksum, .date, .structure };
    for (kinds, 0..) |kind, i| {
        try std.testing.expectEqual(i, @backingInt(kind));
        try std.testing.expect(kind.description().len > 0);
        try std.testing.expect(std.mem.indexOf(u8, kind.description(), "\xc2\xa7") == null);
        try std.testing.expectEqual(kind, ErrorKind.fromError(kind.toError()));
    }
    try std.testing.expectEqual(0, @backingInt(ErrorKind.characters));
    try std.testing.expectEqual(4, @backingInt(ErrorKind.structure));
}

test "compact of empty input" {
    var out: [compactBufferLen(0)]u8 = undefined;
    try std.testing.expectEqualStrings("", compact("", &out));
    const empty = try compactAlloc(std.testing.allocator, "");
    defer std.testing.allocator.free(empty);
    try std.testing.expectEqual(0, empty.len);
}

test "compactAlloc frees buffer when realloc fails" {
    var failing = std.testing.FailingAllocator.init(std.testing.allocator, .{ .fail_index = 0 });
    try std.testing.expectError(error.OutOfMemory, compactAlloc(failing.allocator(), "ZZZ0016"));

    const ShrinkFailAllocator = struct {
        backing: std.mem.Allocator,
        allocated: bool = false,
        fn alloc(ctx: *anyopaque, len: usize, alignment: std.mem.Alignment, ret_addr: usize) ?[*]u8 {
            const self: *@This() = @ptrCast(@alignCast(ctx));
            if (self.allocated) return null;
            self.allocated = true;
            return self.backing.rawAlloc(len, alignment, ret_addr);
        }
        fn resize(_: *anyopaque, _: []u8, _: std.mem.Alignment, _: usize, _: usize) bool {
            return false;
        }
        fn remap(_: *anyopaque, _: []u8, _: std.mem.Alignment, _: usize, _: usize) ?[*]u8 {
            return null;
        }
        fn free(ctx: *anyopaque, memory: []u8, alignment: std.mem.Alignment, ret_addr: usize) void {
            const self: *@This() = @ptrCast(@alignCast(ctx));
            self.backing.rawFree(memory, alignment, ret_addr);
        }
        fn allocator(self: *@This()) std.mem.Allocator {
            return .{
                .ptr = self,
                .vtable = &.{ .alloc = alloc, .resize = resize, .remap = remap, .free = free },
            };
        }
    };
    var shrink_fail = ShrinkFailAllocator{ .backing = std.testing.allocator };
    try std.testing.expectError(error.OutOfMemory, compactAlloc(shrink_fail.allocator(), "ZZZ0016"));
}

// Scheme-specific cases, ported from the Rust crate's tests.

test "checks_the_original_format" {
    // A valid original-format number whose check digit matches.
    try expect("ZZZ0024", null);
    // Another valid number with ordinary letters, from the published test range.
    try expect("ABC1235", null);
    // The same payload as a valid number with a wrong final digit fails the check.
    try expect("ZZZ0017", .checksum);
    // The letter I is not in the NHI alphabet, so the shape is wrong.
    try expect("ZZI0016", .structure);
    // Lower-case letters are not accepted.
    try expect("zzz0016", .characters);
}
test "accepts_the_new_format_shape" {
    // AAANNAX: the new format is accepted on shape alone.
    try expect("ABC12DV", null);
    // A letter then a digit at the end fits neither format.
    try expect("ABC12D1", .structure);
    // The letter O is excluded from the alphabet in the new format too.
    try expect("ABC12OV", .structure);
}

test "covers_worked_cases" {
    try expect("ZZZ001", .length);
}
