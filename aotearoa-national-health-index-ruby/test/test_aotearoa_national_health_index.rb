# frozen_string_literal: true

# Tests for PublicProjects::AotearoaNationalHealthIndex: the contract in spec/index.md, the worked examples, and the scheme's own
# cases.

require "minitest/autorun"
require "publicprojects/aotearoa_national_health_index"

class TestAotearoaNationalHealthIndex < Minitest::Test
  ID = PublicProjects::AotearoaNationalHealthIndex

  # Every worked example in spec/index.md, with its documented result (nil when valid).
  WORKED = [
    ["ZZZ0016", nil],
    ["ZZZ0024", nil],
    ["ABC1235", nil],
    ["ZZZ0017", :checksum],
    ["ZZI0016", :structure],
    ["zzz0016", :characters],
    ["ABC12DV", nil],
    ["ABC12D1", :structure],
    ["ABC12OV", :structure],
    ["ZZZ001", :length],
    ["\u{a7}ZZ0016", :characters]
  ].freeze

  # Assert the result of validate for one value; nil means valid.
  def assert_kind(value, expected)
    if expected.nil?
      assert_nil ID.validate(value), value
    else
      assert_equal expected, ID.validate(value), value
    end
  end

  def test_example_is_valid_and_every_constructor_agrees
    assert_kind "ZZZ0016", nil
    assert ID.valid?("ZZZ0016")
    number = ID::Identifier.parse("ZZZ0016")
    assert_equal "ZZZ0016", number.value
    assert_equal ID.compact("ZZZ0016"), number.value
    assert_equal number.value, number.to_s
    assert_equal number, ID::Identifier.new("ZZZ0016")
    assert_equal number, ID::Identifier.try_parse("ZZZ0016")
    assert_equal number.hash, ID::Identifier.parse(ID.compact("ZZZ0016")).hash
    assert number.eql?(ID::Identifier.parse("ZZZ0016"))
    assert_equal 0, number <=> ID::Identifier.parse("ZZZ0016")
    assert_nil number <=> number.value
    refute_equal number, number.value
    assert_equal 1, [number, ID::Identifier.parse("ZZZ0016")].uniq.length
    assert_equal({ number => 1 }, { ID::Identifier.parse("ZZZ0016") => 1 })
    assert_includes number.inspect, number.value
    assert_equal Encoding::UTF_8, number.value.encoding
  end

  def test_values_are_frozen
    number = ID::Identifier.parse("ZZZ0016")
    assert_predicate number, :frozen?
    assert_predicate number.value, :frozen?
    refute_respond_to number, :value=
    assert_raises(FrozenError) { number.instance_variable_set(:@value, "0") }
    assert_equal number, Marshal.load(Marshal.dump(number))
    error = Marshal.load(Marshal.dump(ID::Error.new(:checksum)))
    assert_equal :checksum, error.kind
    raw = String.new("ZZZ0016", encoding: Encoding::UTF_8)
    assert_equal number, ID::Identifier.parse(raw)
    assert_equal number, ID::Identifier.new(raw)
    assert_equal number, ID::Identifier.try_parse(raw)
    refute_predicate raw, :frozen?
    compacted = ID.compact(raw)
    refute_same raw, compacted
    refute_predicate compacted, :frozen?
  end

  def test_worked_examples
    WORKED.each do |value, expected|
      assert_kind value, expected
      assert_equal expected.nil?, ID.valid?(value), value
      if expected.nil?
        assert_equal ID.compact(value), ID::Identifier.parse(value).value
      else
        error = assert_raises(ID::Error) { ID::Identifier.parse(value) }
        assert_equal expected, error.kind
        assert_nil ID::Identifier.try_parse(value)
      end
    end
  end

  def test_compact_is_idempotent
    WORKED.each do |value, expected|
      once = ID.compact(value)
      assert_equal once, ID.compact(once), value
      assert_kind once, expected
    end
  end

  def test_validation_is_total
    allowed = [nil, *ID::KINDS]
    chars = "ZZZ0016".chars
    chars.each_index do |i|
      ["\u00e9", "\u20ac", "\u{1d7d8}", "\u0000", "a", "Z", "-", " "].each do |replacement|
        value = (chars[0...i] + [replacement] + chars[(i + 1)..]).join
        assert_includes allowed, ID.validate(value)
        assert_kind_of String, ID.compact(value)
      end
    end
    (chars.length - 1).times do |i|
      ["\u00e9", "\u00df", "\u00d1", "\u{1d7d8}"].each do |replacement|
        value = (chars[0...i] + [replacement] + chars[(i + 2)..]).join
        assert_includes allowed, ID.validate(value)
      end
    end
    40.times do |n|
      ["0", "9", "A", "\u00e9", "\u20ac", "\u00a7"].each do |c|
        assert_includes allowed, ID.validate(c * n)
      end
    end
  end

  def test_any_encoding_is_read_as_utf8_and_never_raises
    allowed = [nil, *ID::KINDS]
    samples = [
      "\xFF\xFE".b,
      String.new("\xC3", encoding: Encoding::UTF_8),
      String.new("ZZZ0016".b + "\xE2\x82", encoding: Encoding::UTF_8),
      "ZZZ0016".encode(Encoding::UTF_16LE),
      "ZZZ0016".encode(Encoding::ISO_8859_1, undef: :replace),
      String.new("ZZZ0016", encoding: Encoding::UTF_7),
      "ZZZ0016".b,
      String.new("\x80", encoding: Encoding::US_ASCII)
    ]
    samples.each do |value|
      assert_includes allowed, ID.validate(value)
      assert_equal Encoding::UTF_8, ID.compact(value).encoding
      assert_predicate ID.compact(value), :valid_encoding?
    end
    assert_kind "ZZZ0016".encode(Encoding::UTF_16LE), nil
    assert_kind "ZZZ0016".b, nil
  end

  def test_non_strings_are_programming_errors
    [nil, 9_434_765_919, :symbol, ["list"], Object.new].each do |wrong|
      assert_raises(TypeError) { ID.validate(wrong) }
      assert_raises(TypeError) { ID.valid?(wrong) }
      assert_raises(TypeError) { ID.compact(wrong) }
      assert_raises(TypeError) { ID::Identifier.parse(wrong) }
      assert_raises(TypeError) { ID::Identifier.try_parse(wrong) }
    end
  end

  def test_errors_name_the_rule_and_never_echo_the_input
    assert_kind "\u{a7}ZZ0016", :characters
    error = assert_raises(ID::Error) { ID::Identifier.parse("\u{a7}ZZ0016") }
    assert_equal :characters, error.kind
    assert_equal ID.describe(:characters), error.message
    refute_includes error.message, "\u00a7"
    refute_includes error.inspect, "\u00a7"
    assert_kind_of ArgumentError, error
    assert_equal "the check digit or check letter does not match", ID.describe(:checksum)
    assert_equal %i[characters length checksum date structure], ID::KINDS
    assert_predicate ID::KINDS, :frozen?
    assert_raises(ArgumentError) { ID.describe(:other) }
    assert_raises(ArgumentError) { ID::Error.new(:other) }
  end

  # Scheme-specific cases, ported from the Rust crate's tests.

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
end
