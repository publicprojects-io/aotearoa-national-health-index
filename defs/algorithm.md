## Steps

The input `s` is the compact form of the value (see [Normalization](format.md#normalization)).

`LETTERS` is the 24-letter NHI alphabet `ABCDEFGHJKLMNPQRSTUVWXYZ` (A to Z without I and O).

1. **Characters.** `is_upper_alnum(s)` must hold (non-empty, only ASCII digits and upper-case
   letters), else report `Characters`.
2. **Length.** `len(s)` must be 7, else report `Length` (`s` is ASCII after step 1).
3. **Common prefix.** `s[0]`, `s[1]`, `s[2]` must be in `LETTERS` and `s[3..5]` must be digits
   (`is_digits`), else report `Structure`.
4. **New format (AAANNAX).** If `s[5]` and `s[6]` are both in `LETTERS`, accept. This format's
   Modulus-23 check-letter mapping is not confirmed, so only its shape is checked.
5. **Original format (AAANNNC).** Otherwise `s[5..7]` must both be digits, else report
   `Structure` (for example a letter then a digit, or an `I`/`O` in either position).
6. **Check digit.** `value(c)` is the 1-based position of `c` in `LETTERS` (A=1 ... Z=24) for
   a letter, and the digit's value for a digit. `remainder = weighted_sum(values of s[0..6],
   [7, 6, 5, 4, 3, 2]) mod 11`. A remainder of 0 is never issued: report `Checksum`.
   Otherwise `(11 - remainder) mod 10` (10 written as 0) must equal the digit `s[6]`, else
   report `Checksum`.
7. Accept.

## Pseudocode

```text
function validate_compact(s):
    LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ"
    if not is_upper_alnum(s):
        report Characters                                      # Characters
    if len(s) != 7:
        report Length                                          # Length
    letter(c) = c in LETTERS
    if not (letter(s[0]) and letter(s[1]) and letter(s[2]) and is_digits(s[3..5])):
        report Structure                                       # Structure
    if letter(s[5]) and letter(s[6]):
        accept
    if not is_digits(s[5..7]):
        report Structure                                       # Structure
    value(c) = (index of c in LETTERS) + 1 if c in LETTERS else c - '0'
    values = [value(s[0]), ..., value(s[5])]
    remainder = weighted_sum(values, [7, 6, 5, 4, 3, 2]) mod 11
    if remainder == 0:
        report Checksum                                        # Checksum
    if (11 - remainder) mod 10 != s[6] - '0':
        report Checksum                                        # Checksum
    accept
```

## Notes

- Letter values: A 1, B 2, C 3, D 4, E 5, F 6, G 7, H 8, J 9, K 10, L 11, M 12, N 13, P 14,
  Q 15, R 16, S 17, T 18, U 19, V 20, W 21, X 22, Y 23, Z 24.
- In the original format, `s[5]` is always a digit, so only `s[0..3]` contribute letter values.
- Examples: `ZZZ0016`, `ZZZ0024`, `ABC1235` and `ABC12DV` (new format) are valid;
  `ZZZ0017` is `Checksum`; `ZZI0016`, `ABC12D1` and `ABC12OV` are `Structure`; `zzz0016` is
  `Characters`.
