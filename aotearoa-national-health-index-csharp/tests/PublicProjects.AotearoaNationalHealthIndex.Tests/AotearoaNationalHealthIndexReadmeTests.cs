// The README's code examples, run as tests so that the README cannot drift from the code.
// Generated from the same snippets as the README.
using System.Linq;
using Xunit;

namespace PublicProjects.Tests;

public class AotearoaNationalHealthIndexReadmeTests
{
    /// <summary>README: 1. Validate what the user typed</summary>
    [Fact]
    public void Tutorial1()
    {
        var typed = "ZZZ0016";
        if (AotearoaNationalHealthIndex.Validate(typed) is null)
        {
            // Accept the value.
        }
        Assert.True(AotearoaNationalHealthIndex.IsValid(typed));
    }

    /// <summary>README: 2. Tell the user what is wrong</summary>
    [Fact]
    public void Tutorial2()
    {
        static string Message(AotearoaNationalHealthIndexError error) => error switch
        {
                AotearoaNationalHealthIndexError.Characters => "This number contains characters that are not allowed.",
                AotearoaNationalHealthIndexError.Length => "This number has the wrong number of characters.",
                AotearoaNationalHealthIndexError.Checksum => "This number looks mistyped: its check digit does not match.",
                AotearoaNationalHealthIndexError.Date => "The date of birth in this number is not a real date.",
                AotearoaNationalHealthIndexError.Structure => "This number does not follow the issuing rules.",
            _ => "This number is not valid.",
        };

        var error = AotearoaNationalHealthIndex.Validate("\u00a7ZZ0016");
        Assert.Equal("This number contains characters that are not allowed.", error is { } e ? Message(e) : "");
    }

    /// <summary>README: 3. Keep the validated value</summary>
    [Fact]
    public void Tutorial3()
    {
        static string Record(AotearoaNationalHealthIndex id) => $"stored {id.Value.Length} characters";

        var id = AotearoaNationalHealthIndex.Parse("ZZZ0016");
        Assert.Equal("ZZZ0016", id.Value);
        Assert.Equal("stored 7 characters", Record(id));
    }

    /// <summary>README: 4. Normalize before storing</summary>
    [Fact]
    public void Tutorial4()
    {
        Assert.Equal("ZZZ0016", AotearoaNationalHealthIndex.Compact("ZZZ0016"));
    }

    /// <summary>README: 5. Check many values at once</summary>
    [Fact]
    public void Tutorial5()
    {
        string[] inputs = ["ZZZ0016", "\u00a7ZZ0016", ""];
        var accepted = inputs.Where(AotearoaNationalHealthIndex.IsValid).ToArray();
        Assert.Equal(new[] { "ZZZ0016" }, accepted);

        var problems = inputs.Select(AotearoaNationalHealthIndex.Validate).Where(error => error is not null).ToArray();
        Assert.Equal(2, problems.Length);
    }

    /// <summary>README: 6. Catch an invalid value</summary>
    [Fact]
    public void Tutorial6()
    {
        var thrown = Assert.Throws<AotearoaNationalHealthIndexException>(() => AotearoaNationalHealthIndex.Parse("\u00a7ZZ0016"));
        Assert.Equal(AotearoaNationalHealthIndexError.Characters, thrown.Error);
        Assert.False(AotearoaNationalHealthIndex.TryParse("\u00a7ZZ0016", out _));
    }
}
