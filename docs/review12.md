> **This is the reviewer's report as it was written, kept as the review record of batch 12.**
> The reviewer was given an export of the commit, the contract and the reference texts, and
> none of the library's tests, records, earlier reviews or reasoning, and wrote its own tests
> against its own references. Nothing below this note is the library's author's, and
> nothing was changed but this: the path of a folder on the machine it ran on appears once,
> and is written here as `[the review's folder]`. The reviewer's files are kept outside the
> repository. [The answers](batch12a.md) say what was done about each finding.

**Findings: 3 defects in the code (1 real, 2 minor), 6 defects in the contract, 5 observations.**
**Most serious: `jacobian!` writes six NaNs under status `RotationSuccess` and report `rotation-given` for a vector whose length rounds to the smallest number the format has (e.g. `(4.94e-324, 0, 0)`).**
**Test files (all in `[the review's folder]\`): `driver.lisp`, `run0.lisp`, `run1.lisp`, `run2.lisp`, `struct.lisp`, `ref.py`, `gen.py`, `gen2.py`, `check.py`, `check_run2.py`, `claims.py`, `nothold.py`, `extra.py`, `denorm_search.py`.**

# Review of batch 12: the Jacobians (`jacobian!`, `jacobian-inverse!`, `matrix!`)

## What was reviewed and how

The subject is the last part of `src/rotation.ct` (from "The Jacobians" to the end) against the section "Batch 12: the Jacobians" of `docs/rotation.md`. I read only the export under `review-b12\lib`, plus Solà et al. pages 14-15 to confirm the cited equations (140-147, 150, 151 match what the contract says of them).

**Reference, built by me (`ref.py`), Python `decimal` and `fractions` only.**
- π to 1300 digits by Machin's formula in integers; sine and cosine by their Taylor series after reduction modulo 2π.
- Working precision is 70 significant digits after the point of the angle, however large the angle (up to 380 digits at the top of the format).
- `b` (below an angle of 1) from its own series summed to convergence. `c` (below 1) as `(sin h − h cos h)/sin h`, with the numerator from the series `Σ (−1)^(k+1) 2k h^(2k+1)/(2k+1)!`. This uses no Bernoulli numbers, so it is independent of the library's coefficients.
- `matrix!` and `rotate!` are checked in exact rationals, with no error at all.
- Self-checks of the reference:
  - `sin² + cos² − 1` is at most 1.6e-79.
  - It agrees with the platform's sine and cosine to the double's rounding at nine arguments up to 1e300.
  - Reference `J · J⁻¹ − I` is at most 8.3e-80 · m.
  - The reference formula against a derivative taken by central differences (see "The meaning") differs by at most 4.9e-52.
- One error of mine, corrected: the first pass carried a huge angle to only 70 significant digits, which is wrong above about 1e25. Every figure below is from the corrected pass.

**Runs (all through `run-review.ps1`):**

| Run | What | Size |
| --- | --- | --- |
| `run0` | probe | 55 calls |
| `run1` | main | 163,904 single-rotation calls: 63,654 `jacobian!`, 68,914 `jacobian-inverse!`, 29,836 `matrix!`, 1,500 `rotate!` |
| `run1` at `-Safety 0` | same cases | every output bit and report identical to safety 1 |
| `run2` | extras | 6,500 calls |
| `struct` | statuses, order, refusals, batches, allocation | 59 checks passed, 0 failed |

The cases in `run1` were:
- random directions with lengths log-uniform over 1e-320 to 1.6e308;
- ordinary angles 0 to 30, and small angles 1e-12 to 2;
- both sides of 1 to six ulps, on the axes and in general directions;
- π, 3π, 5π to six ulps;
- 2πk for k = 1 to 1e15, at ±8 ulps and at relative offsets 2^-1 to 2^-52 on both sides;
- 5,500 angles straddling `m = 2^20`, down to a relative 1e-9 of the threshold;
- a 20³ grid of zeros, minus zeros, denormals and tiny numbers;
- a 13³ grid of mixed magnitudes from 5e-324 to the largest double;
- every power of two along z;
- quaternions of every scale, including products at the bottom and top of the format, and a 12⁴ grid.

## Findings

### Defects in the code

**1. `jacobian!` writes NaN and reports `rotation-given` when the vector's length rounds to the smallest denormal.** Certain; identical at both safety levels.

- *Contract:* every status but success writes nothing; report 0 means "the answer is written"; each number is within `2^-46 (1+θ) min(1,θ)` plus one unit of the smallest number. At `v = 0` the matrix is the identity, and next to zero it must be the identity to within one unit.
- *Code:* `half = 0.5 * angle` rounds to zero (ties to even) when `angle` is 2^-1074. Then `sine = 0` and `a = sine * (sine / half)` is `0 * (0/0)`, which is NaN. Float traps are off, so nothing is signalled. The NaN reaches all six off-diagonal numbers, including those whose exact value is 0. The non-inverse branch has no finiteness check on the way out.
- *Reproducer:* `jacobian!` on `(4.9406564584124654d-324, 0, 0)`, side 0 or 1. Status `RotationSuccess`, report 0, out = `(1, NaN, NaN, NaN, 1, NaN, NaN, NaN, 1)`.
- *Extent:* exactly the vectors whose computed length is one unit: `(±d, 0, 0)` and `(±d, ±d, 0)` and their permutations, with `d = 2^-1074` (18 vectors, with either sign of a zero). `(2d, 0, 0)` and `(d, d, d)` are right. This was 97 of the calls in `run1`.
- `jacobian-inverse!` is not affected in its numbers: it writes the identity there. It does form the same `0/0` (`wide`), which escapes only because NaN compares false against 2^20.

**2. `jacobian-inverse!` reports `rotation-not-held` although every exact number of the matrix can be held: an intermediate overflows where the answer does not.** Certain; minor, since it needs an angle within a factor of two of the top of the format.

- *Contract:* "It is not held where a number of it is too large to hold."
- *Code:* `wide = half / sine` is formed first and `C = 1 − wide · cos(half)` after. `(θ/2)/sin(θ/2)` can pass the top while `(θ/2) cot(θ/2)` does not.
- *Reproducer (axis vector, so the angle is exact):* `v = (0, 0, 1.7518681352427867d308)`, side 0. Report 1, nine NaNs. The exact largest number of the matrix is 0.9019 of the largest double; the exact `(θ/2)/sin(θ/2)` is 1.0251 of it; `sin(θ/2) = 0.4753`.
- *Extent:* 10 of 500 random axis vectors with θ between half the largest double and the largest double (`run2`, tag `top-axis`). The other 490 were right: 100 not held with an exact number too large, 390 given with report 4.
- The same shape exists for a general direction: `C` alone can be above the top while `C (n_y² + n_z²)` and `C n_x n_y` are not. I did not isolate one, because the rounded angle there is already a different angle (see finding 5).

**3. `jacobian!` reports `rotation-not-held` for every vector whose length rounds above the largest double, though no number of its answer is large.** Certain as behaviour. It is a code defect if report 1 means what the reports table says, otherwise a gap in the contract (see finding 4).

- *Contract:* report 1 is "A number of the answer, as the arithmetic rounds it, is too large to hold... Each call says when". The `jacobian!` section never says when.
- *Code:* the angle `most * root` overflows and the nine numbers are blanked. The exact Jacobian there has numbers no larger than about 1.
- *Reproducer:* `v = (1.7d308, 1.7d308, 0)`. Report 1, nine NaNs. Another: `(5e-324, 1.7976931348623157e308, 1.0378986153331002e308)`, whose exact largest number is 0.75.
- *Extent:* 710 calls in `run1`, all of this kind; no other `jacobian!` call reported 1.
- The source's own docstring for `rotation-not-held` says "a number *on the way to* the answer", which describes the code; the contract's table says "a number *of* the answer".

### Defects in the contract

**4. The `jacobian!` section does not say when it is not held** (see finding 3). Batch 11's `exp!` has the sentence ("not held only for a vector whose length, as the arithmetic rounds it, is above the largest double"); batch 12's `jacobian!` has none, and the table promises "each call says when".

**5. `jacobian-inverse!`: "not held where a number of it is too large to hold, which needs an angle near the top of the format" is not the code's condition.** The corrected `nothold.py` sorted the 1,008 not-held reports of `run1` against the exact matrix:

| Count | Kind |
| --- | --- |
| 90 | An exact number is too large: the report is right |
| 196 | Length of the vector above the largest double, and an exact number too large (or not finite) |
| 514 | Length of the vector above the largest double, but every exact number can be held (508 with exact `C` below the top, 6 with `C` above it and its products with the axis below) |
| 208 | General direction with θ about 1e307 to 1.6e308, every exact number holdable and exact `C` holdable |

- The last row arises because the angle as rounded is a different angle many turns from `|v|`, and its `C` overflows. Example: `v = (−2.026760426444833e307, 6.783384188274082e307, 3.005166777855389e307)`, exact largest number 3.57e307, report 1.
- The contract says for `exp!` that an angle above 2^50 "is known to no better than a turn"; it says nothing of the kind for the inverse. There, above roughly 2^52, the report, `m` and the numbers all rest on the rounding of the angle.
- The sentence should state the condition the code has (the angle as rounded, or `C` as computed) and say that above that size the report is of the rounded angle.

**6. `rotation-near-whole-turn` is given at every angle above about 2048 radians, whole turn or not.** The contract defines it by `m > 2^20` with `m = (θ/2)²/sin²(θ/2)`, and the code does exactly that: none of 19,196 reports 4 and none of the 5,500 threshold cases mismatched the exact `m`, down to a relative 1e-9 of 2^20. But `m ≥ (θ/2)²`, so it passes 2^20 for any θ > 2^11.
- *Example:* `v = (0, 2214.844128371627, 0)` is 705.007 π, a half turn, as far from a whole turn as an angle can be (`sin(θ/2) = 0.99994`). It is reported 4, with `m = 1.17 · 2^20`.
- The contract's words ("grows without limit toward a whole turn", "the angle is near a whole turn" in the source's docstring) do not say this. Either the name and description should say "or the angle is large", or the test should be on `sin(θ/2)` relative to the angle's rounding.

**7. The layout departs from the conventions page without saying so.** `CONTEXT.md`, *Space*: "a matrix held in an array is held by columns, as in the sister library", and its preamble says "a contract that departs from one says so". Batch 12 holds matrices "a row after a row" (and the code does: `out[1]` is row 0, column 1; checked by the finite-difference test, whose transposed control fails). The contract states the row order but does not flag the departure, and the two pages now disagree.

**8. "Within `m` times the Jacobian's own bound for its place" is ambiguous.** It does not say whether the diagonal's `2^-52` and the unit of the smallest number are also multiplied by `m`. The code passes under both readings (worst ratios below), so this is wording only, but a reader cannot tell which is promised.

**9. The sentence explaining the promise overstates it.** "The part of the Jacobian that is not the identity ... is held to as many places at `10^-9` as at one."
- This is not true of the diagonal, whose departure from one is `b θ² (…) ≈ 1e-19` at θ = 1e-9 and sits wholly under the `2^-52` allowed.
- It is not true of the symmetric part off the diagonal (`b [v]²`, of order θ²/6), which is held only against a bound proportional to θ.
- What is held relative to the angle is the matrix minus the identity as a whole, which the skew part dominates.
- A consequence the text gets slightly wrong: under this promise the written form of `b` already suffices off the diagonal for θ above about 2^-6. The hand-over at 1 is a comfortable choice, not a derived one as "derived above" in *Where it is read* suggests.

### Observations

**10. The bound is reached exactly at the bottom of the format.** Example: `v = (2d, 3d, 4d)` (printed `[1e-323, 1.5e-323, 2e-323]`), where an off-diagonal number is written one whole unit from exact, with ratio 0.99999999999992 because of the tiny relative part. An emulation of the code's arithmetic over all integer triples up to 40 units (`denorm_search.py`) found no error above 1.0 unit, so "one unit of the smallest number" holds with nothing to spare.

**11. Elsewhere the bound is loose.**
- Off the diagonal, the worst ratio for normal numbers is 0.016 (`jacobian!`) and 0.010 (inverse): the measured error is about `2^-52 (1+θ) min(1,θ)`, sixty times inside `2^-46`.
- On the diagonal the worst is 0.25, which is the half-ulp of a number near one against `2^-52`.

**12. The claims about the series hold, loosely** (`claims.py`).
- The typed coefficients equal `(−1)^n/(2n+3)!` for n = 0..8 and `|B_2n|/(2n)!` for n = 1..12, the latter against Bernoulli numbers from my own recurrence.
- The highest powers are θ^16 and θ^22, as stated.
- The first term left out is 2^-62.8 (b) and 2^-64.4 (c) of the sum at θ = 1. The claim is "below 2^-54"; each series carries a term or two more than the claim needs.
- Loss of the written forms, measured with Python's sine and cosine in units of 2^-53 of the value:

| Angle range | `b` written | Contract `12/θ²` | `c` written | Contract `24/θ²` |
| --- | --- | --- | --- | --- |
| [0.99, 1] | 6.9 | 12.2 | 25.4 | 24.5 |
| [0.1, 0.11] | 622 | 1200 | 2585 | 2400 |

  The `c` figure is a hair over the contract's; immaterial. "Under four places at θ = 1" holds for `b` (2.8 bits); `c` loses 4.7 bits there. The series forms stay at about 3 roundings throughout.
- Which form is used: emulating both forms in doubles and matching the library's bits for `(0, 0, t)`, the library matches the series at 1−3, 1−4 and 1−5 ulps and the written form at 1+3 to 1+6 ulps. At 1 and 1±1, 1±2 ulps the two forms give the same bits, so the exact hand-over point cannot be seen from outside. Both sides are within the bound (ratio at most 0.008).

**13. `J_l` is bit for bit the transpose of `J_r`** (30,375 `jacobian!` pairs and 30,154 inverse pairs), and `J_l(v)` is bit for bit `J_r(−v)` (1,500 pairs each). This is stronger than the contract says.

**14. An empty batch with a bad side returns `RotationBadSide`.** This is consistent with the stated order, and is recorded because it is a choice. The empty array given as both input and output raises nothing, as the rules allow.

## What was tested and held

**Numerical promises, worst ratio of error to bound** (`check.py`, corrected pass; no bound broken in any call that reported 0 or 4):

| Call | Place | Worst ratio | Where |
| --- | --- | --- | --- |
| `jacobian!` | diagonal | 0.2499 | θ = 4.8e-8 |
| `jacobian!` | off-diagonal, normal numbers | 0.0157 | θ = 0.0096 |
| `jacobian!` | off-diagonal, denormal | 1.0 (0.99999999999992) | `(2d, 3d, 4d)` |
| `jacobian-inverse!` | diagonal | 0.2499 | θ = 2.4e-6 |
| `jacobian-inverse!` | off-diagonal, normal numbers | 0.0102 | θ = 2.7e-4 |
| `jacobian-inverse!` | off-diagonal, denormal | 1.0 | same vector |
| `jacobian-inverse!` near whole turns | any | 0.0038 | θ = 2π + 1 ulp region, m = 2.6e30 |
| `jacobian-inverse!`, strict reading (only the relative part times m) | any | 0.99999999999992 | same denormal vector; 0.25 otherwise |
| `matrix!` | diagonal | 0.41 | \|q\| ≈ 23 |
| `matrix!` | off-diagonal | 0.20 | |

Other ratios:
- At both sides of 1: at most 0.008.
- At π, 3π, 5π: at most 0.0064.
- For `matrix!`, the terms for products at the bottom of the format were never approached (ratios below 1e-147).

**Reports and statuses.**
- `rotation-near-whole-turn` is given exactly when the exact `m > 2^20`: 0 mismatches.
- `matrix!` not-held (13,483 calls) was given exactly when an exact number rounds past the top, and never otherwise. No NaN or infinity was written under report 0 by `matrix!` or the inverse.
- Order of refusals: sizes before finiteness before the side, each alone and in combination. NaN, +∞ and −∞ in every place of a batch of three gave `RotationNonFinite`. Sides 2, 3 and the largest fixnum gave `RotationBadSide`.
- In every refusal `out` and `reports` were bit for bit untouched.
- Batches of 3,000 (zeros, overflowing lengths, whole turns, mixed scales) equal their single calls bit for bit, with reports in their places and the inputs unchanged.

**The meaning** (240 vectors below a half turn for all four matrices, 120 beyond it for `jacobian!`).
- Each column was compared with a central-difference derivative, in 110-digit arithmetic with step 1e-25, of `Log(Exp(v)⁻¹ Exp(v+δ))` (right), `Log(Exp(v+δ) Exp(v)⁻¹)` (left), `Log(q Exp(δ))` and `Log(Exp(δ) q)`. No Jacobian formula is used in this. The library is within its bound of that derivative, worst ratio 0.247 (`jacobian!`) and 0.239 (inverse).
- Second order: `|Exp(v+δ) − Exp(v) Exp(Jδ)| / |δ|²` with the library's `J` is at most 0.079 at `|δ| = 2^-20` and 0.079 at `2^-40`. For the inverse, `|Log(q Exp δ) − v − J⁻¹δ| / |δ|²` is at most 0.331 at both. The quotient is constant, so the residual is second order.
- Control: with the library's matrix transposed, the same quotient is at least 42 and 4.4e7 (`jacobian!`), 6.2e4 and 6.5e10 (inverse). The test sees a wrong side.

**The table of composition and action** (100 unit quaternions, the library's `matrix!` against finite differences in the same arithmetic). All five rows hold to 1.1e-15 absolute, which is the rounding of a double quaternion and matrix: `R(b)ᵀ`, `I`, `−R(q)[x]`, `R(q)`, `−R(q)`.

**`matrix!` and `rotate!`** (1,500 pairs, quaternions of length 1e-3 to 1e3, not unit).
- `rotate!` against the exact formula under its own bound: 0.25.
- Library matrix times the vector (exact product) against `rotate!`, under the sum of both bounds: 0.22. The two are the same formula for any length.

**Allocation.** 0 bytes consed over 200 calls of a batch of 500, on every path of the three calls: both sides, not-held, near-whole-turn, bad size, not finite, bad side. Measured with `sb-ext:get-bytes-consed`; a control that conses showed 32,752.

**Safety 0.** All 163,904 results are bit-identical to safety 1.

## What could not be tested, and why

- **Accuracy at very large angles.** The bound exceeds the size of the numbers once θ passes about 2^46 for `jacobian!`, and much sooner for the inverse (m ≥ θ²/4). The promise is vacuous there, and I only checked reports and finiteness.
- **The hand-over angle to the last bit.** The two forms agree in bits within two ulps of 1 (observation 12).
- **The platform assumption** (sine and cosine within one ulp) was not measured on its own, only through the results. My loss figures for the written forms use Python's libm, not SBCL's.
- **The threshold of report 4 at the last ulp of `m = 2^20`.** Tested to a relative 1e-9; the contract does not promise more.
- **Aliasing errors.** Batch 12 names no pair, and an output of nine numbers per rotation can share a length with an input only when both are empty, which was tested.
- **Allocation by any measure finer than bytes consed, other float rounding or trap modes, and threads.**
- **A negative or non-fixnum `side`.** That is a type matter at the Lisp boundary, not in the contract.
