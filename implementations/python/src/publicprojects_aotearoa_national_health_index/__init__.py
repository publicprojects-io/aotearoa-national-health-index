"""
Validate the National Health Index (NHI) Number of New Zealand (National Health Index (NHI) Number).

Seven-character identifier (three letters, four digits) assigned to every person who uses health or
disability support services in New Zealand. The legacy AAANNNC format uses a Modulus-11 check digit
over the six preceding characters; an expanded AAANNAX format (issued from July 2026) uses a
Modulus-23 check digit instead, to extend the identifier space.

Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format AAANNNC
ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0
cannot make a check digit and is never issued; otherwise the check is 11 minus the remainder, with
10 written as 0. The format issued from July 2026, AAANNAX, ends in a check letter from a Modulus-23
sum; the mapping from that sum to the letter is not confirmed against the HISO 10046 standard, so
for that format only the shape is checked.

The rules are tried in order and the first one broken is reported:

- ``CHARACTERS``: a character outside the identifier's alphabet, such as a letter where only digits
  belong, a lower-case letter, or a symbol.
- ``LENGTH``: too few or too many characters once separators are removed.
- ``STRUCTURE``: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a
  region code that does not exist, or a serial that is never issued.
- ``CHECKSUM``: the check digit or check letter does not match the rest of the number, which usually
  means a typing mistake.

Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
that passes is well formed; it does not prove that the identifier was issued.

Example::

    from publicprojects_aotearoa_national_health_index import (
        AotearoaNationalHealthIndex,
        validate,
    )

    validate("ZZZ0016")  # None
    number = AotearoaNationalHealthIndex.parse("ZZZ0016")
    number.value  # "ZZZ0016"

This package is the Python twin of the Rust crate aotearoa-national-health-index: same rules, same
error kinds, same worked examples. The contract is in spec/index.md.
"""

from __future__ import annotations

import enum
import functools
from typing import final

__all__ = [
    "AotearoaNationalHealthIndex",
    "ErrorKind",
    "IdentifierError",
    "compact",
    "is_valid",
    "validate",
]

__version__ = "0.1.1"


class ErrorKind(enum.Enum):
    """
    Why an identifier failed validation: which rule it broke.

    :func:`validate` reports the first rule broken. The members are the same in every
    identifier package of this family, and match the Rust crates' ``Error`` variants; a
    member's value is the Rust variant name. A member carries no part of the rejected input,
    so it is safe to log.
    """

    #: Characters that cannot appear in this identifier. For this identifier: a character outside
    #: the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or
    #: a symbol.
    CHARACTERS = "Characters"

    #: The wrong number of characters. For this identifier: too few or too many characters once
    #: separators are removed.
    LENGTH = "Length"

    #: The check digit or check letter does not match. For this identifier: the check digit or check
    #: letter does not match the rest of the number, which usually means a typing mistake.
    CHECKSUM = "Checksum"

    #: An embedded date of birth that is not a real calendar date. Never reported by this
    #: identifier; it exists so that every identifier package has the same error kinds.
    DATE = "Date"

    #: Another structural rule of the scheme (an unassigned prefix, a reserved block, an impossible
    #: serial). For this identifier: a rule of the scheme is broken, such as an unassigned prefix, a
    #: reserved block, a region code that does not exist, or a serial that is never issued.
    STRUCTURE = "Structure"

    @property
    def description(self) -> str:
        """
        A short lower-case description of the rule, the same text as the Rust crate's
        ``Display``. It never contains any part of the input.
        """
        return _DESCRIPTIONS[self]


_DESCRIPTIONS: dict[ErrorKind, str] = {
    ErrorKind.CHARACTERS: "characters that cannot appear in this identifier",
    ErrorKind.LENGTH: "the wrong number of characters",
    ErrorKind.CHECKSUM: "the check digit or check letter does not match",
    ErrorKind.DATE: "an embedded date that is not a real calendar date",
    ErrorKind.STRUCTURE: "a structural rule of the scheme is broken",
}


class IdentifierError(ValueError):
    """
    Raised by :meth:`AotearoaNationalHealthIndex.parse` for a value that :func:`validate` rejects.

    Its :attr:`kind` names the rule broken and its message is that rule's
    :attr:`ErrorKind.description`; neither contains any part of the input, so it is safe to log.
    """

    kind: ErrorKind
    """The rule the value broke."""

    def __init__(self, kind: ErrorKind) -> None:
        super().__init__(kind.description)
        self.kind = kind

    def __reduce__(self) -> tuple[type[IdentifierError], tuple[ErrorKind]]:
        return (IdentifierError, (self.kind,))


def _require_str(value: object) -> None:
    """Raise TypeError for a value that is not a string, without echoing the value."""
    if not isinstance(value, str):
        raise TypeError(f"expected str, got {type(value).__name__}")


def validate(value: str) -> ErrorKind | None:
    """
    Validate a National Health Index (NHI) Number (New Zealand). The value is first reduced to its
    compact form; the rules then run in order and the first one broken is returned.

    Returns None when every rule passes. A passing value is well formed; it is not proof that
    the identifier was issued.

    :raises TypeError: if ``value`` is not a ``str``.
    """
    _require_str(value)
    # Separators are removed first, then the identifier's own rules run on what remains.
    return _validate_compact(_compact_unchecked(value))


def is_valid(value: str) -> bool:
    """
    True when :func:`validate` accepts the identifier.

    :raises TypeError: if ``value`` is not a ``str``.
    """
    return validate(value) is None


def compact(value: str) -> str:
    """
    The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.

    :func:`validate` calls this first, and :class:`AotearoaNationalHealthIndex` stores its result.
    It never fails on a string: validation, not normalization, decides whether a value is
    acceptable. Applying it twice gives the same result as applying it once.

    :raises TypeError: if ``value`` is not a ``str``.
    """
    _require_str(value)
    return _compact_unchecked(value)


@final
@functools.total_ordering
class AotearoaNationalHealthIndex:
    """
    A National Health Index (NHI) Number (New Zealand) that has passed validate, held in its compact
    form.

    Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format
    AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a
    remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus
    the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check
    letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against
    the HISO 10046 standard, so for that format only the shape is checked.

    Constructing one validates first (``AotearoaNationalHealthIndex(value)`` and :meth:`parse` raise
    :class:`IdentifierError`; :meth:`try_parse` returns None), so holding one proves the value is
    well formed. Instances are immutable. Equality, hashing and ordering use the compact form, so
    two spellings of the same identifier are equal.
    """

    __slots__ = ("_value",)

    _value: str

    def __init__(self, value: str) -> None:
        """
        Validate ``value`` and keep its compact form.

        :raises IdentifierError: naming the first rule broken.
        :raises TypeError: if ``value`` is not a ``str``.
        """
        kind = validate(value)
        if kind is not None:
            raise IdentifierError(kind)
        object.__setattr__(self, "_value", _compact_unchecked(value))

    @classmethod
    def parse(cls, value: str) -> AotearoaNationalHealthIndex:
        """
        Validate the identifier and keep its compact form.

        :raises IdentifierError: naming the first rule broken.
        :raises TypeError: if ``value`` is not a ``str``.
        """
        return cls(value)

    @classmethod
    def try_parse(cls, value: str) -> AotearoaNationalHealthIndex | None:
        """
        Like :meth:`parse`, but return None instead of raising for an invalid value.

        :raises TypeError: if ``value`` is not a ``str``.
        """
        return cls(value) if is_valid(value) else None

    @property
    def value(self) -> str:
        """The identifier in its compact form."""
        return self._value

    def __str__(self) -> str:
        """The compact form, without separators."""
        return self._value

    def __repr__(self) -> str:
        return f"AotearoaNationalHealthIndex({self._value!r})"

    def __eq__(self, other: object) -> bool:
        """True when both hold the same compact form."""
        if not isinstance(other, AotearoaNationalHealthIndex):
            return NotImplemented
        return self._value == other._value

    def __lt__(self, other: object) -> bool:
        """Orders by the compact form."""
        if not isinstance(other, AotearoaNationalHealthIndex):
            return NotImplemented
        return self._value < other._value

    def __hash__(self) -> int:
        return hash(self._value)

    def __setattr__(self, name: str, value: object) -> None:
        raise AttributeError("AotearoaNationalHealthIndex is immutable")

    def __delattr__(self, name: str) -> None:
        raise AttributeError("AotearoaNationalHealthIndex is immutable")

    def __reduce__(self) -> tuple[type[AotearoaNationalHealthIndex], tuple[str]]:
        return (AotearoaNationalHealthIndex, (self._value,))


# ---------------------------------------------------------------------------------------------
# The validator. It receives the compact form and applies the scheme's rules in order,
# returning the first rule broken, or None when every rule passes. It returns exactly what the
# Rust crate's validator returns for the same input.


def _validate_compact(s: str) -> ErrorKind | None:
    # The NHI alphabet: the 24 letters A to Z without I and O (too easily read as 1 and 0).
    # A letter's position in this table, plus one, is its value in the checksum (A=1, Z=24).
    letters = "ABCDEFGHJKLMNPQRSTUVWXYZ"
    # Anything other than digits and upper-case letters is a Characters error.
    if not _is_upper_alnum(s):
        return ErrorKind.CHARACTERS
    # Both formats are exactly seven characters long; anything else is a Length error.
    if len(s) != 7:
        return ErrorKind.LENGTH

    # True when the character is one of the 24 NHI letters (so I and O are rejected).
    def letter(c: str) -> bool:
        return c in letters

    # Both formats share the prefix: three NHI letters (0-2) then two digits (3-4). A wrong
    # character class here, or an I or O, is a Structure error.
    if not (all(letter(c) for c in s[:3]) and _is_digits(s[3:5])):
        return ErrorKind.STRUCTURE
    # New format AAANNAX: positions 5 and 6 are letters. Its Modulus-23 check letter mapping
    # is unconfirmed, so the shape alone is accepted and no check is applied.
    if letter(s[5]) and letter(s[6]):
        return None
    # Otherwise this must be the original format AAANNNC: positions 5 (digit) and 6 (check
    # digit) are digits. A mix such as one letter and one digit fits neither format.
    if not _is_digits(s[5:7]):
        return ErrorKind.STRUCTURE

    # Value of one character: a letter is its 1-based position in the alphabet, a digit its
    # face value. Only letters and digits can reach here.
    def value(c: str) -> int:
        i = letters.find(c)
        return i + 1 if i >= 0 else ord(c) - 48

    # Values of the six payload characters (positions 0-5), weighted 7 6 5 4 3 2, mod 11.
    values = [value(c) for c in s[:6]]
    remainder = _weighted_sum(values, [7, 6, 5, 4, 3, 2]) % 11
    # A remainder of 0 would need a check of 11, which cannot be written; such numbers are
    # never issued, so this is reported as a Checksum error.
    if remainder == 0:
        return ErrorKind.CHECKSUM
    # The check digit is 11 minus the remainder, with 10 written as 0 (hence the % 10); it
    # must equal the last digit, else a Checksum error.
    return None if (11 - remainder) % 10 == ord(s[6]) - 48 else ErrorKind.CHECKSUM


def _compact_unchecked(value: str) -> str:
    """Separators removed; see compact."""
    return _strip_separators(value)


# ---------------------------------------------------------------------------------------------
# Private helpers. Each identifier package carries its own copy of the helpers it uses, so the
# packages share no code and have no dependencies.


def _strip_separators(value: str) -> str:
    """The identifier with its separators (space, dot, dash, slash) removed; nothing else is
    touched."""
    return "".join(c for c in value if c not in " .-/")


def _is_digits(s: str) -> bool:
    """True when ``s`` is non-empty and every character is an ASCII digit."""
    return s != "" and all("0" <= c <= "9" for c in s)


def _is_upper_alnum(s: str) -> bool:
    """True when ``s`` is non-empty and every character is an ASCII digit or upper-case
    letter."""
    return s != "" and all("0" <= c <= "9" or "A" <= c <= "Z" for c in s)


def _weighted_sum(digits: list[int], weights: list[int]) -> int:
    """The sum of each digit times its weight, over as many digits as both lists have."""
    return sum(d * w for d, w in zip(digits, weights, strict=False))
