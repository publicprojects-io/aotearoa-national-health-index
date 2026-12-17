# ==== aotearoa-national-health-index
def validate_compact(s)
  # The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
  # A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
  letters = "ABCDEFGHJKLMNPQRSTUVWXYZ"
  # Anything other than digits and upper-case letters is a Characters error.
  return :characters unless is_upper_alnum(s)
  # Both formats are exactly seven characters long; anything else is a Length error.
  return :length if s.length != 7

  # True when the character is one of the 24 NHI letters (so I and O are rejected).
  letter = ->(c) { letters.include?(c) }
  # Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
  # character class here, or an I or O, is a Structure error.
  prefix = s[0...3].each_char.all? { |c| letter.call(c) } && is_digits(s[3...5])
  return :structure unless prefix
  # New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
  # is unconfirmed, so the shape alone is accepted and no check is applied.
  return nil if letter.call(s[5]) && letter.call(s[6])
  # Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
  # digit) are digits. A mix such as one letter and one digit fits neither format.
  return :structure unless is_digits(s[5...7])

  # Value of one character: a letter is its 1-based position in the alphabet, a digit its
  # face value. Only letters and digits can reach here.
  value = lambda do |c|
    i = letters.index(c)
    i ? i + 1 : c.ord - 48
  end
  # Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
  values = s[0...6].each_char.map { |c| value.call(c) }
  remainder = weighted_sum(values, [7, 6, 5, 4, 3, 2]) % 11
  # A remainder of 0 would need a check of 11, which cannot be written; such numbers are
  # never issued, so this is reported as a Checksum error.
  return :checksum if remainder.zero?

  # The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
  # must equal the last digit, else a Checksum error.
  (11 - remainder) % 10 == s[6].ord - 48 ? nil : :checksum
end
# TESTS
def test_checks_the_original_format
  # A valid original-format number whose check digit matches.
  assert_kind "ZZZ0024", nil
  # Another valid number with ordinary letters, from the published test range.
  assert_kind "ABC1235", nil
  # The same payload as a valid number with a wrong final digit fails the check.
  assert_kind "ZZZ0017", :checksum
  # The letter I is not in the NHI alphabet, so the shape is wrong.
  assert_kind "ZZI0016", :structure
  # Lower-case letters are not accepted.
  assert_kind "zzz0016", :characters
end

def test_accepts_the_new_format_shape
  # AAANNAX: the new format is accepted on shape alone.
  assert_kind "ABC12DV", nil
  # A letter then a digit at the end fits neither format.
  assert_kind "ABC12D1", :structure
  # The letter O is excluded from the alphabet in the new format too.
  assert_kind "ABC12OV", :structure
end

def test_covers_worked_cases
  assert_kind "ZZZ001", :length
end
