defmodule PublicProjects.AotearoaNationalHealthIndex do
  @moduledoc ~S"""
  Validates the National Health Index (NHI) Number of New Zealand (National Health Index (NHI)
  Number).

  Seven-character identifier (three letters, four digits) assigned to every person who uses health
  or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check
  digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses
  a Modulus-23 check digit instead, to extend the identifier space.

  Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
  AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
  remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus
  the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
  letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
  the HISO 10046 standard, so for that format only the shape is checked.

  The rules are tried in order and the first one broken is reported:

  * `:characters`: a character outside the identifier's alphabet, such as a letter where only
    digits belong, a lower-case letter, or a symbol.
  * `:length`: too few or too many characters once separators are removed.
  * `:structure`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block,
    a region code that does not exist, or a serial that is never issued.
  * `:checksum`: the check digit or check letter does not match the rest of the number, which
    usually means a typing mistake.

  Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
  that passes is well formed; it does not prove that the identifier was issued.

  ## Examples

      iex> PublicProjects.AotearoaNationalHealthIndex.validate("ZZZ0016")
      :ok
      iex> PublicProjects.AotearoaNationalHealthIndex.validate("§ZZ0016")
      {:error, :characters}
      iex> PublicProjects.AotearoaNationalHealthIndex.compact("ZZZ0016")
      "ZZZ0016"

  This module is the Elixir twin of the Rust crate `aotearoa-national-health-index`: same rules,
  same error kinds, same worked examples. The contract is in `spec/index.md`.
  """

  @enforce_keys [:value]
  defstruct [:value]

  @typedoc """
  A National Health Index (NHI) Number (New Zealand) that has passed `validate/1`, held in its
  compact form. Make one with `parse/1` or `parse!/1`; two spellings of one identifier give equal
  structs.
  """
  @type t :: %__MODULE__{value: String.t()}

  @typedoc """
  Why an identifier failed validation: which rule it broke. The kinds are the same in every
  identifier package of this family, and match the Rust crates' `Error` variants:

  * `:characters`: Characters that cannot appear in this identifier. For this identifier: a
    character outside the identifier's alphabet, such as a letter where only digits belong, a
    lower-case letter, or a symbol.
  * `:length`: The wrong number of characters. For this identifier: too few or too many characters
    once separators are removed.
  * `:checksum`: The check digit or check letter does not match. For this identifier: the check
    digit or check letter does not match the rest of the number, which usually means a typing
    mistake.
  * `:date`: An embedded date of birth that is not a real calendar date. Never reported by this
    identifier; it exists so that every identifier package has the same error kinds.
  * `:structure`: Another structural rule of the scheme (an unassigned prefix, a reserved block,
    an impossible serial). For this identifier: a rule of the scheme is broken, such as an
    unassigned prefix, a reserved block, a region code that does not exist, or a serial that is
    never issued.
  """
  @type kind :: :characters | :length | :checksum | :date | :structure

  defmodule Error do
    @moduledoc """
    Raised by `PublicProjects.AotearoaNationalHealthIndex.parse!/1` when a value fails validation.
    The `:kind` field is the rule broken; the message is
    `PublicProjects.AotearoaNationalHealthIndex.describe(kind)` and never contains any part of the
    input, so it is safe to log.
    """
    defexception [:kind]

    @type t :: %__MODULE__{kind: PublicProjects.AotearoaNationalHealthIndex.kind()}

    @impl true
    def message(%__MODULE__{kind: kind}),
      do: PublicProjects.AotearoaNationalHealthIndex.describe(kind)
  end

  @doc ~S"""
  Validates a National Health Index (NHI) Number (New Zealand). The value is first reduced to its
  compact form; the rules then run in order and the first one broken is returned as `{:error,
  kind}`. Returns `:ok` when every rule passes. A passing value is well formed; it is not proof
  that the identifier was issued.

  ## Examples

      iex> PublicProjects.AotearoaNationalHealthIndex.validate("ZZZ0016")
      :ok
      iex> PublicProjects.AotearoaNationalHealthIndex.validate("§ZZ0016")
      {:error, :characters}
  """
  @spec validate(String.t()) :: :ok | {:error, kind()}
  def validate(value) when is_binary(value) do
    # Separators are removed first, then the identifier's own rules run on what remains.
    validate_compact(compact_unchecked(value))
  end

  @doc ~S"""
  Returns `true` when `validate/1` accepts the identifier.

  ## Examples

      iex> PublicProjects.AotearoaNationalHealthIndex.valid?("ZZZ0016")
      true
      iex> PublicProjects.AotearoaNationalHealthIndex.valid?("")
      false
  """
  @spec valid?(String.t()) :: boolean()
  def valid?(value) when is_binary(value), do: validate(value) == :ok

  @doc ~S"""
  Returns the form that is validated and stored. The identifier with its separators (space, dot,
  dash, slash) removed; nothing else is touched. It never fails: validation, not normalization,
  decides whether a value is acceptable. Applying it twice gives the same result as applying it
  once.

  ## Examples

      iex> PublicProjects.AotearoaNationalHealthIndex.compact("ZZZ0016")
      "ZZZ0016"
  """
  @spec compact(String.t()) :: String.t()
  def compact(value) when is_binary(value), do: compact_unchecked(value)

  @doc ~S"""
  Returns the fixed, lower-case description of an error kind, the same text as the Rust crate's
  `Display`. It never contains any part of the input.

  ## Examples

      iex> PublicProjects.AotearoaNationalHealthIndex.describe(:checksum)
      "the check digit or check letter does not match"
  """
  @spec describe(kind()) :: String.t()
  def describe(:characters), do: "characters that cannot appear in this identifier"

  def describe(:length), do: "the wrong number of characters"

  def describe(:checksum), do: "the check digit or check letter does not match"

  def describe(:date), do: "an embedded date that is not a real calendar date"

  def describe(:structure), do: "a structural rule of the scheme is broken"

  @doc ~S"""
  Validates the identifier and keeps its compact form in a `PublicProjects.AotearoaNationalHealthIndex` struct.

  ## Examples

      iex> PublicProjects.AotearoaNationalHealthIndex.parse("ZZZ0016")
      {:ok, %PublicProjects.AotearoaNationalHealthIndex{value: "ZZZ0016"}}
      iex> PublicProjects.AotearoaNationalHealthIndex.parse("§ZZ0016")
      {:error, :characters}
  """
  @spec parse(String.t()) :: {:ok, t()} | {:error, kind()}
  def parse(value) when is_binary(value) do
    case validate(value) do
      :ok -> {:ok, %__MODULE__{value: compact_unchecked(value)}}
      {:error, kind} -> {:error, kind}
    end
  end

  @doc ~S"""
  Like `parse/1`, but returns the struct itself and raises `PublicProjects.AotearoaNationalHealthIndex.Error` when the value
  is not valid.

  ## Examples

      iex> to_string(PublicProjects.AotearoaNationalHealthIndex.parse!("ZZZ0016"))
      "ZZZ0016"
      iex> PublicProjects.AotearoaNationalHealthIndex.parse!("§ZZ0016")
      ** (PublicProjects.AotearoaNationalHealthIndex.Error) characters that cannot appear in this identifier
  """
  @spec parse!(String.t()) :: t()
  def parse!(value) when is_binary(value) do
    case parse(value) do
      {:ok, id} -> id
      {:error, kind} -> raise Error, kind: kind
    end
  end

  defimpl String.Chars do
    def to_string(%{value: value}), do: value
  end

  # -------------------------------------------------------------------------------------------
  # The validator. It receives the compact form and applies the scheme's rules in order,
  # returning the first rule broken as {:error, kind}, or :ok when every rule passes. It
  # returns exactly what the Rust crate's validator returns for the same input.

  defp validate_compact(s) do
    # The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
    # A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
    letters = ~c"ABCDEFGHJKLMNPQRSTUVWXYZ"
    # True when the byte is one of the 24 NHI letters (so I and O are rejected).
    letter = fn c -> c in letters end

    cond do
      # Anything other than digits and upper-case letters is a Characters error.
      not is_upper_alnum(s) ->
        {:error, :characters}

      # Both formats are exactly seven characters long; anything else is a Length error.
      byte_size(s) != 7 ->
        {:error, :length}

      # Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
      # character class here, or an I or O, is a Structure error.
      not (Enum.all?(:binary.bin_to_list(binary_part(s, 0, 3)), letter) and
               is_digits(binary_part(s, 3, 2))) ->
        {:error, :structure}

      # New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
      # is unconfirmed, so the shape alone is accepted and no check is applied.
      letter.(:binary.at(s, 5)) and letter.(:binary.at(s, 6)) ->
        :ok

      # Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
      # digit) are digits. A mix such as one letter and one digit fits neither format.
      not is_digits(binary_part(s, 5, 2)) ->
        {:error, :structure}

      true ->
        # Value of one character: a letter is its 1-based position in LETTERS, a digit its face
        # value. Only letters and digits can reach here, so the fallback 0 is never used.
        value = fn c ->
          case Enum.find_index(letters, &(&1 == c)) do
            nil -> c - ?0
            i -> i + 1
          end
        end

        # Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
        values = for <<c <- binary_part(s, 0, 6)>>, do: value.(c)
        remainder = rem(weighted_sum(values, [7, 6, 5, 4, 3, 2]), 11)

        cond do
          # A remainder of 0 would need a check of 11, which cannot be written; such numbers are
          # never issued, so this is reported as a Checksum error.
          remainder == 0 -> {:error, :checksum}
          # The check digit is 11 minus the remainder, with 10 written as 0 (hence the rem by 10);
          # it must equal the last digit, else a Checksum error.
          rem(11 - remainder, 10) == :binary.at(s, 6) - ?0 -> :ok
          true -> {:error, :checksum}
        end
    end
  end

  # Removes separators; see compact/1.
  defp compact_unchecked(value) do
    strip_separators(value)
  end

  # -------------------------------------------------------------------------------------------
  # Private helpers. Each identifier package carries its own copy of the helpers it uses, so
  # the packages share no code and have no dependencies.

  # The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
  # The separators are ASCII, so working on bytes leaves every multi-byte character intact.
  defp strip_separators(value) do
    for <<b <- value>>, b not in [?\s, ?., ?-, ?/], into: "", do: <<b>>
  end

  # True when `s` is non-empty and every byte is an ASCII digit.
  defp is_digits(s) do
    s != "" and Enum.all?(:binary.bin_to_list(s), &(&1 in ?0..?9))
  end

  # True when `s` is non-empty and every byte is an ASCII digit or upper-case letter.
  defp is_upper_alnum(s) do
    s != "" and Enum.all?(:binary.bin_to_list(s), &(&1 in ?0..?9 or &1 in ?A..?Z))
  end

  # The sum of each digit times its weight, over as many digits as there are weights.
  defp weighted_sum(digits, weights) do
    digits |> Enum.zip(weights) |> Enum.map(fn {d, w} -> d * w end) |> Enum.sum()
  end
end
