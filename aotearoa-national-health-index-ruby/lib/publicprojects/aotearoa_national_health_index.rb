# frozen_string_literal: true

require_relative "aotearoa_national_health_index/version"

# The Public Projects family of national-identifier validators. Each gem of the family defines
# one module inside this namespace, so any number of them can be loaded together.
module PublicProjects
  # Validate the National Health Index (NHI) Number of New Zealand (National Health Index (NHI)
  # Number).
  #
  # Seven-character identifier (three letters, four digits) assigned to every person who uses health
  # or disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check
  # digit over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses
  # a Modulus-23 check digit instead, to extend the identifier space.
  #
  # Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
  # AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
  # remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus
  # the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
  # letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
  # the HISO 10046 standard, so for that format only the shape is checked.
  #
  # The rules are tried in order and the first one broken is reported:
  #
  # - +:characters+: a character outside the identifier's alphabet, such as a letter where only
  #   digits belong, a lower-case letter, or a symbol.
  # - +:length+: too few or too many characters once separators are removed.
  # - +:structure+: a rule of the scheme is broken, such as an unassigned prefix, a reserved
  #   block, a region code that does not exist, or a serial that is never issued.
  # - +:checksum+: the check digit or check letter does not match the rest of the number, which
  #   usually means a typing mistake.
  #
  # Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
  # that passes is well formed; it does not prove that the identifier was issued.
  #
  # Input is read as UTF-8. A String in another encoding is converted first, and bytes that are
  # not valid in their encoding never raise: they are read as U+FFFD, which no scheme accepts.
  #
  # @example
  #   require "publicprojects/aotearoa_national_health_index"
  #
  #   PublicProjects::AotearoaNationalHealthIndex.validate("ZZZ0016") # => nil
  #   number = PublicProjects::AotearoaNationalHealthIndex::Identifier.parse("ZZZ0016")
  #   number.value # => "ZZZ0016"
  #
  # This gem is the Ruby twin of the Rust crate aotearoa-national-health-index: same rules, same
  # error kinds, same worked examples. The contract is in spec/index.md.
  module AotearoaNationalHealthIndex
    # The error kinds, in the order of the Rust crate's +Error+ variants. They are the same in
    # every gem of this family; a kind carries no part of the rejected input, so it is safe to
    # log.
    #
    # - +:characters+: Characters that cannot appear in this identifier. For this identifier: a
    #   character outside the identifier's alphabet, such as a letter where only digits belong, a
    #   lower-case letter, or a symbol.
    # - +:length+: The wrong number of characters. For this identifier: too few or too many
    #   characters once separators are removed.
    # - +:checksum+: The check digit or check letter does not match. For this identifier: the
    #   check digit or check letter does not match the rest of the number, which usually means a
    #   typing mistake.
    # - +:date+: An embedded date of birth that is not a real calendar date. Never reported by
    #   this identifier; it exists so that every identifier package has the same error kinds.
    # - +:structure+: Another structural rule of the scheme (an unassigned prefix, a reserved
    #   block, an impossible serial). For this identifier: a rule of the scheme is broken, such as
    #   an unassigned prefix, a reserved block, a region code that does not exist, or a serial that
    #   is never issued.
    KINDS = %i[characters length checksum date structure].freeze

    # A short lower-case description of each error kind, the same text as the Rust crate's
    # +Display+. It never contains any part of the input.
    DESCRIPTIONS = {
      characters: "characters that cannot appear in this identifier",
      length: "the wrong number of characters",
      checksum: "the check digit or check letter does not match",
      date: "an embedded date that is not a real calendar date",
      structure: "a structural rule of the scheme is broken"
    }.freeze
    private_constant :DESCRIPTIONS

    # Raised by Identifier.parse for a value that AotearoaNationalHealthIndex.validate rejects.
    #
    # Its {#kind} names the rule broken and its message is that kind's description (see
    # {AotearoaNationalHealthIndex.describe}); neither contains any part of the input, so it is safe
    # to log.
    class Error < ArgumentError
      # @return [Symbol] the rule the value broke, one of {KINDS}.
      attr_reader :kind

      # @param kind [Symbol] one of {KINDS}.
      # @raise [ArgumentError] if +kind+ is not one of {KINDS}.
      def initialize(kind)
        @kind = kind
        super(AotearoaNationalHealthIndex.describe(kind))
      end
    end

    # A National Health Index (NHI) Number (New Zealand) that has passed
    # AotearoaNationalHealthIndex.validate, held in its compact form.
    #
    # Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
    # AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
    # remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus
    # the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a
    # check letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed
    # against the HISO 10046 standard, so for that format only the shape is checked.
    #
    # Constructing one validates first (+new+ and {.parse} raise {Error}; {.try_parse} returns
    # nil), so holding one proves the value is well formed. Instances are frozen. Equality,
    # hashing and ordering use the compact form, so two spellings of the same identifier are
    # equal.
    class Identifier
      include Comparable

      # @return [String] the identifier in its compact form.
      attr_reader :value

      # Validate the identifier and keep its compact form.
      #
      # @param value [String]
      # @return [Identifier]
      # @raise [Error] naming the first rule broken.
      # @raise [TypeError] if +value+ is not a String.
      def self.parse(value)
        new(value)
      end

      # Like {.parse}, but return nil instead of raising for an invalid value.
      #
      # @param value [String]
      # @return [Identifier, nil]
      # @raise [TypeError] if +value+ is not a String.
      def self.try_parse(value)
        AotearoaNationalHealthIndex.valid?(value) ? new(value) : nil
      end

      # Validate +value+ and keep its compact form.
      #
      # @param value [String]
      # @raise [Error] naming the first rule broken.
      # @raise [TypeError] if +value+ is not a String.
      def initialize(value)
        kind = AotearoaNationalHealthIndex.validate(value)
        raise Error, kind if kind

        @value = AotearoaNationalHealthIndex.compact(value).freeze
        freeze
      end

      # @return [String] the compact form, without separators.
      def to_s
        @value
      end

      # @return [String]
      def inspect
        "#<#{self.class.name} #{@value.inspect}>"
      end

      # Orders by the compact form.
      #
      # @param other [Object]
      # @return [Integer, nil] nil when +other+ is not an Identifier.
      def <=>(other)
        other.is_a?(Identifier) ? @value <=> other.value : nil
      end

      # True when both hold the same compact form.
      #
      # @param other [Object]
      # @return [Boolean]
      def ==(other)
        other.is_a?(Identifier) && @value == other.value
      end
      alias eql? ==

      # @return [Integer] a hash of the compact form.
      def hash
        [Identifier, @value].hash
      end
    end

    class << self
      # Validate a National Health Index (NHI) Number (New Zealand). The value is first reduced to
      # its compact form; the rules then run in order and the first one broken is returned.
      #
      # A passing value is well formed; it is not proof that the identifier was issued.
      #
      # @param value [String]
      # @return [Symbol, nil] nil when every rule passes, otherwise the first rule broken, one of
      #   {KINDS}.
      # @raise [TypeError] if +value+ is not a String.
      def validate(value)
        # Separators are removed first, then the identifier's own rules run on what remains.
        validate_compact(compact_unchecked(utf8(value)))
      end

      # True when {.validate} accepts the identifier.
      #
      # @param value [String]
      # @return [Boolean]
      # @raise [TypeError] if +value+ is not a String.
      def valid?(value)
        validate(value).nil?
      end

      # The identifier with its separators (space, dot, dash, slash) removed; nothing else is
      # touched.
      #
      # .validate calls this first, and Identifier stores its result. It never fails on a String:
      # validation, not normalization, decides whether a value is acceptable. Applying it twice
      # gives the same result as applying it once. The result is a UTF-8 String.
      #
      # @param value [String]
      # @return [String]
      # @raise [TypeError] if +value+ is not a String.
      def compact(value)
        compact_unchecked(utf8(value)).dup
      end

      # A short lower-case description of an error kind, the same text as the Rust crate's
      # +Display+. It never contains any part of the input.
      #
      # @param kind [Symbol] one of {KINDS}.
      # @return [String]
      # @raise [ArgumentError] if +kind+ is not one of {KINDS}.
      def describe(kind)
        DESCRIPTIONS.fetch(kind) { raise ArgumentError, "unknown error kind" }
      end

      private

      # The value as a valid UTF-8 String. A String in another encoding is converted; bytes that
      # are not valid in their encoding become U+FFFD. Raises TypeError, without echoing the
      # value, for anything that is not a String.
      #
      # @param value [String]
      # @return [String]
      def utf8(value)
        raise TypeError, "expected String, got #{value.class}" unless value.is_a?(String)

        s =
          if value.encoding == Encoding::UTF_8
            value
          elsif value.encoding == Encoding::BINARY || value.encoding == Encoding::US_ASCII
            value.dup.force_encoding(Encoding::UTF_8)
          else
            begin
              value.encode(Encoding::UTF_8, invalid: :replace, undef: :replace)
            rescue EncodingError
              value.dup.force_encoding(Encoding::UTF_8)
            end
          end
        s.valid_encoding? ? s : s.scrub
      end

      # -----------------------------------------------------------------------------------------
      # The validator. It receives the compact form and applies the scheme's rules in order,
      # returning the first rule broken, or nil when every rule passes. It returns exactly what
      # the Rust crate's validator returns for the same input.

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

      # Separators removed; see compact.
      #
      # @param value [String]
      # @return [String]
      def compact_unchecked(value)
        strip_separators(value)
      end

      # -----------------------------------------------------------------------------------------
      # Private helpers. Each identifier gem carries its own copy of the helpers it uses, so the
      # gems share no code and have no dependencies.

      # The identifier with its separators (space, dot, dash, slash) removed; nothing else is
      # touched.
      #
      # @param value [String]
      # @return [String]
      def strip_separators(value)
        value.delete(" ./-")
      end

      # True when +s+ is non-empty and every character is an ASCII digit.
      #
      # @param s [String]
      # @return [Boolean]
      def is_digits(s)
        s.match?(/\A[0-9]+\z/)
      end

      # True when +s+ is non-empty and every character is an ASCII digit or upper-case letter.
      #
      # @param s [String]
      # @return [Boolean]
      def is_upper_alnum(s)
        s.match?(/\A[0-9A-Z]+\z/)
      end

      # The sum of each digit times its weight, over as many digits as both lists have.
      #
      # @param digits [Array<Integer>]
      # @param weights [Array<Integer>]
      # @return [Integer]
      def weighted_sum(digits, weights)
        digits.first(weights.length).each_with_index.sum { |d, i| d * weights[i] }
      end
    end
  end
end
