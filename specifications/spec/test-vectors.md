---
title: "Test vectors: National Health Index (NHI) Number (New Zealand)"
identifier: aotearoa-national-health-index
version: 0.1.1
status: accepted
---

# Test vectors: National Health Index (NHI) Number (New Zealand)

Every row is a test that an implementation MUST pass ([REQ-30](requirements.md#req-30),
[REQ-31](requirements.md#req-31)). The same vectors are in
[test-vectors.json](../test-vectors.json). Each comes from the reference implementation's
documentation and tests and is checked against it. Inputs are shown in backticks;
"(empty string)" is the empty string, and `\|` stands for a vertical bar.

## Worked examples

`Expected` is `Ok` (valid) or the error kind `validate(input)` reports. `Compact form` is
`compact(input)`.

| ID | Input | Expected | Compact form |
|---|---|---|---|
| <a id="tv-1"></a>TV-1 | `ZZZ0016` | `Ok` | `ZZZ0016` |
| <a id="tv-2"></a>TV-2 | `ZZZ0024` | `Ok` | `ZZZ0024` |
| <a id="tv-3"></a>TV-3 | `ABC1235` | `Ok` | `ABC1235` |
| <a id="tv-4"></a>TV-4 | `ZZZ0017` | `Checksum` | `ZZZ0017` |
| <a id="tv-5"></a>TV-5 | `ZZI0016` | `Structure` | `ZZI0016` |
| <a id="tv-6"></a>TV-6 | `zzz0016` | `Characters` | `zzz0016` |
| <a id="tv-7"></a>TV-7 | `ABC12DV` | `Ok` | `ABC12DV` |
| <a id="tv-8"></a>TV-8 | `ABC12D1` | `Structure` | `ABC12D1` |
| <a id="tv-9"></a>TV-9 | `ABC12OV` | `Structure` | `ABC12OV` |
| <a id="tv-10"></a>TV-10 | `ZZZ001` | `Length` | `ZZZ001` |
| <a id="tv-11"></a>TV-11 | `§ZZ0016` | `Characters` | `§ZZ0016` |

## Compact examples

| ID | Input | `compact(input)` |
|---|---|---|
| <a id="cv-1"></a>CV-1 | `ZZZ0016` | `ZZZ0016` |
