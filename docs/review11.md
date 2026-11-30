> **This is the reviewer's report as it was written, kept as the review record of batch 11.**
> The reviewer was given an export of the commit, the contract and the reference texts, and
> none of the library's tests, records or reasoning, and wrote its own tests against its own
> references. Nothing below this note is the library's author's, and nothing was changed but
> this: the path of a folder on the machine it ran on appears twice, and is written here as
> `[the export]` and `[the review's folder]`. The reviewer's files are kept outside the
> repository. [The answers](batch11a.md) say what was done about each finding.

# Review of batch 11: rotations (`exp!`, `log!`, `compose!`, `normalize!`, `rotate!`)

Reviewer's record, 2026-11-30. Independent and adversarial: written from the contract (`docs/rotation.md`, section "Batch 11"), the conventions page (`CONTEXT.md`) and the code (`src/rotation.ct`, `src/scaled.ct`) as exported to `[the export]\lib\`. The library's own tests, batch record and planted-defect rosters were not read; neither was `tools/plants.py`. No other implementation of these functions was read.

## Summary

| Kind | Count | Numbers |
| --- | --- | --- |
| Defect in the code | 1 | 2 (and 6, on one of its two readings) |
| Defect in the contract (a promise no code could meet, or a sentence that is false, ambiguous or missing) | 6 | 1, 3, 4, 5, 6, 7 |
| Observation | 6 | 8 to 13 |

The most serious is finding 1: **the promises of `exp!` and `compose!` are stated without exception, and within rounding of a half turn the sign of the whole quaternion written is decided by rounding, so the vector part comes out as the negative of the one promised.** Ordinary inputs meet it, for example a quarter turn about `(0.6, 0.8, 0)` composed with itself.

Everything else that was promised held on every case tried. The worst ratios of error to bound are under "What held".

## What was reviewed, and how

**The references.** All in `ref.py`, from Python integers and `fractions.Fraction` only.

- `compose!`, `rotate!`: the contract's formulas in rational arithmetic, exact.
- `normalize!`: `q / |q|` with the square root taken by integer square root to 330 bits.
- `exp!`: `cos(θ/2)` and `sin(θ/2)/θ` as power series in `θ² = x² + y² + z²`, which is an exact rational. No square root enters, so the reference is relative at any angle however small. Above `θ = 6` the angle is a 330-bit square root, reduced by a 700-bit `π` (Machin's formula, summed here). Good to better than `2^-250` relative.
- `log!`: `2 atan2(|u|, w) / |u|`, with the arctangent found by Newton's iteration on `w sin α − |u| cos α = 0` against the same sine and cosine series, to `2^-280` relative. This is the contract's formula evaluated directly, not the exponential inverted.
- Self-checks of the reference (`python ref.py`): `sin² + cos² = 1`, `sin(π/6) = 1/2`, `atan2(1, √3) = π/6`, a 60 degree and a `7π` exponential, all to `2^-280` or better.
- `identities.py` checks in exact rationals that the reference formulas apply `b` first in `a b`, keep lengths, turn the x axis toward the y axis about z, and give `i j = k`.

**The cases** (`gen.py`, `search.py`, seeded). They are stored as 64-bit patterns in `cases-*.txt`, with the family of each case in `tags-*.txt`. Every case went through the library in one long batch per call and again alone, and the two had to agree to the bit (`run-cases.lisp`). The library's answers were written as bit patterns (`out-*.txt`) and checked in exact arithmetic (`verify.py`, results in `verify-*.txt`).

| Call | Cases | Families |
| --- | --- | --- |
| `exp!` | 98,525, plus 1,000,000 vectors below the smallest normal number checked in Lisp rationals against `x/2` | zero and minus zero; a grid and random vectors of subnormal numbers; angles at `2^-1022 … 2^1` with three neighbours each side, including `2^-600` and `2^-10`; random angles from `2^-1020` to `4π`; many turns to `2^48`; `kπ` for 19 values of `k` to `2^30 + 1` with four neighbours each side, on an axis and in random directions; vectors searched so that the exact length and the length as the arithmetic takes it lie on opposite sides of `π`, `3π`, `5π`, `101π`; the largest doubles, and vectors searched to have a length just below the largest double; mixed magnitudes across the whole format |
| `log!` | 99,364 | the zero quaternion; scalar only and vector only at both ends of the format; a subnormal grid; random unit; random scaled over `2^-1070 … 2^1020`; each number at its own magnitude; `|w|` at `2^-50` of the largest number and its neighbours, at five scales; `w` within 40 places of `|u|` (the arctangent's branch); vector parts from `2^-8` to `2^-1070` of the scalar part |
| `compose!` | 204,087 | random unit; scaled; mixed; like magnitudes; conjugate-proportional factors (where the bound is tightest); huge; tiny; 72 from a hill climb on the exact ratio |
| `normalize!` | 220,402 | as `log!`, plus 48 from a hill climb |
| `rotate!` | 224,060 | unit, scaled and huge quaternions; huge and subnormal vectors; a vector along the axis; 48 from a hill climb |

**The runs.**
- `run-cases.lisp` at safety 1 and at safety 0 (`run-cases.log`, `run-cases-s0.log`): 1,167 checks in each beside the numerical cases, none failed. The thirteen output files are identical byte for byte between the two policies.
- `repro.lisp` (`repro.log`) runs each finding's minimal input.
- Toolchain as printed: SBCL 2.6.10, `COALTON_ENV=release`.

**The checks that need no numerical reference:**
- every array of every call, one array at a time, at ten wrong lengths;
- five kinds of non-finite number at every position of every input of a batch of three;
- that each refusal left `out` and `reports` untouched, and that inputs are unchanged;
- aliasing, and empty batches;
- each report where the contract places it;
- `normalize!` in place against out of place, to the bit;
- allocation over 20,000 calls of 64 rotations.

## Findings

**1. `exp!` and `compose!`: within rounding of a half turn, the quaternion written is the negative of the one promised.** *Contract defect; certain.*

What the contract says:
- `exp!` writes `± (cos(θ/2), (sin(θ/2)/θ) v)` "with the sign that makes the scalar part not below zero", and each number of the vector part is within `2^-50 (1 + θ) min(1, θ)` of exact.
- `compose!` writes the product "with the sign that makes its scalar part not below zero", and "each number is within `2^-51 |a| |b|` of exact".
- Neither promise has an exception. The convention section covers only a scalar part that is *exactly* zero.

What the code does: it takes the sign from the scalar part it computed. Where the exact scalar part is within the arithmetic's reach of zero, the computed one can have the other sign. Every number of the vector part is then the negative of the promised one: an error of twice its size against a bound of about `10^-15`. The written quaternion is the same *rotation* to within the bound; it is the promise about *numbers* that is not met.

Reproducing inputs:
- **`compose!`, a quarter turn about `(0.6, 0.8, 0)` with itself.** `a = b = (0.7071067811865476, 0.4242640687119285, 0.5656854249492381, 0)`. The exact product of these doubles has scalar part `−4.71·10^-17`, so the promised answer is `(4.71e-17, −0.6000000000000001, −0.8000000000000002, 0)`. Written: `(0.0, 0.6000000000000001, 0.8000000000000002, 0.0)`, report 0. Error 1.2 and 1.6; bound `2^-51 = 4.4·10^-16`.
- **`compose!`, minimal.** `a = (1 + 2^-52, 1, 0, 0)`, `b = (1 − 2^-52, 1, 0, 0)`. Exact product `(−2^-104, 2, 0, 0)`, promised `(2^-104, −2, 0, 0)`; written `(0.0, 2.0, 0.0, 0.0)`.
- **`exp!`, length just below `π`.** `v = (1.109614523049917, 2.9391087103620483, 0)`, with `|v|² − π² = −7.5·10^-16`. The promised vector part is `+(sin(θ/2)/θ) v = (0.3532…, 0.9355…, 0)`. Written: `(1.6081226496766366e-16, −0.35320127253990025, −0.9355473590771313, −0.0)`. The length as doubles take it is the double above `π`.
- **`exp!`, the other way.** `v = (−1.4148338855322724, 0.5014515406334287, 2.7597818446093476)`, exact length above `π` (`|v|² − π² = +1.1·10^-15`). It is written with the vector part along `+v/θ` where the promise is along `−v/θ`.
- **`exp!` at many turns**, where the reach is wide because the angle is known only to its own rounding. `v = (−4.751086764835481e13, −2.5947892792664074e13, −2.219072891977296e12)`, `θ ≈ 5.4·10^13`. Exact `cos(θ/2) = −7.2·10^-4`, computed `+9.1·10^-4`, vector part negated. Error up to 1.75 against a bound of 0.048.

How often:
- 95 of 760 random-direction vectors of nominal length `kπ`;
- 46 of the 48 searched vectors;
- 7 of 18,000 *random* vectors of 4 to `2^48` radians;
- none of 44,000 random vectors below `4π`.

Taken up to the sign of the whole quaternion, every one of these cases is inside the bound (worst ratio 0.13).

No arithmetic in doubles can meet the promise as written: the sign of `cos(|v|/2)` for `|v|` within rounding of `π` cannot be decided from a rounded length. The contract already says as much for `log!` ("depends on the sign of a number that is noise").

Recommendation:
- State both promises up to the sign of the whole quaternion where the exact scalar part is within the scalar part's own bound of zero.
- Consider giving `exp!` and `compose!` the report `log!` has, so a caller can tell a half turn's quaternion from one whose sign means something.
- Widen `CONTEXT.md` ("where the scalar part is zero the contract says which") and the convention bullet in `rotation.md` from "exactly zero" to "zero within the arithmetic's reach".

**2. `normalize!`: a negative scalar part that underflows when divided by the largest number loses its sign, and the vector part is written with the wrong one.** *Code defect; certain.*

The contract says `normalize!` "divides each quaternion by its length, with the sign that makes its scalar part not below zero", that "each number is within `2^-51` of exact", and that "no quaternion of finite numbers is too large or too small for it".

The code takes the sign from `w / length` after `w = w0 / most`. Where `|w0|` is below `2^-1075` of the largest number, that quotient is `−0.0`, which is not below zero, so nothing is negated.

- `normalize!(−5e-324, 4, 0, 0)` writes `(−0.0, 1.0, 0.0, 0.0)`. Promised: `(0 after rounding, −1, 0, 0)`. Error 2 in the second number.
- `normalize!(−1e-200, 1e150, 2e150, −3e150)` writes `(−0.0, 0.2672612419124244, 0.5345224838248488, −0.8017837257372732)`. Promised: the negative of that vector part.
- The two calls then disagree with each other. `log!` of that quaternion itself writes `(−0.8396…, −1.6793…, 2.5189…)`; `log!` of what `normalize!` wrote gives `(0.8396…, 1.6793…, −2.5189…)`.
- 4,247 of 39,993 quaternions with each number at its own magnitude across the format.

`log!` does not have this: it takes the sign from `w0` itself, before dividing. Recommendation: `normalize!` does the same, a one-line change. The inputs that meet it are far from unit length in an unusual way, so the consequence is small.

**3. `log!` writes no rotation at all for a rotation below about `3·10^-162` radians, and the law `log(exp v) = v` fails there.** *Contract defect, with a one-line cause in the code; certain.*

The promise for `log!` is absolute, `2^-49` radians, and these answers are inside it. Three other statements do not sit with that:
- `exp!` promises relative accuracy ("a rotation of `10^-9` is held to as many places as a rotation of one").
- "How it will be checked" states the law "`log(exp v)` is `v` for `|v|` below a half turn".
- The text says of `log!` that no quaternion of finite numbers is too large or too small for it.

The code divides by the quaternion's largest number and then squares the vector part. Where `|u|` is below `2^-537.5` of the largest number, every square underflows to zero, the length is zero, and the branch for `u = 0` writes zeros with report 0.

- `log!(1, 1e-162, 0, 0)` writes `(0, 0, 0)`, report 0. Exact: `(2e-162, 0, 0)`.
- `log!(1e100, 1e-80, 0, 0)` writes `(0, 0, 0)`. Exact: `(2e-180, 0, 0)`.
- `exp!(2e-162, 1e-162, 0)` writes `(1, 1e-162, 5e-163, 0)`, correctly; `log!` of that writes `(0, 0, 0)`.
- In the runs, `log(exp v)` was exactly zero for 4,823 nonzero `v`, the largest of length `3.56·10^-162`.

Above the threshold the logarithm is relative: 1.8 units of `2^-52` of the vector's length at worst. Where only some squares underflow the answer is still right, because the length's error cancels in `angle / length`.

Recommendation, one of:
- Say that `log!` is absolute and returns zero below `2^-537` of the largest number, and bound or remove the law.
- Take the vector part's length the way `one-exp!` takes its angle (its own largest number times the root of the scaled squares), which removes the underflow.

**4. `compose!` and `rotate!`: the bounds have no term for underflow.** *Contract defect; certain. Low consequence.*

"Within `2^-51 |a| |b|` of exact" and "within `2^-49 |x| (1 + |q|²)` of the formula's exact value" are purely relative. They therefore promise an exact answer wherever a product falls below the smallest double. `exp!`'s promise has the term ("and one unit of the smallest number the format has besides"); these two do not.

- `compose!((1e-162, 0, 0, 0), (1.5e-162, 0, 0, 0))` writes `(0, 0, 0, 0)`. Exact scalar part `1.5·10^-324`; bound `6.7·10^-340`.
- `rotate!((0.5, 0, 0.5, 0), (5e-324, 0, 0))` writes `(5e-324, 0, 0)`. The formula's exact value is `(2.5e-324, 0, −2.5e-324)`; bound `1.3·10^-338`.
- 566 of 2,000 pairs of quaternions with numbers of `2^-600 … 2^-480` are outside the stated bound for this reason alone, as are all 1,000 subnormal vectors turned by a unit quaternion.
- In 20 `compose!` cases a negative scalar part that underflows is written as `−0.0` and the sign rule is not applied, the same mechanism as finding 2.

Recommendation: add a stated number of units of the smallest double to both bounds.

**5. `rotate!` reports `rotation-not-held` for a quaternion of length one and a vector whose turned image is an ordinary double; the reports table says that cannot happen.** *Contract defect (a false sentence and a missing one); certain.*

The table says of `rotation-not-held`: "No quaternion of length one, and no vector a caller could mean as an angle, ever meets it." The `rotate!` section does not say when it arises. The code forms `x + 2 (w t + u × t)`, and the doubling overflows first.

- `rotate!((0, 0, 0, 1), (1e308, 0, 0))`, a half turn about z: written NaN, NaN, NaN, report 1. Exact answer `(−1e308, 0, 0)`.
- The same at `(1.7976931348623157e308, 0, 0)`; held at `(8.9e307, 0, 0)`.
- 5 of 2,000 random unit quaternions with vectors of `2^900 … 2^1023` were not held although every number of the exact answer is a finite double's size. One, in hex: `q = (-0x1.14355b8f8e142p-1, 0x1.041fc51d66a22p-1, 0x1.05520f56659d0p-1, -0x1.bec40dc7db2f0p-2)`, `x = (-0x1.eae595fe60129p+1016, 0x1.787fa191d467ap+1023, 0x1.83731a22e8ca8p+1022)`.

The code is consistent with the report's own wording ("a number on the way to the answer is too large"); the table's sentence is what is false, for `rotate!`.

Recommendation:
- Say in the `rotate!` section that a vector with a number above half the largest double may not be held under a unit quaternion.
- Limit the table's sentence to the calls it is true of.
- Scaling the vector first would remove the overflow, at a cost the contract's "a formula with a bound" may not want.

**6. `exp!`: "not held only for a vector whose length is above the largest double" is off by rounding.** *Contract defect, or a code defect against it if the sentence is kept; certain. Low consequence.*

`v = (7.210198046389728e307, 1.6467638107662791e308, 0)`, in hex `(0x1.9ab4de135a220p+1022, 0x1.d5038f0e9f44ep+1023, 0)`. The exact length is below the largest double by 4 parts in `10^18`. The length as computed (`most * root-of-squares3(...)`) rounds to infinity, and the call writes NaN with report 1. Eight such vectors were found in 164 tries of a search aimed at them.

The converse, `(1.7976931348623157e308, 5e-324, 0)`, whose length is above the largest double, is held; "only" permits that.

Recommendation: "not held only where the length, as rounded, is above the largest double".

**7. The convention's sentence on a zero scalar part has no referent for three of the four calls it covers.** *Contract defect: ambiguous.*

"Where the scalar part is exactly zero, a half turn, it writes the one it computed, and says which that is." `exp!`, `compose!` and `normalize!` have no means of saying anything: their only report there is 0. Only `log!` reports a half turn. Either the sentence is about `log!` alone, or a report is missing (see finding 1's recommendation).

### Observations

**8. `log!` can write a vector longer than a half turn by rounding.** "Of length at most a half turn" holds for the exact answer. The numbers written are each within `2^-49` of it, and their length can exceed `π`.
- `log!(0, 1, 2, 3)` writes a vector whose exact length is `π + 1.0·10^-16`.
- The worst seen was `π + 5.8·10^-16`, at `q = (0, 9.023062174685424e-16, −6.725994484599232e11, 3.4951392851545868e16)`.
- A caller that tests `|v| ≤ π` in doubles will see it fail by a unit or two in the last place.

**9. A scalar part can be written as `−0.0`.**
- `compose!((−1, 0, 0, 0), (0, 1, 0, 0))` writes `(−0.0, −1.0, 0.0, 0.0)`.
- `normalize!(−0.0, 1, 0, 0)` writes `(−0.0, 1, 0, 0)`.
- `−0.0` is "not below zero", so the contract is met; a caller that reads the sign bit is not served.
- `log!` treats `−0.0` as zero and writes the vector along the vector part.

**10. What the contract leaves unsaid about the order of refusals, as measured.**
- The aliasing error is raised before the sizes are looked at: `compose!` with `out = a` and a wrong size throws.
- A wrong size and a non-finite number together give `RotationBadSize`.
- On "an output that is one of the call's inputs is the error … where the two can have one length": at length zero, `exp!`, `log!` and `rotate!` (with `out` the same empty array as `quaternions`) return `RotationSuccess`. `compose!`, and `rotate!` with `out` the same empty array as `vectors`, throw.
- Harmless. The sentence could say "one length above zero", or the three calls could check.

**11. The bounds have little or no margin in two places.**
- **`compose!`.** A hill climb reached 0.972 of `2^-51 |a| |b|` in 72,000 evaluations, at `a = (-0x1.c0bb644afccbbp-6, -0x1.98d7b0705a102p+6, -0x1.3f3e566ad16ddp+0, 0x1.fda6ce2f9fae2p-1)`, `b = (-0x1.43e08eb16affdp+5, 0x1.75f13689b1ac1p+1, 0x1.9490d5dfc0283p-5, 0x1.42a2ebb2503cap+1)`. The bound is the first-order bound of a four-term sum of products with Cauchy-Schwarz, so it should hold, with nothing to spare.
- **`exp!`.** The "one unit of the smallest number" is reached exactly by 50,346 of 2,999,976 numbers (1.7%) of vectors below the smallest normal number. Read from the code, one unit is the most: the half angle rounds by half a unit, the quotient by a place, the product by half a unit. None exceeded it.

**12. `exp!`'s bound says nothing above about `2^50` radians**, where `2^-50 (1 + θ)` passes one. The contract's prose explains why; the "Promised" line could say so in as many words. What is written there is still a unit quaternion: `| |q|² − 1 | ≤ 7.6·10^-16` over every case given, to `1.8·10^308`.

**13. Stale and loose text.**
- "How it will be checked" still lists "on both sides of the series's start" after the series was removed.
- The method as read (Solà, Deray and Atchuthan, appendix B, equations 132, 133, 136 to 138) matches the contract's formulas and handedness. The paper gives formulas only, so no comparison of structure is owed.

## What held

Worst ratio of error to the stated bound, exact, over all cases. "Up to sign" excludes finding 1's cases; "apart from underflow" excludes finding 4's.

| Promise | Worst ratio | Where |
| --- | --- | --- |
| `exp!` scalar part, `2^-50 (1 + θ)` | 0.144 | many turns, `θ ≈ 1.02·10^10`; 0.137 below `4π` |
| `exp!` vector part, `2^-50 (1 + θ) min(1, θ)` plus one smallest double, up to sign | 1.000 | subnormal vectors, exactly one unit (observation 11); 0.153 for normal numbers, in `0 … 4π` |
| `log!` each number, `2^-49` | 0.549 | `q = (-0x1.e3710e658a560p-16, -0x1.e135d09c8c861p-1, -0x1.f1b558fee0c3cp-5, -0x1.582b4c57c69edp-2)`, toward a half turn; 0.51 random unit; 0.18 at the arctangent's branch |
| `compose!` each number, `2^-51 |a| |b|`, up to sign, apart from underflow | 0.972 | hill climb (observation 11); 0.61 in 200,000 random |
| `normalize!` each number, `2^-51`, apart from finding 2 | 0.692 | hill climb; 0.618 random unit |
| `rotate!` each number, `2^-49 |x| (1 + |q|²)`, apart from underflow | 0.629 | hill climb, `|u| ≈ 2^7`; 0.324 random |

Also held, on every case:

- **Reports.**
  - `log!`'s `rotation-half-turn` agreed with "`|w|` no more than `2^-50` of the largest number", compared exactly in rationals, on all 99,364 quaternions. That includes the threshold and its neighbours at five scales. The vector is written there, within the bound, with the sign the quaternion's own `w` gives.
  - `rotation-no-rotation`, with NaN in every number, for every zero quaternion with any signs of zero.
  - `rotation-not-held` never came from `log!` or `normalize!`. From `compose!` it came only where a number of the exact product is too large. From `exp!` and `rotate!` it came as findings 5 and 6 describe.
- **Scalar part not below zero** in every quaternion written (`−0.0` apart, observation 9).
- **Statuses and refusals.** 1,167 checks:
  - wrong lengths and non-finite numbers, both leaving `out` and `reports` as they were;
  - `RotationOutputAliased` for `compose!` with `out` either factor and for `rotate!` with `out` the vectors, with nothing written;
  - `compose!` with `a` and `b` the same array is allowed;
  - `normalize!` in place equals out of place to the bit;
  - empty batches succeed.
- **Batches.** One call of 18,525 to 224,012 rotations agrees to the bit with each rotation alone.
- **Conventions.** Scalar part first; `i j = k`; `a b` applies `b` first; a positive angle about z turns x toward y.
- **Laws, as measured.**
  - `exp(log q)` against `q / |q|`: 0.29 of `2^-49` at worst, up to sign within reach of a half turn.
  - `log(exp v)` against `v` less whole turns, to `2^20`: 0.154 of `2^-49 (1 + |v|)`.
  - `log(exp v)` below a half turn: 1.5 units of `2^-52 |v|`, outside finding 3.
- **Allocation.** 0 bytes over 20,000 calls of 64 rotations, for each of the five calls and for a refused call, in a batch that meets every report. The instrument's control (a call that conses 16 bytes) read 327,520.
- **Safety 0** gives the same bits as safety 1 in all thirteen output files.
- **The platform**, in passing: `sin(h) = h` and `cos(h) = 1` for 200,000 subnormal `h`.

## What could not be tested, and why

- **The bounds as theorems.** Ratios below one on about 850,000 cases and a hill climb are evidence, not proof. `compose!` at 0.972 and `exp!` at exactly 1 leave no room for a platform or compiler that rounds differently (fused multiply-add would change both).
- **`exp!` above `2^60` radians** against a reference. The bound is above `2^10` there and says nothing; only the report, the unit length and finiteness were checked.
- **The arctangent's two units in the last place** as an assumption on its own. It was not measured apart from `log!`, whose promise held with it.
- **Allocation on the error path.** A thrown `RotationOutputAliased` was not measured.
- **Other platforms and builds** of the sine, cosine and arctangent; arrays that are not simple arrays of doubles; concurrent calls.
- **The library's own tests, rosters and planted defects**, by the rule of this review.

## Files

All in `[the review's folder]\`:
- `ref.py` (references and their self-checks), `identities.py`
- `gen.py`, `search.py`, `search3.py` (cases)
- `run-cases.lisp` (the runner and the checks without a numerical reference)
- `verify.py` (the exact comparison)
- `repro.lisp` (the findings' inputs)
- Logs: `run-cases.log`, `run-cases-s0.log`, `repro.log`, `verify-*.txt`
- Data: `cases-*.txt`, `tags-*.txt`, `out-*.txt`
