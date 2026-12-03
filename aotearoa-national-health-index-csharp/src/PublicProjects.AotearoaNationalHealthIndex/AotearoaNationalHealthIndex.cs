// National Health Index (NHI) Number — New Zealand.
//
// The C# twin of the Rust crate `aotearoa-national-health-index`: same rules, same error kinds,
// same worked examples. The contract is in spec/index.md.

using System;
using System.Diagnostics.CodeAnalysis;
using E = PublicProjects.AotearoaNationalHealthIndexError;

namespace PublicProjects;

/// <summary>
/// Why a National Health Index (NHI) Number (New Zealand) failed validation: which rule it broke.
/// </summary>
/// <remarks>
/// <see cref="AotearoaNationalHealthIndex.Validate"/> reports the first rule broken. The members are the same in every
/// identifier package of this family, and match the Rust crates' <c>Error</c> variants. A value
/// carries no part of the rejected input, so it is safe to log.
/// </remarks>
public enum AotearoaNationalHealthIndexError
{
    /// <summary>
    /// Characters that cannot appear in this identifier. For this identifier: a character outside
    /// the identifier's alphabet, such as a letter where only digits belong, a lower-case letter,
    /// or a symbol.
    /// </summary>
    Characters,

    /// <summary>
    /// The wrong number of characters. For this identifier: too few or too many characters once
    /// separators are removed.
    /// </summary>
    Length,

    /// <summary>
    /// The check digit or check letter does not match. For this identifier: the check digit or
    /// check letter does not match the rest of the number, which usually means a typing mistake.
    /// </summary>
    Checksum,

    /// <summary>
    /// An embedded date of birth that is not a real calendar date. Never reported by this
    /// identifier; it exists so that every identifier package has the same error kinds.
    /// </summary>
    Date,

    /// <summary>
    /// Another structural rule of the scheme (an unassigned prefix, a reserved block, an impossible
    /// serial). For this identifier: a rule of the scheme is broken, such as an unassigned prefix,
    /// a reserved block, a region code that does not exist, or a serial that is never issued.
    /// </summary>
    Structure,
}

/// <summary>
/// The exception thrown by <see cref="AotearoaNationalHealthIndex.Parse(string)"/>. Its <see cref="Error"/> names the
/// rule that failed, and its message is the fixed description of that rule: it never carries any
/// part of the rejected input, so it is safe to log.
/// </summary>
public sealed class AotearoaNationalHealthIndexException : FormatException
{
    /// <summary>Makes the exception for a failed validation with an unspecified rule.</summary>
    public AotearoaNationalHealthIndexException()
        : this(E.Characters)
    {
    }

    /// <summary>Makes the exception for one rule.</summary>
    /// <param name="error">The rule that failed.</param>
    public AotearoaNationalHealthIndexException(E error)
        : base(AotearoaNationalHealthIndex.Describe(error))
    {
        Error = error;
    }

    /// <summary>Makes the exception with a custom message.</summary>
    /// <param name="message">The message.</param>
    public AotearoaNationalHealthIndexException(string message)
        : base(message)
    {
    }

    /// <summary>Makes the exception with a custom message and an inner exception.</summary>
    /// <param name="message">The message.</param>
    /// <param name="innerException">The exception that caused this one.</param>
    public AotearoaNationalHealthIndexException(string message, Exception innerException)
        : base(message, innerException)
    {
    }

    /// <summary>The rule that failed.</summary>
    public E Error { get; }
}

/// <summary>
/// A National Health Index (NHI) Number (New Zealand) that has passed Validate, held in its compact
/// form, together with the static functions that validate one.
/// </summary>
/// <remarks>
/// <para>
/// Seven-character identifier (three letters, four digits) assigned to every person who uses health
/// or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check
/// digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses
/// a Modulus-23 check digit instead, to extend the identifier space.
/// </para>
/// <para>
/// Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
/// AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
/// remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus
/// the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
/// letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
/// the HISO 10046 standard, so for that format only the shape is checked.
/// </para>
/// <para>
/// The only ways to make a value are <see cref="Parse(string)"/> and
/// <see cref="TryParse(string?, out AotearoaNationalHealthIndex)"/>, and each validates first, so holding one proves the
/// value is well formed. Equality uses the compact form, so two spellings of the same identifier
/// are equal. A valid value is well formed; it does not prove that the identifier was issued.
/// </para>
/// </remarks>
/// <example>
/// <code>
/// AotearoaNationalHealthIndex.Validate("ZZZ0016"); // null
/// AotearoaNationalHealthIndex.Parse("ZZZ0016").Value; // "ZZZ0016"
/// </code>
/// </example>
public readonly struct AotearoaNationalHealthIndex : IEquatable<AotearoaNationalHealthIndex>, IParsable<AotearoaNationalHealthIndex>
{
    private readonly string? _value;

    private AotearoaNationalHealthIndex(string value)
    {
        _value = value;
    }

    /// <summary>The identifier in its <see cref="Compact"/> form.</summary>
    /// <remarks>The <c>default</c> value, which was never validated, gives an empty string.</remarks>
    public string Value => _value ?? string.Empty;

    /// <summary>
    /// Validates a National Health Index (NHI) Number (New Zealand). The value is first reduced to its
    /// <see cref="Compact"/> form; the rules then run in order and the first one broken is
    /// returned.
    /// </summary>
    /// <remarks>
    /// The errors this identifier can report, in the order they are tried:
    /// <list type="bullet">
    /// <item><description><c>Characters</c>: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.</description></item>
    /// <item><description><c>Length</c>: too few or too many characters once separators are removed.</description></item>
    /// <item><description><c>Structure</c>: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.</description></item>
    /// <item><description><c>Checksum</c>: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.</description></item>
    /// </list>
    /// </remarks>
    /// <param name="value">The identifier as typed or stored, with or without separators.</param>
    /// <returns>
    /// <c>null</c> when every rule passes, otherwise the first rule broken. A passing value is
    /// well formed; it is not proof that the identifier was issued.
    /// </returns>
    /// <exception cref="ArgumentNullException"><paramref name="value"/> is null.</exception>
    public static E? Validate(string value)
    {
        ArgumentNullException.ThrowIfNull(value);
        // Separators are removed first, then the identifier's own rules run on what remains.
        return ValidateCompact(CompactUnchecked(value));
    }

    /// <summary>True when <see cref="Validate"/> accepts the identifier.</summary>
    /// <param name="value">The identifier as typed or stored; null is not valid.</param>
    /// <returns>Whether the identifier is well formed.</returns>
    public static bool IsValid([NotNullWhen(true)] string? value) =>
        value is not null && Validate(value) is null;

    /// <summary>
    /// The identifier with its separators (space, dot, dash, slash) removed; nothing else is
    /// touched.
    /// </summary>
    /// <remarks>
    /// <see cref="Validate"/> calls this first, and <see cref="AotearoaNationalHealthIndex"/> stores its result. It
    /// never fails on a string: validation, not normalization, decides whether a value is
    /// acceptable. Applying it twice gives the same result as applying it once.
    /// </remarks>
    /// <param name="value">The identifier as typed or stored.</param>
    /// <returns>The compact form.</returns>
    /// <exception cref="ArgumentNullException"><paramref name="value"/> is null.</exception>
    public static string Compact(string value)
    {
        ArgumentNullException.ThrowIfNull(value);
        return CompactUnchecked(value);
    }

    /// <summary>
    /// A short lower-case description of a rule, the same text as the Rust crate's
    /// <c>Display</c>. It never carries any part of the input.
    /// </summary>
    /// <param name="error">The rule.</param>
    /// <returns>The fixed description of the rule.</returns>
    public static string Describe(E error) => error switch
    {
        E.Characters => "characters that cannot appear in this identifier",
        E.Length => "the wrong number of characters",
        E.Checksum => "the check digit or check letter does not match",
        E.Date => "an embedded date that is not a real calendar date",
        E.Structure => "a structural rule of the scheme is broken",
        _ => throw new ArgumentOutOfRangeException(nameof(error)),
    };

    /// <summary>Validates the identifier and keeps its <see cref="Compact"/> form.</summary>
    /// <param name="value">The identifier as typed or stored.</param>
    /// <returns>The validated identifier.</returns>
    /// <exception cref="ArgumentNullException"><paramref name="value"/> is null.</exception>
    /// <exception cref="AotearoaNationalHealthIndexException">
    /// The identifier breaks a rule; <see cref="AotearoaNationalHealthIndexException.Error"/> names the first one.
    /// </exception>
    public static AotearoaNationalHealthIndex Parse(string value)
    {
        ArgumentNullException.ThrowIfNull(value);
        string normalized = CompactUnchecked(value);
        if (ValidateCompact(normalized) is { } error)
        {
            throw new AotearoaNationalHealthIndexException(error);
        }
        return new AotearoaNationalHealthIndex(normalized);
    }

    /// <summary>Validates the identifier and, when it passes, keeps its compact form.</summary>
    /// <param name="value">The identifier as typed or stored; null is not valid.</param>
    /// <param name="result">The validated identifier, or <c>default</c> when it is invalid.</param>
    /// <returns>Whether the identifier is well formed.</returns>
    public static bool TryParse([NotNullWhen(true)] string? value, out AotearoaNationalHealthIndex result)
    {
        if (value is not null)
        {
            string normalized = CompactUnchecked(value);
            if (ValidateCompact(normalized) is null)
            {
                result = new AotearoaNationalHealthIndex(normalized);
                return true;
            }
        }
        result = default;
        return false;
    }

    /// <inheritdoc cref="Parse(string)"/>
    /// <param name="s">The identifier as typed or stored.</param>
    /// <param name="provider">Ignored: the rules do not depend on culture.</param>
    static AotearoaNationalHealthIndex IParsable<AotearoaNationalHealthIndex>.Parse(string s, IFormatProvider? provider) => Parse(s);

    /// <inheritdoc cref="TryParse(string?, out AotearoaNationalHealthIndex)"/>
    /// <param name="s">The identifier as typed or stored.</param>
    /// <param name="provider">Ignored: the rules do not depend on culture.</param>
    /// <param name="result">The validated identifier, or <c>default</c> when it is invalid.</param>
    static bool IParsable<AotearoaNationalHealthIndex>.TryParse([NotNullWhen(true)] string? s, IFormatProvider? provider, out AotearoaNationalHealthIndex result) =>
        TryParse(s, out result);

    /// <summary>True when both hold the same compact form.</summary>
    /// <param name="other">The other identifier.</param>
    /// <returns>Whether the two are equal.</returns>
    public bool Equals(AotearoaNationalHealthIndex other) => string.Equals(Value, other.Value, StringComparison.Ordinal);

    /// <inheritdoc/>
    public override bool Equals(object? obj) => obj is AotearoaNationalHealthIndex other && Equals(other);

    /// <inheritdoc/>
    public override int GetHashCode() => StringComparer.Ordinal.GetHashCode(Value);

    /// <summary>The <see cref="Compact"/> form, without separators.</summary>
    /// <returns>The compact form.</returns>
    public override string ToString() => Value;

    /// <summary>True when both hold the same compact form.</summary>
    /// <param name="left">The first identifier.</param>
    /// <param name="right">The second identifier.</param>
    /// <returns>Whether the two are equal.</returns>
    public static bool operator ==(AotearoaNationalHealthIndex left, AotearoaNationalHealthIndex right) => left.Equals(right);

    /// <summary>True when the two hold different compact forms.</summary>
    /// <param name="left">The first identifier.</param>
    /// <param name="right">The second identifier.</param>
    /// <returns>Whether the two differ.</returns>
    public static bool operator !=(AotearoaNationalHealthIndex left, AotearoaNationalHealthIndex right) => !left.Equals(right);

    // -----------------------------------------------------------------------------------------
    // The validator. It receives the compact form and applies the scheme's rules in order,
    // returning the first rule broken, or null when every rule passes. It returns exactly what
    // the Rust crate's validator returns for the same input.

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

    /// <summary>Separators removed; see <see cref="Compact"/>.</summary>
    private static string CompactUnchecked(string value) => StripSeparators(value);

    // -----------------------------------------------------------------------------------------
    // Private helpers. Each identifier package carries its own copy of the helpers it uses, so
    // the packages share no code and have no dependencies.

    /// <summary>The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.</summary>
    private static string StripSeparators(string value)
    {
        var chars = new char[value.Length];
        var n = 0;
        foreach (var c in value)
        {
            if (c is not (' ' or '.' or '-' or '/'))
            {
                chars[n++] = c;
            }
        }
        return new string(chars, 0, n);
    }

    /// <summary>True when <paramref name="s"/> is non-empty and every character is an ASCII digit.</summary>
    private static bool IsDigits(string s)
    {
        if (s.Length == 0)
        {
            return false;
        }
        foreach (var c in s)
        {
            if (c is < '0' or > '9')
            {
                return false;
            }
        }
        return true;
    }

    /// <summary>True when <paramref name="s"/> is non-empty and every character is an ASCII digit or upper-case letter.</summary>
    private static bool IsUpperAlnum(string s)
    {
        if (s.Length == 0)
        {
            return false;
        }
        foreach (var c in s)
        {
            if (c is not ((>= '0' and <= '9') or (>= 'A' and <= 'Z')))
            {
                return false;
            }
        }
        return true;
    }

    /// <summary>The sum of each digit times its weight, over as many digits as both lists have.</summary>
    private static int WeightedSum(int[] digits, int[] weights)
    {
        var sum = 0;
        var n = Math.Min(digits.Length, weights.Length);
        for (var i = 0; i < n; i++)
        {
            sum += digits[i] * weights[i];
        }
        return sum;
    }
}
