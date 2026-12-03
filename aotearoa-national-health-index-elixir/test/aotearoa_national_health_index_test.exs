defmodule PublicProjects.AotearoaNationalHealthIndexTest do
  use ExUnit.Case, async: true

  import PublicProjects.AotearoaNationalHealthIndex
  alias PublicProjects.AotearoaNationalHealthIndex

  doctest AotearoaNationalHealthIndex

  # The README's examples, run as doctests so that the README cannot drift from the code.
  doctest_file(Path.expand("../README.md", __DIR__))

  # Every worked example in spec/index.md, with its documented result.
  @worked [
    {"ZZZ0016", :ok},
    {"ZZZ0024", :ok},
    {"ABC1235", :ok},
    {"ZZZ0017", :checksum},
    {"ZZI0016", :structure},
    {"zzz0016", :characters},
    {"ABC12DV", :ok},
    {"ABC12D1", :structure},
    {"ABC12OV", :structure},
    {"ZZZ001", :length},
    {"§ZZ0016", :characters}
  ]

  # Asserts the result of validate/1 for one value; :ok means valid, otherwise the kind.
  defp expect(value, :ok), do: assert(validate(value) == :ok)
  defp expect(value, kind), do: assert(validate(value) == {:error, kind})

  test "example is valid and every constructor agrees" do
    expect("ZZZ0016", :ok)
    assert valid?("ZZZ0016")
    assert {:ok, id} = parse("ZZZ0016")
    assert to_string(id) == compact("ZZZ0016")
    assert to_string(id) == "ZZZ0016"
    assert "#{id}" == "ZZZ0016"
    assert parse(compact("ZZZ0016")) == {:ok, id}
    assert parse!("ZZZ0016") == id
  end

  test "worked examples" do
    for {value, want} <- @worked do
      expect(value, want)
      assert valid?(value) == (want == :ok)

      case want do
        :ok -> assert parse(value) == {:ok, %AotearoaNationalHealthIndex{value: compact(value)}}
        kind -> assert parse(value) == {:error, kind}
      end
    end
  end

  test "compact is idempotent" do
    for {value, want} <- @worked do
      once = compact(value)
      assert compact(once) == once
      expect(once, want)
    end
  end

  test "validation is total" do
    chars = String.codepoints("ZZZ0016")

    for i <- 0..(length(chars) - 1), r <- ["é", "€", "𝟘", <<0>>, "a", "Z", "-", " "] do
      value = chars |> List.replace_at(i, r) |> Enum.join()
      assert validate(value) == :ok or match?({:error, _}, validate(value))
      assert is_binary(compact(value))
    end

    for i <- 0..(length(chars) - 2)//1, r <- ["é", "ß", "Ñ", "𝟘"] do
      value = Enum.join(Enum.take(chars, i)) <> r <> Enum.join(Enum.drop(chars, i + 2))
      assert validate(value) == :ok or match?({:error, _}, validate(value))
    end

    for n <- 0..39, c <- ["0", "9", "A", "é", "€", "§"] do
      value = String.duplicate(c, n)
      assert validate(value) == :ok or match?({:error, _}, validate(value))
    end

    # An invalid UTF-8 binary is a binary too.
    assert match?({:error, _}, validate(<<0xFF, 0xFE>>))
  end

  test "a non-binary argument is a FunctionClauseError" do
    assert_raise FunctionClauseError, fn ->
      apply(AotearoaNationalHealthIndex, :validate, [nil])
    end

    assert_raise FunctionClauseError, fn ->
      apply(AotearoaNationalHealthIndex, :compact, [123])
    end
  end

  test "errors name the rule and never echo the input" do
    assert validate("§ZZ0016") == {:error, :characters}
    error = assert_raise AotearoaNationalHealthIndex.Error, fn -> parse!("§ZZ0016") end
    assert error.kind == :characters
    assert Exception.message(error) == "characters that cannot appear in this identifier"
    refute String.contains?(Exception.message(error), "§")
    assert describe(:checksum) == "the check digit or check letter does not match"

    for kind <- [:characters, :length, :checksum, :date, :structure] do
      assert is_binary(describe(kind))
    end
  end

  # Scheme-specific cases, ported from the Rust crate's tests.

  test "checks the original format" do
    # A valid original-format number whose check digit matches.
    expect("ZZZ0024", :ok)
    # Another valid number with ordinary letters, from the published test range.
    expect("ABC1235", :ok)
    # The same payload as a valid number with a wrong final digit fails the check.
    expect("ZZZ0017", :checksum)
    # The letter I is not in the NHI alphabet, so the shape is wrong.
    expect("ZZI0016", :structure)
    # Lower-case letters are not accepted.
    expect("zzz0016", :characters)
  end

  test "accepts the new format shape" do
    # AAANNAX: the new format is accepted on shape alone.
    expect("ABC12DV", :ok)
    # A letter then a digit at the end fits neither format.
    expect("ABC12D1", :structure)
    # The letter O is excluded from the alphabet in the new format too.
    expect("ABC12OV", :structure)
  end

  test "covers worked cases" do
    expect("ZZZ001", :length)
  end
end
