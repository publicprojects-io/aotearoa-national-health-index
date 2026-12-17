using System;
using System.Linq;
using Xunit;
using E = PublicProjects.AotearoaNationalHealthIndexError;
using Id = PublicProjects.AotearoaNationalHealthIndex;

namespace PublicProjects.Tests;

public class AotearoaNationalHealthIndexTests
{
    /// <summary>Every worked example in spec/index.md, with its documented result.</summary>
    public static readonly TheoryData<string, E?> Worked = new()
    {
        { "ZZZ0016", null },
        { "ZZZ0024", null },
        { "ABC1235", null },
        { "ZZZ0017", E.Checksum },
        { "ZZI0016", E.Structure },
        { "zzz0016", E.Characters },
        { "ABC12DV", null },
        { "ABC12D1", E.Structure },
        { "ABC12OV", E.Structure },
        { "ZZZ001", E.Length },
        { "\u00a7ZZ0016", E.Characters },
    };

    /// <summary>The documented example is valid, and every constructor agrees with Validate.</summary>
    [Fact]
    public void ExampleIsValid()
    {
        Assert.Null(Id.Validate("ZZZ0016"));
        Assert.True(Id.IsValid("ZZZ0016"));
        var id = Id.Parse("ZZZ0016");
        Assert.Equal(Id.Compact("ZZZ0016"), id.Value);
        Assert.Equal("ZZZ0016", id.Value);
        Assert.Equal(id.Value, id.ToString());
        Assert.True(Id.TryParse("ZZZ0016", out var parsed));
        Assert.Equal(id, parsed);
        Assert.True(id == parsed);
        Assert.Equal(id.GetHashCode(), parsed.GetHashCode());
    }

    /// <summary>Every worked example in the spec gives the documented result.</summary>
    [Theory]
    [MemberData(nameof(Worked))]
    public void WorkedExamples(string value, E? expected)
    {
        Assert.Equal(expected, Id.Validate(value));
        Assert.Equal(expected is null, Id.IsValid(value));
        if (expected is { } error)
        {
            var thrown = Assert.Throws<AotearoaNationalHealthIndexException>(() => Id.Parse(value));
            Assert.Equal(error, thrown.Error);
            Assert.False(Id.TryParse(value, out _));
        }
        else
        {
            Assert.Equal(Id.Compact(value), Id.Parse(value).Value);
        }
    }

    /// <summary>Compact is idempotent, and validating a value or its compact form agrees.</summary>
    [Theory]
    [MemberData(nameof(Worked))]
    public void CompactIsIdempotent(string value, E? expected)
    {
        var once = Id.Compact(value);
        Assert.Equal(once, Id.Compact(once));
        Assert.Equal(expected, Id.Validate(once));
    }

    /// <summary>Validation is total: no string throws, and null is rejected clearly.</summary>
    [Fact]
    public void NeverThrows()
    {
        var example = "ZZZ0016";
        var chars = example.EnumerateRunes().Select(r => r.ToString()).ToArray();
        for (var i = 0; i < chars.Length; i++)
        {
            foreach (var replacement in new[] { "\u00e9", "\u20ac", "\ud835\udfd8", "\u0000", "a", "Z", "-", " " })
            {
                var copy = (string[])chars.Clone();
                copy[i] = replacement;
                var value = string.Concat(copy);
                _ = Id.Validate(value);
                _ = Id.Compact(value);
            }
        }
        for (var i = 0; i + 1 < chars.Length; i++)
        {
            foreach (var replacement in new[] { "\u00e9", "\u00df", "\u00d1", "\ud835\udfd8" })
            {
                var value = string.Concat(chars[..i]) + replacement + string.Concat(chars[(i + 2)..]);
                _ = Id.Validate(value);
            }
        }
        for (var n = 0; n < 40; n++)
        {
            foreach (var c in new[] { "0", "9", "A", "\u00e9", "\u20ac", "\u00a7" })
            {
                _ = Id.Validate(string.Concat(Enumerable.Repeat(c, n)));
            }
        }
        Assert.Throws<ArgumentNullException>(() => Id.Validate(null!));
        Assert.Throws<ArgumentNullException>(() => Id.Compact(null!));
        Assert.Throws<ArgumentNullException>(() => Id.Parse(null!));
        Assert.False(Id.IsValid(null));
        Assert.False(Id.TryParse(null, out _));
    }

    /// <summary>Errors name the rule and never echo the input.</summary>
    [Fact]
    public void ErrorsDoNotEchoInput()
    {
        Assert.Equal(E.Characters, Id.Validate("\u00a7ZZ0016"));
        var thrown = Assert.Throws<AotearoaNationalHealthIndexException>(() => Id.Parse("\u00a7ZZ0016"));
        Assert.Equal(E.Characters, thrown.Error);
        Assert.Equal(Id.Describe(E.Characters), thrown.Message);
        Assert.DoesNotContain("\u00a7", thrown.Message, StringComparison.Ordinal);
        Assert.Equal("the check digit or check letter does not match", Id.Describe(E.Checksum));
        Assert.Equal(new[] { E.Characters, E.Length, E.Checksum, E.Date, E.Structure }, Enum.GetValues<E>());
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    /// <summary>Checks the original format.</summary>
    [Fact]
    public void ChecksTheOriginalFormat()
    {
        // A valid original-format number whose check digit matches.
        Assert.Null(Id.Validate("ZZZ0024"));
        // Another valid number with ordinary letters, from the published test range.
        Assert.Null(Id.Validate("ABC1235"));
        // The same payload as a valid number with a wrong final digit fails the check.
        Assert.Equal(E.Checksum, Id.Validate("ZZZ0017"));
        // The letter I is not in the NHI alphabet, so the shape is wrong.
        Assert.Equal(E.Structure, Id.Validate("ZZI0016"));
        // Lower-case letters are not accepted.
        Assert.Equal(E.Characters, Id.Validate("zzz0016"));
    }
    /// <summary>Accepts the new format shape.</summary>
    [Fact]
    public void AcceptsTheNewFormatShape()
    {
        // AAANNAX: the new format is accepted on shape alone.
        Assert.Null(Id.Validate("ABC12DV"));
        // A letter then a digit at the end fits neither format.
        Assert.Equal(E.Structure, Id.Validate("ABC12D1"));
        // The letter O is excluded from the alphabet in the new format too.
        Assert.Equal(E.Structure, Id.Validate("ABC12OV"));
    }

    /// <summary>Covers worked cases.</summary>
    [Fact]
    public void CoversWorkedCases()
    {
        Assert.Equal(E.Length, Id.Validate("ZZZ001"));
    }
}
