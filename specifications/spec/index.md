---
title: "Specification: National Health Index (NHI) Number (New Zealand)"
identifier: aotearoa-national-health-index
version: 0.1.0
status: accepted
---

# Specification: National Health Index (NHI) Number (New Zealand)

| | |
|---|---|
| Identifier | National Health Index (NHI) Number |
| Country | New Zealand (Aotearoa), ISO 3166 code `NZ` |
| Slug | `aotearoa-national-health-index` |
| Version | 0.1.0 |
| Status | accepted |
| Reference implementation | [`aotearoa-national-health-index`](https://github.com/publicprojects-io/aotearoa-national-health-index/tree/main/implementations/rust) (Rust) |

This specification is the contract for every implementation of this identifier's validator, in
every language. Where an implementation, its documentation or its tests disagree with it, this
specification wins: fix the implementation, or change the specification on purpose following
the [change workflow](change-workflow.md) and bring every implementation into line.

## Summary

Seven upper-case characters. Letters omit I and O and count A=1 to Z=24. The original format AAANNNC ends in a check digit: the first six values times 7 6 5 4 3 2, summed, modulo 11; a remainder of 0 cannot make a check digit and is never issued; otherwise the check is 11 minus the remainder, with 10 written as 0. The format issued from July 2026, AAANNAX, ends in a check letter from a Modulus-23 sum; the mapping from that sum to the letter is not confirmed against the HISO 10046 standard, so for that format only the shape is checked.

An implementation provides `compact(value)`, which removes separators, and `validate(value)`,
which applies the rules to the compact form and reports the first rule broken as one of five
error kinds. Nothing is repaired. A valid value is well formed; it is not proof that the
identifier was issued.

## Documents

Read them in this order:

| Document | Purpose |
|---|---|
| [Identifier](identifier.md) | Country, ISO code, native name, description, where it is found, references. |
| [Format](format.md) | The written format and the normalization (compact) rule. |
| [Requirements](requirements.md) | Numbered, testable requirements in RFC 2119 language. |
| [Algorithm](algorithm.md) | The validation algorithm, step by step, in language-neutral pseudocode. |
| [Test vectors](test-vectors.md) | Every worked example and every compact example. |
| [Traceability](traceability.md) | Each requirement mapped to the vectors that test it. |
| [Glossary](glossary.md) | Terms used in this specification. |
| [Decisions](decisions.md) | Design decisions, in ADR style. |
| [Change workflow](change-workflow.md) | How to change this specification and its implementations together. |

The vectors are also in [test-vectors.json](../test-vectors.json).

## Conformance

An implementation conforms to this specification when:

1. it satisfies every MUST and MUST NOT in [requirements.md](requirements.md);
2. it gives the expected result and compact form for every vector in
   [test-vectors.md](test-vectors.md) and `test-vectors.json`;
3. for every other input, it gives the result of the algorithm in [algorithm.md](algorithm.md).

The key words MUST, MUST NOT, SHOULD, SHOULD NOT and MAY are to be read as described in
RFC 2119 and RFC 8174 when, and only when, they appear in capitals.
