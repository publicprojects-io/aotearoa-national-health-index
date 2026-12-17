---
title: "Algorithm: National Health Index (NHI) Number (New Zealand)"
identifier: aotearoa-national-health-index
version: 0.1.0
status: accepted
---

# Algorithm: National Health Index (NHI) Number (New Zealand)

This document defines `validate` and `compact` exactly. It is written from the reference
implementation, the Rust crate [`aotearoa-national-health-index`](https://github.com/publicprojects-io/aotearoa-national-health-index/tree/main/implementations/rust) (validator `aotearoa-national-health-index`), and
its comments; an implementation that follows it gives the same result as the Rust crate for every
input ([REQ-11](requirements.md#req-11)).

## Conventions

- Strings are sequences of characters (Unicode scalar values). `len(s)` is the number of
  **bytes** of the UTF-8 encoding of `s`; once a step has established that `s` is all ASCII,
  bytes and characters coincide. Where a length is measured before the ASCII check, the steps
  say so.
- Positions are 0-based. `s[i]` is the character at position `i`; `s[a..b]` is the characters
  at positions `a` to `b - 1`; `s[a..]` runs to the end.
- `report K` stops and returns the error kind `K`; `accept` stops and returns success. `x mod n`
  is the non-negative remainder. Integer arithmetic is exact unless a step says otherwise.
- `code(c)` is the code point of a character; `utf8(s)` is the sequence of bytes of the UTF-8
  encoding of `s`. Character tests are ASCII-only: a digit is `0`-`9`,
  an upper-case letter is `A`-`Z`, and no other Unicode digit or letter qualifies.
- Helpers called by name are defined in [Helpers](#helpers) at the end.

## Overview

```text
function validate(value):
    return validate_compact(compact(value))

function is_valid(value):
    return validate(value) is success
```

Normalization: `compact(value) = strip_separators(value)`: every space, full stop `.`, hyphen-minus `-` and solidus `/` is removed; nothing else is touched. See [strip_separators](#strip_separators).

Summary of the rules: Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against the HISO 10046 standard, so for that format only the shape is checked.

The error kinds this identifier can report, in the order its rules first reach them:

1. `Characters`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
2. `Length`: too few or too many characters once separators are removed.
3. `Structure`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
4. `Checksum`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.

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

## Helpers

The shared helpers this algorithm uses, with the same names and meaning as in the reference
implementation.

### strip_separators

`strip_separators(value) -> string`

The value with every space (U+0020), full stop `.`, hyphen-minus `-` and solidus `/` removed. Every
other character, including other whitespace and non-ASCII characters, is kept in order.

```text
function strip_separators(value):
    out = ""
    for each character c of value:
        if c is not one of ' ', '.', '-', '/':
            out = out + c
    return out
```

### is_digits

`is_digits(s) -> boolean`

True when `s` is non-empty and every character is an ASCII digit `0`-`9`.

```text
function is_digits(s):
    return len(s) > 0 and every character of s is in '0'..'9'
```

### is_upper_alnum

`is_upper_alnum(s) -> boolean`

True when `s` is non-empty and every character is an ASCII digit or an ASCII upper-case letter.

```text
function is_upper_alnum(s):
    return len(s) > 0 and every character of s is in '0'..'9' or 'A'..'Z'
```

### weighted_sum

`weighted_sum(digits, weights) -> integer`

The sum of `digits[i] * weights[i]` over as many positions as there are weights (or digits,
if fewer).

```text
function weighted_sum(digits, weights):
    total = 0
    for i from 0 to min(len(digits), len(weights)) - 1:
        total = total + digits[i] * weights[i]
    return total
```

## Source

The reference implementation is section `aotearoa-national-health-index` of `generator/defs/aotearoa-national-health-index/defs/rust.rs` in the Rust
generator, emitted as the crate [`aotearoa-national-health-index`](https://github.com/publicprojects-io/aotearoa-national-health-index/tree/main/implementations/rust).
