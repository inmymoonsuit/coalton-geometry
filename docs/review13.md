> **This is the reviewer's report as it was written, kept as the review record of batch 13.**
> The reviewer was given an export of the commit, the contract and the reference texts, and
> none of the library's tests, records, earlier reviews or reasoning, and wrote its own tests
> against its own references. Nothing below this note is the library's author's, and
> nothing was changed but this: the path of a folder on the machine it ran on appears once,
> and is written here as `[the review's folder]`. The reviewer's files are kept outside the
> repository. [The answers](batch13a.md) say what was done about each finding.

# Review of `twist!` (batch 13, `coalton-geometry/rotation`)

Reviewer's report, 2026-11-30. Reviewed: `twist!` and what it calls (`one-twist!`, `angle-of`, `nearest-whole`, `blank!`, `all-finite?`, `largest3`, `root-of-squares3`) in `lib/src/rotation.ct`, against the section "Batch 13: an angle followed about an axis" of `lib/docs/rotation.md`, its Conventions, batch 11's general rules, and `lib/CONTEXT.md`. I had the source and the contract and no tests. I did not open the reference texts folder: the mathematics needed (the swing-twist split, the arctangent, rounding) I derived and checked myself, as described below.

(Saving this as `review\REPORT.md` was refused by the harness; this message is the report.)

## Summary

| # | Severity | Finding |
| --- | --- | --- |
| 1 | **defect** | Near a tie the candidate written is not the one nearest the angle held: the answer is a whole turn (6.28) from the promised one and more than a half turn from the angle held. The window about the tie is about one unit in the last place of the angle held. It needs a deliberately placed angle at small sizes, and reaches 1.6 % of random angles held at `10^15` (the contract's own edge) and 9 % at `2^52` radians. The contract exempts only an *exact* tie |
| 2 | contract | `c`, promised as `cos(σ / 2)`, is written above one (up to `1 + 2^-51`) for about one rotation in nine that has no swing |
| 3 | contract | `rotation-no-twist` withholds `c` itself (written NaN), which is well defined and was computed to `2^-50`; and its `2^-26` is a fixed tolerance where `CONTEXT.md` says a tolerance is always an argument |
| 4 | note | The contract's explanation "`(w, p)` … known to `2^-51 |q|` in each number" is exceeded by `p` as formed (measured `1.008 × 2^-51 |q|`). The promise itself held |
| 5 | note | Docstring of `one-twist!`: "each divided by their largest number, which is exact" is false; the division rounds |
| 6 | note | `rotation-no-rotation`'s docstring and batch 11's table still say "From `log!` and `normalize!`"; `twist!` gives it too |
| 7 | note | True and not promised: listed in its own section |

Everything else I tested held: every report and when it is given, what is written under each, the statuses and their order, "writes nothing", `c` within `2^-50`, the angle within its bound whenever the nearest candidate is the one written, a quaternion and its negative bit for bit, the largest double as the angle held, single calls against one batch, both compile policies bit for bit, and no allocation. Counts are below.

## How it was measured

- **Runs of the library**: `review/run-cases.lisp` through `run-review.ps1`, four runs (two case files, each at safety 1 and safety 0). It reads cases as 64-bit patterns, calls `twist!` on each case alone and on the whole file as one batch, and writes inputs, report and both outputs as bit patterns. Nothing is rounded in transit.
- **References**: `review/emu.py` and `review/check_results.py`, Python 3.13 with `fractions` and `decimal` only (there is no mpmath in the venv named in the brief, and I installed nothing). `p`, `w`, `c²` are exact rationals of the input doubles; the square root, the arctangent (argument halving and its Taylor series, written here) and π (Machin's formula, written here) are 70-digit decimals; the turn arithmetic for the angle held uses 760 digits, so that an angle held of `1.8 × 10^308` is followed exactly. The reference for the answer is `2 atan2(p, w) + 2π k` with `k` the integer that brings it nearest the angle held.
- **The reference formula against its meaning** (`review/meaning.py`): 3000 rotations built in 70-digit decimals as a swing of a known angle about a line across the axis, after a twist of a known angle about it, with the quaternion and the axis at arbitrary lengths and either sign. The formula gave the twist's angle back to `1.1 × 10^-63` turns (modulo whole turns) and `|cos(σ / 2)|` to `10^-69`. So the contract's formulas, and the convention `q = s t`, are right.
- **Emulation**: the part of the routine that has no arctangent in it (`p`, `c`, the turn count) is plain `+ - * /` and square root, which Python's doubles reproduce bit for bit. I confirmed that on every library run: `c` as written by the library equals the emulation's `c` in every case given (0 differences in 1,090,113). The emulation was then used for wider searches (6.4 million cases for the error of `c` and `p`; angles held at every size for the turn count with the twist's angle exactly zero), and every finding from it quoted below was re-run through the library except the error of `p`, which is internal.

A case is "checked" below when: its report is the one the contract gives for it; under reports 3, 5, 6 both places are NaN; under report 0 both are finite, `c` is within `2^-50` of exact, and the angle is within `2^-49 / c + 2^-51 |x|` of a candidate `x = φ + 2π k`. Whether that candidate is the *nearest* to the angle held is counted separately; that is finding 1.

## What was tested and held

**Library runs, 1,135,129 cases, both compile policies.** The result files of safety 0 and safety 1 have the same SHA-256, per case file. Single calls and one batch of the whole file agree in the bit patterns of both numbers and the report: 0 of 397,469 and 0 of 625,000 differ. No error was signalled; every call returned `RotationSuccess`; no input array was written. Reports over all of them: 1,090,113 given, 44,799 no-twist, 151 no-rotation, 66 no-axis.

| Family | Cases | What it is |
| --- | --- | --- |
| rand | 49,999 | Random quaternion and axis, each at a random scale from `2^-1073` to `2^1023`; angles held from 0 to `2^60` |
| mixed | 60,000 | Each number drawn from `0, -0, ±2^-1074, ±3·2^-1074, ±2^-1022, ±1, ±max, 2^-26, 2^-52, …` and random scales, mixed inside one quaternion and one axis. Reports: 36,079 given, 23,864 no-twist, 7 no-rotation, 50 no-axis |
| perp, thin | 60,000 + 80,000 | Axis nearly across the vector part (cancellation in `p`), `c` from `2^-32` to `2^-10` |
| edge26, edge26p, edge26b | 243 | `c` within a few units in the last place of `2^-26`, on both sides, through `w` alone, through `p` alone, and (below it only) through both |
| half | 20,000 | `w` of `0, -0, ±2^-1074, ±2^-60, 2^-1022`: twists of a half turn; angles held at `0, ±π, ±2π, 3π, 4π`, their neighbours, `10^15` |
| tie | 30,000 | Angle held placed at the exact twist's angle plus a half turn plus up to `10^12` turns, rounded, and up to 10 doubles off |
| big, top | 40,000 + 36 | Angles held from `2^20` to the largest double, `±max`, its neighbour, `2^1023`, `2^52 · 2π` and neighbours |
| mag00 … mag57 | 165,000 | 5,000 random rotations per binade of the angle held: `2^0, 2^6, …, 2^24`, then every binade `2^30` to `2^57` |
| e15 | 60,000 | Random rotations, angle held in `[10^15, 10^15 + 10^6]` |
| small | 5,000 | `w = 1`, vector part from `2^-1060`: tiny twists, angles held `0, ±2^-1074, 2^-1022` |
| base, neg, pow2, len, negaxis | 5 × 20,000 | A case; its quaternion negated; both lengths times powers of two; times 3.7 and 0.3; the axis and the angle held negated |
| qzero, qzero_azero, azero, azero_tiny, over | 2,160 | Quaternions of nothing (all 16 sign patterns of zero), axes of nothing (all 8), both, and the axis turned right over |
| axial, axial2 | 30,000 + 120,000 | No swing; `|w|` at, one double either side of, and far from `|p|` (the two branches of the arctangent) |
| rnd0, rnd1e4, rnd1e8 | 200,000 | Random rotations of ordinary size; angle held within 3, `10^4`, `10^8` |
| chain | 112,660 | A hinge followed, each answer given back as the next `held` (below) |
| id, tie0, cover1 | 31 | Named single cases: all numbers `2^-1074`; all `max`; `2^-1074` beside `max` in the quaternion, in the axis, in both; signed zeros; the cases of findings 1 and 2 |

Measured over those:

- **Reports.** 0 cases with a report other than the contract's. A quaternion of nothing is said before an axis of nothing (128 cases with both: all report 3). Under reports 3, 5 and 6 both places are NaN in every case (45,016 cases). In no case was a non-finite number written under report 0. `rotation-not-held` never appeared.
- **`2^-26`.** In every case the report (0 or 5) agrees with the exact `c` compared with `2^-26`: 0 disagreements, including the edge cases (for example `q = (2^-26 t, 1, 0, 0)`, axis `(0, 0, 3)`, `t = 1 + i 2^-52`: 41 refused, 40 given).
- **`c`.** Largest error in a library run `0.575 × 2^-50` (family mag46); in the 6.4 million emulated cases `4.64 × 2^-53 = 0.58 × 2^-50`, at `q = (0x1.866a52b353140p-5, 0x1.84feca62f3728p-2, -0x1.d7dda4f943c3ap-1, -0x1.684c94dc2e850p-2)`, axis `(-0x1.603b5c9abafa0p-2, 0x1.aa3fa0b8ab4b4p-1, -0x1.598105de90a10p-3)`, `c = 0x1.bb5595a631ca8p-1`. The promise of `2^-50` held with a margin of 1.7.
- **The angle, where the nearest candidate was written.** With no turns added, the largest error was 0.62 of `2^-49 / c` (no swing, `|w|` near `|p|`); 0.54 for random rotations; 0.13 for `c` between `2^-27` and `2^-10`. With turns added, the largest error was 0.57 of the whole bound in the families of angles held up to `2^52` (mag00 to mag52, rnd1e4, rnd1e8). Above about `2^53` the bound exceeds a whole turn and says little; there the answer was within a half turn and 1.0 unit in the last place of the angle held, in every case, to the largest double.
- **The top of the format.** Angle held `±0x1.fffffffffffffp+1023`, its neighbour, `2^1023`, with twists of both signs: finite, report 0, the angle held itself or its neighbour. "`rotation-not-held` does not arise" is true as far as I could push it. Reading the source: only `held = ±max` could round past the top in `whole-turn × turns`, and it does not.
- **A quaternion and its negative:** 20,000 of 20,000 bit for bit, and every second step of the chains is negated. **Lengths that are powers of two** (quaternion and axis, independently, up to `2^±500`): 20,000 of 20,000 bit for bit. Other lengths (3.7, 0.3): within the promise; 7,359 of 20,000 differ in a last place, as they may.
- **Followed.** Ten chains, each answer given back as the next `held`, the quaternion negated on every odd step, axis `(5, 10, -10)`: steps of ±2.9 for 25 steps (11.5 turns each way), ±3.1 for 2,000 steps, ±3.14 for 500 steps with a swing of 3.1, ±0.7 for 300 steps with swings of 1 and 2.5, `10^-3` for 7,000 steps with a swing of 3.14159 (`c = 1.3 × 10^-6`), and 2.9 for 100,000 steps (46,155 turns). At all 112,660 steps the candidate nearest the angle held was written and within its bound, and the angle arrived at the angle turned through (largest departure `8.5 × 10^-11` relative, in the chain with `c = 1.3 × 10^-6`, where the bound is `1.4 × 10^-9`).
- **Statuses** (58 hand-written calls, each policy, in `cases-s1.log` and `cases-s0.log`): right sizes; nothing asked (all arrays empty: success, nothing written); each of the five arrays one short, one long, a rotation long, empty; all empty but one: all `RotationBadSize`. NaN, +∞, -∞ in the first, a middle and the last place of each of `quaternions`, `axes`, `held`: all `RotationNonFinite`, including a non-finite angle held for a quaternion of nothing. A wrong size together with a non-finite number: `RotationBadSize`. In every refused call `out` and `reports` were untouched (checked against sentinels). A batch of five rotations with reports `0 3 5 6 3` writes each place its own.
- **Allocation**: 0 bytes consed by 100 calls of 1,000 rotations of every report, by 100 calls refused for size, and by 100 refused for a non-finite number, at both policies (`sb-ext:get-bytes-consed` around the calls).
- **The report numbers** exported are 5 (`rotation-no-twist`) and 6 (`rotation-no-axis`), as the contract's table has them.

## Findings

### 1. Defect: near a tie the farther candidate is written, and the tie's width grows with the angle held

**Promised.** "`out` is … the angle of the twist that is nearest the angle held"; "The angle written is within a half turn of the angle held, whatever that is"; "Where the angle held is exactly a half turn from two candidates, either may be written"; and the angle is "within `2^-49 / c`, and `2^-51` of itself besides". The only angles held set aside are those "past `2^52` turns" (`2.8 × 10^16` radians).

**Measured.** With the quaternion `(1, 0, 0, 0)` and the axis `(0, 0, 1)` the twist's angle is exactly 0, `c` is exactly 1 (written `0x1.0000000000000p+0`), and the candidates are the exact multiples of 2π. Library output, report 0, both policies:

| Angle held | Written | Exact nearest candidate | Its distance from held | Written's distance from held | Error | Bound |
| --- | --- | --- | --- | --- | --- | --- |
| `0x1.c6bf5269c3db4p+49` = 1000000000853942.5 | `0x1.c6bf5269c3d9ap+49` = 1000000000853939.25 | 1000000000853945.6054 (`k` = 159154943227805) | 3.1054 | 3.25: past a half turn by 0.1084 | 6.3554 | 0.4441 |
| `0x1.04c62a945e95ap+52` = 4587586257807706 | `0x1.04c62a945e956p+52` = 4587586257807702 | 4587586257807708.9347 | 2.9347 | 4.0: past a half turn by 0.8584 | 6.9348 | 2.0373 |
| `-0x1.9f4877bef58bcp+42` = -7134508940246.184 | `-0x1.9f4877bef654ep+42` = -7134508940249.326 | -7134508940243.0429 | 3.1407 | past a half turn by 9.85 × 10^-4 | 6.2832 | 0.00317 |
| `0x1.ab41b09886feap+5` = 53.40707511102649 | `0x1.921fb54442d18p+5` = 50.26548245743669 (8 turns) | 56.548667764616278 (9 turns) | π less 1.47 × 10^-15 | past a half turn by 3.43 × 10^-15 | 6.2832 | 2.69 × 10^-14 |

With a general rotation, from the family e15: `q = (0x1.0c96d60d87e84p-1, 0x1.43ed037e68564p-2, 0x1.caa682c0bffb0p-2, -0x1.d372eefdd60c2p-1)`, axis `(0x1.617e859098750p-3, -0x1.8e5369cd0fcf8p-2, -0x1.372a1c5bbf8dep-1)`, held `0x1.c6bf5269545b9p+49`: written `0x1.c6bf52695459f p+49` (that is `0x1.c6bf52695459fp+49`), `c = 0x1.5365904c2e45dp-1`, report 0. The angle is 6.391 from the candidate nearest the angle held; the bound is 0.444. In each such case what is written is a candidate of the twist to its bound; it is the wrong one.

**How often**, random rotation and axis, angle held uniform in one binade, 5,000 library cases each: none in the binades sampled from `2^0` to `2^42`; then

| Angle held in | `2^43` | `2^44` | `2^45` | `2^46` | `2^47` | `2^48` | `2^49` | `2^50` | `2^51` | `2^52` | `2^53` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Farther candidate written, of 5,000 | 2 | 3 | 6 | 8 | 16 | 27 | 51 | 103 | 248 | 465 | 337 |
| Largest error over bound | 1515 | 485 | 282 | 193 | 86 | 49 | 24 | 12.6 | 6.5 | 3.0 | 1.7 |

and 948 of 60,000 (1.6 %) for angles held in `[10^15, 10^15 + 10^6]`, the size the contract names among its own edges, with the error up to 14.4 times the bound. From `2^54` the bound is itself more than a whole turn and hides it. At small sizes it needs an angle held placed within rounding of the tie: 6,954 of the 30,000 "tie" cases and 4,479 of the 20,000 half-turn cases (many of the latter are exact ties, such as a twist of π with `held = 0`, where either answer is right; I did not count those apart).

**How wide.** Over all runs the angle written was never past a half turn from the angle held by more than 0.52 of the promised bound; for angles held above `2^30` that was at most 1.01 units in the last place of the angle held. So the answer is always a candidate within a half turn *and about a rounding of the angle held*; what fails is "nearest", "within a half turn, whatever that is", and the error bound read against the nearest candidate.

**Why** (read from the source; consistent with the measurements, not separately proved): the turn count is `nearest-whole((held - angle) / whole-turn)`. The subtraction rounds by up to half a unit of the angle held; the divisor is the double nearest 2π, low by `2.449 × 10^-16`, which moves the quotient by `3.9 × 10^-17` of itself; and the quotient rounds. Together that is a fraction of a turn of about `ulp(held) / 2π`, and any angle held that close to a tie is decided by rounding. Nothing after the rounding looks at which candidate is in fact nearer.

**What would settle it.** Either the code or the page. Code: after the turns are chosen, form the remainder `held - (angle + turns × 2π)` with the product taken without rounding (2π as two doubles, an error-free product) and move one turn where the remainder is past a half turn; the window then shrinks toward the angle's own bound. Page: say that the answer is a candidate within a half turn *and a rounding of the angle held*, that within that of a tie either may be written, and that the error bound is against the candidate written. As it stands, "exactly a half turn" names a set that for doubles is little more than `w = 0` with `held = 0`.

### 2. Contract: `c` is written above one

**Promised:** "`cos(σ / 2)`, which says how much of the rotation is about the axis"; "Where the rotation is about `â` alone there is no swing and `cos(σ / 2)` is one"; `c` within `2^-50` of exact.

**Measured** (library, report 0). `q = (0x1.1d54325874b37p-11, 0x1.9d34484d3d124p-2, -0x1.e439a04e7bae0p-5, 0x1.52f956be1f3fep-1)`, axis `(0x1.5da3469090698p-1, -0x1.99bba42ecfb94p-4, 0x1.1ed3b407aacdap+0)`, held 0: angle `0x1.91f1d729bb0ecp+1`, **`c = 0x1.0000000000002p+0`** (`1 + 2^-51`). The exact `c` is below one (it is one to the 25 digits I printed). Also `q = (0, 0x1.174414fc24b24p-1, 0x1.001611f372d6ep-1, -0x1.4f1a3dedcffd6p-1)` with the axis equal to its vector part: `c = 0x1.0000000000001p+0`, where the exact `c` is exactly 1.

`c` was above one in 15,084 of 120,000 rotations with no swing (family axial2), 3,368 of 30,000 (axial) and 128 chain steps; never by more than `2^-51`, so the `2^-50` holds. But a caller who takes the swing from it, `σ = 2 acos(c)`, gets NaN for about one swing-free rotation in nine, and the page does not warn of it. Either clamp at one (the exact value never exceeds it) or say that `c` may pass one by a rounding.

### 3. Contract: `rotation-no-twist` withholds `c`, and its threshold is not an argument

Under report 5 "the two places are written as not numbers". The angle is rightly withheld; `c` is not undetermined there. It was computed, it is within `2^-50` of exact, and it is the one number that tells the caller *how* nearly the axis is turned over (`2^-27`, or nothing at all). The source forms `c` and then discards it (`one-twist!`, the `unless (> c twist-least)` line). A general-purpose caller steering away from that configuration wants it.

`CONTEXT.md`, Numbers: "A tolerance is always an argument, in the units of what it is compared with, and the contract names the comparison." `2^-26` is a tolerance on `c`, fixed in the source (`twist-least`). The contract names the comparison and gives a reason for the number (half the places), but a caller for whom `2^-49 / c` at `c = 2^-30` (`2 × 10^-6` radians) is plenty cannot have the angle. `CONTEXT.md` says a contract that departs from a convention says so; this one does not say it departs.

### 4. Note: the stated accuracy of `p` is exceeded; the promise is not

The contract explains the bound by "the angle of a vector `(w, p)` of length `c |q|` known to `2^-51 |q|` in each number". In the emulation (bit-exact with the library for `c`; `p` itself is not observable) the largest error of `p` as formed was `4.03 × 2^-53 |q| = 1.008 × 2^-51 |q|`, at `q = (0, 0x1.1675cb7cd567cp-2, 0x1.886c6fe00a450p-4, 0x1.2b696dfa3bce0p-4)`, axis `(0x1.d30cbe9ae4429p-3, 0x1.491916ab0012dp-4, 0x1.f630f30e0d348p-5)`, computed `p = 0x1.1802e2bee858bp+0` in the quaternion divided by its largest number. That is the largest of 6.4 million random cases, so the true maximum is higher. `p` goes through three quotients, three products, two sums, the axis's length and a last quotient; `2^-51 |q|` is not a bound of that. The promised `2^-49 / c` has room for it (largest measured 0.62 of it). The sentence should say "to about" or give the real figure.

### 5. Note: a docstring claim that is false

`one-twist!`: "The quaternion and the axis are each divided by their largest number, which is exact, so every number after is of ordinary size." Division by a number that is not a power of two rounds (1/3). The second half is true, and nothing rests on the first: the contract says only "divided by its largest number". This is from reading; the 7,359 of 20,000 last-place changes under lengths 3.7 and 0.3 are consistent with it but also include the rounding of the scaled inputs.

### 6. Note: a report's description left behind

The docstring of `rotation-no-rotation` and the row for report 3 in batch 11's table both read "From `log!` and `normalize!`". `twist!` gives it too, and batch 13's own table says so.

### 7. True and not promised

Each measured; none is in the contract, and a caller could want to rely on any of them.

- **A quaternion and its negative give the same bits**, not only "one answer" (20,000 of 20,000). Lengths that are powers of two likewise.
- **The mirrored problem is not bit-symmetric.** Negating the axis and the angle held negates the angle exactly in 17,687 of 20,000 cases; the rest differ by a rounding, within the promise, and one took the other candidate at a large angle held (finding 1). Inferred cause: the second branch of `angle-of` is not odd in `p`.
- **The exact tie writes `+π`:** `q = (-0, 0, 0, ±1)`, axis `(0, 0, 1)`, `held = ±0` gives `0x1.921fb54442d18p+1` in each case tried.
- **The angle is never written as minus zero** (0 of 1,090,113 given).
- **A small twist is not held to its own size.** The bound is absolute, `2^-49 / c`; for tiny twists the relative error measured reached `1.1 × 10^-4` (family small, vector part in a random direction against the axis) and `4 × 10^-16` with no swing (family axial). `log!` promises a small rotation as many places as a large one; `twist!` does not, and through a dot product cannot always; the page could say so.
- **No allocation**, as batch 11's rules say of every call.
- **`out` cannot be `held`.** `out` is two doubles a rotation and `held` one, so "gives back each answer as the next call's `held`" is, for a batch, a copy of every second number. The page names no aliased pair for this call, and with right sizes none is possible; it could say that in a line.

## What I could not test

- **Worst cases, rather than large samples.** Every bound was tried on hundreds of thousands to millions of cases built to stress it, not proved. The margins measured: `c` 1.7; the angle's first part 1.6; with turns 1.75.
- **Other platforms.** The angle rests on this SBCL's arctangent (2.6.10, Windows). The contract's assumption (the arctangent of a number at most one within two units) was not measured separately; the angle's bound was measured directly instead. An emulation with Python's arctangent gave different bits for the angle in 455 of the given cases, so the two are not the same routine and nothing about the angle was taken from emulation except with the twist's angle exactly zero.
- **Arrays that are not simple arrays of the declared types, displaced arrays, and calls from several threads.**
- **The tests, the planted defects and the rosters** the contract says the batch has: I was given none.
- Angles held were sampled per binade, not swept; binades `2^1` to `2^29` were sampled only at every sixth. The turn count with the twist's angle exactly zero was emulated at 34 sizes of 20,000 angles each (first farther candidate at `2^42`, 2 of 20,000) and agrees with the library table above.

## Files

All in `[the review's folder]`: `emu.py` (emulation and references), `gen_cases.py`, `gen_cases_b.py` (the cases; `cases-a.txt`, `cases-b.txt`), `run-cases.lisp`, `extra.lisp` (the driver; set `REVIEW_CASES=cases-b` for the second file), `check_results.py` (the checks), `search_c.py`, `search_tie.py`, `meaning.py`, `show.py`; logs `cases-s1.log`, `cases-s0.log`, `casesb-s1.log`, `casesb-s0.log`; library results `results-a-{0,1}.txt`, `chain-a-{0,1}.txt`, `results-cases-b-{0,1}.txt`; checker output `check-1.out`, `check-b.out`; searches `search_c_11.out` to `search_c_16.out`.
