// ==== aotearoa-national-health-index
private static E? ValidateCompact(string s)
{
    // The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
    // A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
    const string Letters = "ABCDEFGHJKLMNPQRSTUVWXYZ";
    // Anything other than digits and upper-case letters is a Characters error.
    if (!IsUpperAlnum(s))
    {
        return E.Characters;
    }
    // Both formats are exactly seven characters long; anything else is a Length error.
    if (s.Length != 7)
    {
        return E.Length;
    }
    // True when the character is one of the 24 NHI letters (so I and O are rejected).
    static bool Letter(char c) => Letters.Contains(c);
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if (!(Letter(s[0]) && Letter(s[1]) && Letter(s[2]) && IsDigits(s[3..5])))
    {
        return E.Structure;
    }
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if (Letter(s[5]) && Letter(s[6]))
    {
        return null;
    }
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if (!IsDigits(s[5..7]))
    {
        return E.Structure;
    }
    // Value of one character: a letter is its 1-based position in Letters, a digit its face
    // value. Only letters and digits can reach here, so the digit branch only sees digits.
    static int Value(char c)
    {
        var i = Letters.IndexOf(c, StringComparison.Ordinal);
        return i >= 0 ? i + 1 : c - '0';
    }
    // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    var values = new int[6];
    for (var i = 0; i < 6; i++)
    {
        values[i] = Value(s[i]);
    }
    var remainder = WeightedSum(values, [7, 6, 5, 4, 3, 2]) % 11;
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if (remainder == 0)
    {
        return E.Checksum;
    }
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    return (11 - remainder) % 10 == s[6] - '0' ? null : E.Checksum;
}
// TESTS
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
