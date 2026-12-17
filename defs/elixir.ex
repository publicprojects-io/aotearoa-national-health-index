# ==== aotearoa-national-health-index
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
# TESTS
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
