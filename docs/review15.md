> **This is the reviewer's report as it was written, kept as the review record of batch 15.**
> The reviewer was given an export of the commit, the contract and the reference texts, and
> none of the library's tests, records, earlier reviews or reasoning, and wrote its own tests
> against its own references. Nothing below this note is the library's author's, and
> nothing was changed but this: the path of a folder on the machine it ran on appears
> twice, and is written here as `[the review's folder]`. The reviewer's files are kept
> outside the repository. [The answers](batch15a.md) say what was done about each finding.

# Review of batch 15: `angle!` and `angle-about!`

Reviewer's report, 2026-11-30. Written from the contract (`docs/measure.md`: Conventions, How the arithmetic is done, Batch 15; `docs/rotation.md`: batch 11's rules and batch 13's following of an angle; `CONTEXT.md`), the sources (`src/measure.ct`, section "Angles"; `src/turns.ct`) and tests of my own. No test, expected value or reasoning of the author's was seen. Batch 14 was not reviewed again; nothing found in batch 15 contradicts it.

(The write of `review\REPORT.md` was refused by the harness, so this message is the only copy of the report. Every script, log and reference output named below is in `[the review's folder]`.)

## Summary

| # | Severity | Call | Finding |
| --- | --- | --- | --- |
| 1 | **defect** | `angle-about!` | An angle of **not a number is written under `measure-given`**, for a direction whose part across the axis is far below a rounding of its length and whose unit vector is not the axis's bit for bit. Ordinary sizes; the exact angle exists |
| 2 | contract | `angle!` | Under `measure-not-held` both gradients are withheld when only one is past the top; the other is a known, representable number |
| 3 | contract | `angle-about!` | "Reversing the axis and the sign of the angle held negates the angle" is not so at an exact half turn: both orientations write `+π` |
| 4 | contract | `angle-about!` | Which candidate is "nearest" stops being decidable near `2^51.8` turns, not "past `2^52`"; "the angle's own bound of a tie" does not say which part of the bound; `rotation.md`'s "within a half turn of the angle held, whatever that is" is not so there |
| 5 | note | sources | The docstring of `measure-not-held` says every place is not a number, which `angle!` contradicts by design; `angle-from`'s docstring requires two numbers not both zero, and finding 1 is its caller passing two zeros |
| 6 | note | `angle-about!` | With an angle held of zero the double `-π` is written (894 times in my set). It is inside `(-π, π]` only because the double nearest `π` is below `π` |
| 7 | note | `angle-about!` | `m` does not say which direction is near the axis, and below about `2^-56` it is the arithmetic's residue, not the sine |
| 8 | note | `angle-about!` | The two symmetries hold to the promise and not bit for bit (12 of 45,888 pairs a last place apart, ties aside) |

Everything else tested held: every status, size and refusal; every report and what is written under it; every promised bound, with the margins given below; the plane promise; batches against single calls; both compile policies, bit for bit.

## How it was measured

- **The library itself**, through `run-review.ps1`, SBCL 2.6.10, `COALTON_ENV=release`. A harness (`harness.lisp`) reads cases as 64-bit patterns, calls each case alone into arrays filled with a sentinel, then all cases as one batch, and prints every output as a bit pattern.
- **References** (`verify.py`, Python `fractions` and `decimal`, standard library only). Every input is taken as the exact rational its double is. Cross and dot products are exact rationals. The angle is `atan2` of a rational's root and a rational, by my own arctangent (argument halving and the series) at 70 digits, with π by Machin's formula to 460 digits; whole turns are taken out at 460 digits. Sines are roots of exact rationals. Gradients are exact rationals over one root.
- **Each gradient against what the angle moves by** (`gradcheck.py`): a central difference of the true angle at 90 digits, step `10^-28 |a| k`, with no use of the gradient's formula.
- **Searches** (`search.py`) use a transcription of the two routines and of `followed` into Python doubles (`emu.py`). It was first held against the library on all 149,041 answered cases: 72 differ, each in the last place of an arctangent (another C library's), none otherwise. Nothing is reported from the transcription alone except where marked; what the searches found was run through the library again.
- **Counts.** Round 1: 41,553 cases of `angle!` and 107,488 of `angle-about!`, at safety 1 and at safety 0. Round 2 (search finds, and cases made by hand around each finding): 5 and 31,749, at safety 1. Direct tests of statuses: 45 size combinations, 144 non-finite placements, 2 of order, 6 of arrays that are one array.

## Findings

### 1. Defect: `angle-about!` writes not a number under `measure-given`

**Inputs** (hex doubles), one of 456 confirmed in the library in round 2:

    a    = (-0x1p+1, 0x1p+0, 0x0p+0)          (-2, 1, 0)
    b    = ( 0x1p+0, 0x1p-200, 0x1p+0)        (1, 2^-200, 1)
    n    = ( 0x1p+0, 0x0p+0, 0x1p+0)          (1, 0, 1)
    held = 0x0p+0

**Written:** status `MeasureSuccess`, report `0` (`measure-given`), `out = (NaN, 0x1.6a09e667f3bcdp-105)`.

**Promised:** the table of reports says of `measure-given` "Every number is written"; the only report under which this call's angle is not a number is `measure-along-axis`. The contract's "with `m` as written below `2^-49` it promises nothing" is about how well the angle is known; a caller that reads the report and not `m` gets a NaN it was told was a number.

**Exact reference:** `a⊥ = (-1, 1, 1)`, `b⊥ = (0, 2^-200, 0)`; the angle is `-atan(√2) = -0.955316618124509278…`. The lesser sine is `2^-200 / √2 ≈ 4.4 × 10^-61`; `m` as written, `1.41 × 2^-105`, is within `2^-50` of it.

**Mechanism, read from the source and reproduced in the transcription.** `b`'s unit vector differs from the axis's only in a number too small to change any sum, so `turned-b` is not zero, and the two subtractions of the part along the axis leave a residue of about `2^-105` that lies *along* the axis. That residue is normalised and used as the part across. Its cosine with `a`'s part and its sine about the axis are then both exactly zero, and `angle-from` is called with two zeros, which its docstring excludes; `atan(0/0)` is the NaN. Where the two are not both exactly zero the angle written is a number with no meaning, which the contract allows at that `m`.

**How wide.**
- First seen in round 1 at the edges of the format, case B#76690: `a = (0x0p+0, 0x0.0000000000001p-1022, 0x0.0000000000002p-1022)`, `b = (0x0.0000000000003p-1022, 0x0p+0, 0x0.0000000000003p-1022)`, `n = (0x1.8p+1023, 0x1p+0, 0x1.8p+1023)`, `held = 0x0p+0`; written report 0, `(NaN, 0x1.6a09e667f3bcdp-105)`. One of 107,488.
- A search by transcription, over axes with two ordinary numbers and one of `0`, `2^-107` … `2^-1074`, and a direction equal to the axis in the two ordinary numbers: 4,663 NaN in 377,359 trials that were given an angle. The 40 submitted to the library were NaN in the library, 40 of 40.
- A grid by hand (nine axes, six second directions, the small number from `2^-40` to `2^-1074`): none from `2^-40` to `2^-130`; 96 of 324 at each of `2^-200`, `2^-537`, `2^-1000`, `2^-1022`; 32 of 324 at `2^-1074`; 416 of 31,104 in all.
- Exponents between `-130` and `-200` were not sampled. Inferred from the mechanism, not measured: the threshold is near `2^-158` (the residue `2^-105` and one rounding).

**What a fix has to decide:** whether a part across that the arithmetic leaves along the axis is `measure-along-axis`. A test of the residue against the axis, or of the cosine and sine both being nothing, would give that report here.

### 2. Contract: `measure-not-held` from `angle!` withholds a gradient that is known

Where one direction is among the smallest numbers its gradient is past the top; the other direction's gradient is an ordinary number and is written as not a number too. Of the 11,622 cases reported `measure-not-held` in round 1, 4,319 had one whole gradient below `0.4 × 2^1024`. Example:

    a = (-0x1.33dca97bc28dcp+1006, -0x1.8414d5ac8c7b4p+1005, 0x1.dcf92587fd4d4p+1005)
    b = ( 0x0.0000003ab6996p-1022,  0x0.00000075a4c6ep-1022, 0x0.00000051a9e24p-1022)
    written: report 1, angle 0x1.e50541d0fbbffp+0, six NaN, sine 0x1.e563fa6428825p-1
    exact gradient in a: (-1.39553e-304, -5.59465e-304, -6.35348e-304)

The contract says this in so many words ("the gradients are not numbers"), so the code keeps it. It is the same kind of withholding the batch's own preamble gives as its reason for dropping the drafted `2^-26`: an answer that is known and not written. A report for each gradient, or writing the gradient that is a number, would end it. The angle and the sine written under this report were within their bounds in all 11,622.

### 3. Contract: the symmetries are stated without their tie

    a = (0x1p+0, 0x0p+0, 0x0p+0), b = (-0x1p+0, 0x0p+0, 0x0p+0), n = (0x0p+0, 0x0p+0, 0x1p+0), held = 0x0p+0
        -> 0x1.921fb54442d18p+1
    the same with n = (0x0p+0, 0x0p+0, -0x1p+0), held = -0x0p+0
        -> 0x1.921fb54442d18p+1          (the contract: "negates the angle")
    a and b exchanged, held = -0x0p+0
        -> 0x1.921fb54442d18p+1

In round 1, 544 of 45,888 symmetric pairs were a whole turn from negation; every one is a half turn exactly or within the first part of the bound of one, which the sentence on following allows and the sentence on symmetry does not mention. One clause, "but at a tie", closes it. A hair off the half turn the sign is right: `b = (-0x1p+0, 0x0.0000000000001p-1022, 0x0p+0)` gives `+π` and `b = (-0x1p+0, -0x0.0000000000001p-1022, 0x0p+0)` gives `-π`, and each negates under both symmetries.

### 4. Contract: what "nearest" means among many turns

Three sentences do not agree with each other or with what is written, all at one place.

- **Where "past `2^52` turns" starts.** With the angle held a little under `2^52` turns the count of turns is not mended. Library, round 1 case B#92270: `a = (0x1p+0, 0x0p+0, 0x0p+0)`, `b = (0x1.14a280fb5068cp-1, 0x1.aed548f090ceep-1, -0x0p+0)`, `n = (0x0p+0, 0x0p+0, 0x1p+0)`, `held = 0x1.921fb54442d17p+54`, which is `2^52 - 0.81` turns. Written `0x1.921fb54442d18p+54`: four radians above the angle held, where the nearest candidate is 0.18 radians from the angle held and 2.96 from a tie. Read from `followed`: the quotient rounds to `2^52` and the branch that mends is not taken. In both rounds, every case where the angle written was nearer another candidate than the nearest, away from a tie, was at `2^51.82` turns or more (161 cases); doubles are four radians apart there.
- **Which bound a tie is within.** `measure.md` says "within the angle's own bound of a tie"; `rotation.md` says the first part of the bound only, and that it "does not widen with the angle held". On the first part alone the 161 cases break the sentence; on the whole bound none does, since `2^-51` of the angle is a half turn at `2^50` turns and two turns at `2^52`. Below `2^51.8` turns the first-part reading held everywhere: in round 1, 348 cases wrote the farther candidate and each was within `2^-49 / m` of a tie. By transcription, 200,000 trials of `followed` alone: the count of turns was off only within `1.9 × 10^-16` radians of a tie for angles held up to `2^9`, and never between `2^9` and `2^53` radians.
- **"Within a half turn of the angle held, whatever that is"** (`rotation.md`, which this call is promised to follow exactly). Measured four radians away, above; and at `2^52 - 8` turns (`held = 0x1.921fb54442d0bp+54`, principal angle `-2.5`: written `0x1.921fb54442d0ap+54`, 4.34 radians from the nearest candidate). Both are inside "`2^-51` of itself".

The promised bound itself, `2^-49 / m` and `2^-51` of the angle, held in every case. What does not hold is the prose around it. One statement would do for both pages: the candidate is the nearest, but within `2^-49 / m` of a tie, for an angle held below `2^50` turns; from there the angle written is within `2^-51` of itself of the nearest candidate and says no more.

Past `2^52` turns (5,099 library cases, to the largest double of either sign): the angle written was the angle held to one last place, always a number. By transcription, 400,000 more from `2^53` to the largest double: within two last places, never infinite.

### 5. Note: two docstrings

- `measure-not-held` in `measure.ct`: "Every place is written as not a number." `angle!` writes the angle and the sine under it, as the contract's table says.
- `angle-from`: "for two numbers not both zero". `one-angle-about!` can pass two zeros (finding 1).

No branch was found that nothing can reach; `min 1.0` is reached for both `k` and `m`.

### 6. Note: the double `-π` at an angle held of zero

"A caller that wants the angle in `(-π, π]` gives an angle held of zero." Of 53,531 such angles in round 1 none was outside `[-π, π]` as doubles; 894 were the double `-0x1.921fb54442d18p+1` and 1,993 its positive. The negative one is above the real `-π`, so the sentence is true of real numbers; a caller comparing against the double sees a closed end. At an exact half turn the positive one is written (finding 3).

### 7. Note: what `m` tells a caller

- It is the lesser of two sines and does not say whose. A caller that must know which direction is along the axis calls `angle!` on each.
- For a direction nearer the axis than the arithmetic resolves and not its own bit for bit, `m` is the residue: written from about `2^-105` to `2^-56` (`0x1.6a09e667f3bcdp-105`, `0x1.43d1362484912p-56`) where the true sine was `2^-100` to `2^-1074`. That is within the promised `2^-50`. A caller's tolerance on `m` at or above `2^-49` is unaffected; one that reads `m` as a magnitude below that is misled.
- With no tolerance in either call a caller is told enough to apply its own: `k` is written under every report of `angle!` that has directions, and `m` under both of `angle-about!`'s. Under `measure-no-gradient` and `measure-along-axis` the sine is written as nothing where it was up to `1.35 × 2^-53` and `1.30 × 2^-53` in truth, as the contract says ("up to about `2^-53`").

### 8. Note: symmetry is to the promise, not to the bit

Of 45,888 pairs, 45,332 negated bit for bit, 544 were ties (finding 3) and 12 differed in the last place, for example `0x1.1607ec543232dp+9` against `-0x1.1607ec543232ep+9`. `m` was the same bit for bit in every pair. The contract does not say "bit for bit" here, as `twist!`'s does of a quaternion and its negative; it could say "to the promise".

## What was tested and held

**Statuses and refusals (library, both policies).**

- Sizes: 22 combinations for `angle!` and 23 for `angle-about!`, three of each right (one of them no numbers at all) and the rest wrong in one array or more. `MeasureBadSize` for every wrong one, sentinels untouched in `out` and `reports`.
- Non-finite: NaN, `+∞`, `-∞` in each place of each input of a batch of three, the angles held included, 144 calls. `MeasureNonFinite`, nothing written, including where the bad number is the last thing's.
- Order: a wrong size and a non-finite number together give `MeasureBadSize`, both calls.
- Arrays that are one array: `first = second`, `first = axes`, `second = axes`, all three one, for `angle-about!`, and `first = second` for `angle!`: the same bits as with copies. Inputs unchanged.
- Batches: all 41,553 and all 107,488 as one call each, bit for bit the single calls'. Round 2 too.
- Safety 0 against safety 1: the two logs are identical byte for byte, 149,277 lines.
- No call signalled an error, the gradients past the top and the largest angle held included.

**`angle!`, 41,558 cases** (reports: given 25,815; not-held 11,622; no-direction 309; no-gradient 3,812). Families: random at every scale; each number at its own scale from `2^-1074` to `2^1023`; 4,000 a few last places from parallel or opposite; angles of `10^-1` … `10^-300` from nothing, from a half turn and from square; 80 exactly square pairs of whole numbers at seven scalings; 2,700 exactly parallel at another length and sense; along the axes with a second number from `2^-1074` up, zeros of both signs; 6,000 from a grid of `{0, ±1, 2, 3} × 2^-1074`; 3,000 from a grid at the top of the format; 6,000 mixing both; the gradient's overflow at `|a|` from `2^-1032` to `2^-1015`; 6,481 in the plane.

| Promise | Measured worst | Where |
| --- | --- | --- |
| `θ` within `2^-50` | `0.669 × 2^-50` | `a = (0x0p+0, -0x1.8p+2, 0x1.2p+3)`, `b = (0x0p+0, 0x1.2p+3, -0x1p+2)`: written `0x1.49dbe5ef328eap+1` |
| `θ` in `[0, π]` | no case outside | |
| `k` within `2^-50`, never above one | `0.612 × 2^-50`; none above one | |
| each gradient number within `2^-48 / (|a| k)` and `2^-1075` | 0.214 of the bound | at the top of the format, where the gradient is subnormal |
| each gradient against the difference quotient | 0.198 of the bound; no wrong sign | 6,120 numbers, 60 cases a family |
| exactly parallel or opposite | `measure-no-gradient`, `θ` of `0` or the double `π`, `k` of `+0`, six NaN: 2,700 of 2,700 | |
| largest true sine reported `measure-no-gradient` | `1.354 × 2^-53` | |
| `measure-not-held`: angle and sine written, six NaN | 11,622 of 11,622; least true gradient so reported is `2^1024` exactly, at `a = (0x0p+0, 0x0p+0, -0x0.4p-1022)`, `b = (0x1p+0, 0x0p+0, 0x0p+0)` | |
| `measure-no-direction`: eight NaN | 309 of 309, zeros of either sign | |
| "an angle of `10^-200` … is written exactly" | 672 axis cases with a true sine below `10^-150`, each the correctly rounded angle, `2^-1074` included | |
| the plane: third numbers of zero in, third gradient numbers of zero out | every given case among the 6,481 | |

The margin on `θ` is the narrowest in the batch: the bound is true, and one and a half times what was found. 120,000 further trials by transcription, aimed near a half turn and at numbers just under a power of two, found nothing above `0.669`.

**`angle-about!`, 139,237 cases** (round 1 reports: given 99,589; no-direction 271; along-axis 7,628). Families: random at every scale, each with the axis reversed and with `a` and `b` exchanged; each number at its own scale; a direction `2^-1` … `2^-63` off a general axis, and `2^-1` … `2^-1074` off a coordinate axis; 7,100 exactly along the axis at another length or sense; 2,500 a few last places off it; 60 whole-number frames with angles of exactly nothing, a quarter, a half and minus a quarter turn, with parts along the axis added, at random scales, and a hair from each; four quadrants about coordinate axes, with an axis of `2^-1074` and of the largest double; the two grids and their mixture; the plane about `(0, 0, ±s)`; angles held of `±0`, `±2^-1074`, `±π`, through `10^300` to the largest double; 600 steps of an angle followed; 4,732 beside a tie from 0 to `2^53` turns out.

| Promise | Measured worst | Where |
| --- | --- | --- |
| angle within `2^-49 / m` and `2^-51` of itself | 0.542 of the bound | 44 turns out, where the second part is nearly all of the bound; 0.225 at an angle held of zero (120,000 trials by transcription, the worst confirmed in the library) |
| the same, by size of `m` | below 0.08 of the bound for every `m` from `2^-9` down to `2^-51` | |
| `m` within `2^-50`, never above one | `0.433 × 2^-50`; none above one | |
| exactly along the axis | `measure-along-axis`, NaN and `+0`: 7,100 of 7,100 | |
| largest true lesser sine reported `measure-along-axis` | `1.299 × 2^-53` | |
| smallest given an angle | `2^-1074`, about a coordinate axis, the angle right | |
| `measure-no-direction`: two NaN, for each of the three directions and each sign of zero | 271 of 271 | |
| `measure-not-held` does not arise | never reported | |
| the sense: counter-clockwise seen from the axis's tip | all four quadrants, 4,281 cases | |
| the plane about `(0, 0, 1)` | 0.524 of the bound; 8,991 cases with their symmetries | |
| the nearest candidate, below `2^51.8` turns | always, or within `2^-49 / m` of a tie | finding 4 for the rest |

## What was not tested

- Allocation, speed, and anything about threads.
- Any compiler, platform or arctangent but this machine's SBCL 2.6.10 and its C library.
- The exponents between `2^-130` and `2^-200` in finding 1.
- Round 2 at safety 0.
- `followed` through `twist!`: `twist!` was not run.
- The transcription's trials are evidence about the library only so far as the transcription matches it; that was measured on 149,041 cases and not proved.

## Files

All under `[the review's folder]`:

- Cases: `gen.py` → `cases.txt`; `gen2.py` → `cases2.txt`.
- The library's answers: `harness.lisp`, `run2.lisp` → `s1.log` (safety 1), `s0.log` (safety 0), `r2.log` (round 2).
- References: `verify.py` → `verify-s1.txt`, `verify-r2.txt`, and every violation in `s1.log.violations.txt` and `r2.log.violations.txt`.
- Gradients against difference quotients: `gradcheck.py`.
- Transcription and searches: `emu.py`, `search.py` → `search1.txt` … `search4.txt`.
- Round 2 tables: `analyse2.py` → `analyse2.txt`.
