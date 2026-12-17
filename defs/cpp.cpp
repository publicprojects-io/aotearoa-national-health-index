// ==== aotearoa-national-health-index
inline std::optional<error_kind> validate_compact(std::string_view s) {
    // The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
    // A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
    static constexpr std::string_view letters = "ABCDEFGHJKLMNPQRSTUVWXYZ";
    // Anything other than digits and upper-case letters is a Characters error.
    if (!is_upper_alnum(s)) {
        return error_kind::characters;
    }
    // Both formats are exactly seven characters long; anything else is a Length error.
    if (s.size() != 7) {
        return error_kind::length;
    }
    // Position of the byte in the NHI alphabet, or -1 when it is not one of the 24 letters
    // (so I and O are rejected).
    const auto position = [](char c) -> long long {
        for (std::size_t i = 0; i < letters.size(); ++i) {
            if (letters[i] == c) {
                return static_cast<long long>(i);
            }
        }
        return -1;
    };
    // True when the byte is one of the 24 NHI letters.
    const auto letter = [&position](char c) { return position(c) >= 0; };
    // Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    // character class here, or an I or O, is a Structure error.
    if (!(letter(s[0]) && letter(s[1]) && letter(s[2]) && is_digits(s.substr(3, 2)))) {
        return error_kind::structure;
    }
    // New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    // is unconfirmed, so the shape alone is accepted and no check is applied.
    if (letter(s[5]) && letter(s[6])) {
        return std::nullopt;
    }
    // Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    // digit) are digits. A mix such as one letter and one digit fits neither format.
    if (!is_digits(s.substr(5, 2))) {
        return error_kind::structure;
    }
    // Value of one character: a letter is its 1-based position in the alphabet, a digit its
    // face value.
    const auto value = [&position](char c) -> long long {
        const long long i = position(c);
        return i >= 0 ? i + 1 : c - '0';
    };
    // Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    std::vector<long long> values;
    for (std::size_t i = 0; i < 6; ++i) {
        values.push_back(value(s[i]));
    }
    const long long remainder = weighted_sum(values, {7, 6, 5, 4, 3, 2}) % 11;
    // A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    // never issued, so this is reported as a Checksum error.
    if (remainder == 0) {
        return error_kind::checksum;
    }
    // The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    // must equal the last digit, else a Checksum error.
    if ((11 - remainder) % 10 == digit_value(s[6])) {
        return std::nullopt;
    }
    return error_kind::checksum;
}
// TESTS
void test_checks_the_original_format() {
    // A valid original-format number whose check digit matches.
    expect("ZZZ0024", std::nullopt);
    // Another valid number with ordinary letters, from the published test range.
    expect("ABC1235", std::nullopt);
    // The same payload as a valid number with a wrong final digit fails the check.
    expect("ZZZ0017", error_kind::checksum);
    // The letter I is not in the NHI alphabet, so the shape is wrong.
    expect("ZZI0016", error_kind::structure);
    // Lower-case letters are not accepted.
    expect("zzz0016", error_kind::characters);
}

void test_accepts_the_new_format_shape() {
    // AAANNAX: the new format is accepted on shape alone.
    expect("ABC12DV", std::nullopt);
    // A letter then a digit at the end fits neither format.
    expect("ABC12D1", error_kind::structure);
    // The letter O is excluded from the alphabet in the new format too.
    expect("ABC12OV", error_kind::structure);
}

void test_covers_worked_cases() {
    expect("ZZZ001", error_kind::length);
}
