> **This is the reviewer's report as it was written, kept as the review record of batch 14.**
> The reviewer was given an export of the commit, the contract and the reference texts, and
> none of the library's tests, records, earlier reviews or reasoning, and wrote its own tests
> against its own references. Nothing below this note is the library's author's, and
> nothing was changed but this: the path of a folder on the machine it ran on appears
> twice, and is written here as `[the review's folder]`. The reviewer's files are kept
> outside the repository. [The answers](batch14a.md) say what was done about each finding.

# Review of batch 14: `distance!`, `point-line!`, `point-plane!`, `line-line!`

Independent review, 2026-11-30, of `src/measure.ct` against `docs/measure.md` (sections *Conventions*, *How the arithmetic is done*, *Batch 14: distances*), with the status rules of batch 11 of `docs/rotation.md` and the rule of `CONTEXT.md` that every routine is tried from `2^-1074` to the largest input its promise allows. I had the export of one commit, no tests, no expected values and nothing from the author.

Saving this as `[the review's folder]\REPORT.md` was refused by the harness, so this message is the only copy. The scripts, case files and logs it cites are all in `[the review's folder]\`.

## Summary

| # | Severity | Call | Finding |
| --- | --- | --- | --- |
| 1 | defect | `point-line!`, `line-line!` | `measure-not-held` is written where every number of the answer, and the difference of the points, is a double: the offset from the line's own point to the foot or nearest point overflows on the way |
| 2 | contract | `point-line!`, `point-plane!`, `line-line!` (parallel) | The foot's bound, "`2^-50 r` and a rounding of `p`'s (`x`'s) own number", is exceeded by up to twice. It holds with a rounding of the foot as written |
| 3 | contract | `line-line!` | The bounds on `d`, `c₁`, `c₂` do not say which `k`. Read with the exact sine, as `k` is defined, the bound on the points is broken for sines under about `2^-54`. Read with `k` as written it held everywhere |
| 4 | contract | `point-line!` | `measure-given` is written with `d = 0` and a unit vector, where the offset is among the smallest numbers. The contract gives a zero distance only with `measure-no-gradient` |
| 5 | note | `point-plane!`, `line-line!` | `measure-not-held` where a number of the answer is under the top of the format by less than a rounding |
| 6 | contract | `line-line!` | A tolerance of zero takes as parallel directions that are not the same "to the last place": unit vectors differing in their last place, exact sines up to `1.43 × 2^-53` |
| 7 | contract | `line-line!` | The gradient the contract tells a caller to take from the two points written has an error of 0.028 in a measured ordinary case; the common normal the call has inside it is withheld |
| 8 | note | all | Wording: the report table against the sections; not numbers in a third place under the plane promise; a zero's sign in the parallel branch |
| 9 | note | `line-line!` | `measure-not-held` for lines a rounding from parallel and no tolerance happens among the smallest numbers too, with a representable answer. The contract allows it; a reader may not expect it |
| 10 | note | all | What a general-purpose caller is not given |

Nothing else broke. Statuses, their order, sizes, "writes nothing", batches against single calls, both compile policies, the plane promise, the parallel decision at the tolerance, and every numeric bound other than those in findings 2 and 3 held on every case, with the counts below.

## How it was measured

- **Exact references.** `ref.py` takes every input double as a `Fraction`. Feet and nearest points are rational and exact. Distances, sines and unit vectors are roots of rationals, taken by integer square root to a part in `2^230`. A difference of two points is taken as the doubles give it (`x - p` in doubles, then exact), as the contract states its promises. Each bound has `2^-1075` added, as the contract says. An error is held to its bound as an exact rational comparison. "Ratio" below is error over bound; above 1 breaks the promise.
- **The library, in Lisp.** `driver.lisp` reads cases as bit patterns, calls each one alone into arrays filled with 7 and 9, and prints the report and the output bits. It then calls every case of one call and one tolerance again as one batch and compares bits. 109,055 cases were run through the provided runner: 7 by hand (`t0.log`), 48,000 (`cases_a.txt`, `a1.log`), 61,043 (`cases_b.txt`, `b1.log`) and 5 (`cases_c.txt`, `c1.log`). The 48,000 and the 61,043 were run again at `-Safety 0` (`a0.log`, `b0.log`).
- **A float port for searching.** `ref.py` also holds my transcription of the four routines into Python doubles. It is a search tool only. On the 109,048 Lisp cases it was compared with, it agreed with the library in every report and every bit of every output. Searches with it (`search.py`, `targeted.py`, `kread.py`) ran 8.8 million generated cases against the exact references, and about 2.4 million targeted ones. Every class of finding below was then run in Lisp. Where a count comes from the port alone, it says so.
- **The cases** (`gen.py`):
  - ordinary numbers, and a whole problem scaled by `2^e` for `e` from -1100 to 1021;
  - every number drawn alone from the whole format, with `2^-1074`, a few units of it, `2^-1022`, `2^±511`, `2^±537`, the largest double, 0.9, 0.6, 0.5 and 0.4 of it and signed zeros mixed in one problem;
  - two points one place apart; points on a line and a hair off it, at every size and far from the origin;
  - directions of every length, along one axis, with one tiny and one huge number;
  - lines exactly parallel, parallel to within `2^-2` … `2^-1074`, meeting, skew, square to one another; coordinates of both signs near the top;
  - tolerances 0, -0, `2^-1074`, `2^-52`, `2^-50`, `2^-26`, `1e-12`, `1e-6`, `1e-3`, 0.5, 1, the largest double, and the sine written with one place either side.
  
  Three cases in ten had every third number set to a zero of either sign. Of the 61,043: 3,496 hold a number of exactly `±2^-1074`, 2,701 the largest double, and 1,098 both `2^-1074` and a number of `2^1000` or more.

## What held

**Statuses, sizes, order, writes nothing** (`api.lisp`; 637 checks at each compile policy, none unexpected).
- Sizes: for each call, either input, `out` and `reports` each wrong by -3 … +3; an empty first array with the rest sized for two; three measures against one. `MeasureBadSize` each time.
- Non-finite: `+∞`, `-∞` and a NaN at every place of each input of a batch of three give `MeasureNonFinite`.
- Order: a size fault with a non-finite number gives `MeasureBadSize`; a non-finite number with a tolerance of -1 gives `MeasureNonFinite`.
- Tolerances `+∞`, `-∞`, NaN, -1, `-2^-1074`, `-1e-300` and the largest double negated give `MeasureBadTolerance`, and `MeasureBadSize` when a size is wrong too. Tolerances 0, -0, `2^-1074`, 1, 2 and the largest double succeed.
- Under every status but success, `out` and `reports` were bit for bit as before, including the measures before the bad one.
- Four empty arrays succeed, and with a bad tolerance return `MeasureBadTolerance`.
- The report constants are 0, 1, 2, 3, 4.

**Batches and compile policies.** In the two large runs, 2,627 batch calls covered all 109,043 cases: no report and no bit differs from the single calls. The `-Safety 0` logs are identical to the `-Safety 1` logs, line for line.

**Reports**, in the two large Lisp runs:

| Call | Given | Not held | No direction | No gradient | Parallel |
| --- | --- | --- | --- | --- | --- |
| `distance!` | 23,769 | 1,589 | – | 1,669 | – |
| `point-line!` | 20,895 | 2,690 | 1,590 | 2,047 | – |
| `point-plane!` | 23,527 | 2,125 | 1,540 | – | – |
| `line-line!` | 13,359 | 1,963 | 2,011 | – | 10,269 |

Every `measure-not-held` and `measure-no-direction` wrote a NaN in every place. No NaN and no infinity was written under `measure-given` or `measure-parallel`, and under `measure-no-gradient` only in the unit vector. `measure-no-direction` was written exactly where a direction was three zeros.

**Bounds, largest ratio seen** (Lisp runs and port searches together). "Normal" leaves out problems below about `2^-950`, where the added `2^-1075` is the whole bound; there, ratios reach 1.0000 at exact ties and never pass it.

| Call | Promise | Largest ratio, normal range |
| --- | --- | --- |
| `distance!` | `d` within `2^-51 d` | 0.68 |
| | `u` within `2^-51` | 0.60 |
| `point-line!` | `d` within `2^-50 r` | 0.53 |
| | `u` within `2^-50 r / d` | 0.29 |
| | `f` | finding 2 |
| `point-plane!` | `s` within `2^-50 r` | 0.51 |
| | unit normal within `2^-51` | 0.60 |
| | `f` | finding 2 |
| `line-line!` | `k` within `2^-50` | 0.63 |
| | `d` within `2^-49 r / k`, `k` as written | 0.23 |
| | `c₁`, `c₂` within `2^-48 r / k²` and a rounding of itself, `k` as written | 0.998 |
| | parallel: `d` as `point-line!` | 0.51 |
| | parallel: `c₂` | finding 2 |

These are measurements of samples, not proofs. The two `2^-51` bounds have a worst case, by my own count of roundings, of about four half-places, which is the bound itself (inferred, not measured). I did not construct an input that reaches it.

**Particular claims.**
- Two points that are one: `d` is `+0`, `measure-no-gradient`, `u` three NaNs (1,669 cases, with zeros of either sign and at the largest double).
- "A difference of one unit of the smallest number along an axis has that length exactly" held in every such case. `(2^-1074, 2^-1074, 0)` is written `2^-1074` and `(2^-1074, 2^-1074, 2^-1074)` as `2 × 2^-1074`, each within half a unit.
- `point-line!` with the point equal to `p`: the foot is `p` bit for bit, signs of zero kept.
- A point on its line in exact arithmetic and not in doubles: `d` within `2^-50 r` every time, under either report.
- `line-line!`, `k` never above one. The cut is reached: of 596,808 square pairs in the port, the product was above one before the cut in 74,505, at most `1 + 2^-51`.
- `line-line!`, `measure-parallel` exactly where `k` as written is no more than the tolerance, on all 23,628 pairs with a `k` written. With the tolerance at the `k` written (2,154 cases) parallel; one place under it (894) given; one place over it (1,340) parallel.
- `c₁` is `p₁` bit for bit under `measure-parallel`, every time.
- Directions exactly parallel as doubles (a power of two times, a whole multiple, the opposite sense) gave `k = 0` exactly every time.
- **The plane.** 32,615 Lisp cases had every third number a zero of either sign (8,953 / 8,448 / 8,318 / 6,896 by call), and about 2.5 million in the port. Every third number written was a zero, except the NaNs of a blanked answer and of a unit vector under `measure-no-gradient` (finding 8). The other numbers were held to the exact formulas with the same bounds as the rest, which with zero third numbers are the plane's.
- Signed zeros in every place of every input: nothing but zeros' signs changes.

## Findings

### 1. defect: `measure-not-held` where the whole answer is representable (`point-line!`, `line-line!`)

The foot is formed as `p + most * (u * step)` (`measure.ct` lines 164-166, 335-337, 359-364). The product is the offset from the line's own point to the foot. It can be past the top of the format while `x - p`, the distance and every number of the foot are doubles, when the line's point and the foot lie on opposite sides of the origin. The sum is then infinite and the answer is blanked.

The contract gives `measure-not-held` only "where `x - p`, the distance or a number of the foot is past the top of the format" (for `line-line!`: `p₂ - p₁`, the distance or a number of either point). It also says "a problem of numbers … near the top of the format, has the answer of the same problem at an ordinary size, where that answer is a double at all."

Run in Lisp, both compile policies:

| Call | Inputs | Written | Exact answer |
| --- | --- | --- | --- |
| `point-line!` | point `(0x1.8p+1022, 0x1.8p+1022, 0)`; line through `(-0x1p+1023, -0x1p+1023, 0)` along `(2, 1, 0)` | report 1, seven NaNs | `x - p = (0x1.cp+1023, 0x1.cp+1023, 0)`; foot `(1.1 × 2^1023, 0.05 × 2^1023, 0)`, nearest doubles `(0x1.199999999999ap+1023, 0x1.999999999999ap+1018, 0)`; `d = 1.75 × 2^1023 / √5`, nearest double `0x1.90b410d07f01ep+1022`. The offset along the line is `(1.05, 0.525, 0)` of the largest double |
| `line-line!`, tolerance 0 | first through `(-0x1p+1023, 0, 0)` along `(1, 0, 0)`; second through `(0x1.8p+1022, -0x1p+1023, 0)` along `(1, 1, 0)` | report 1, eight NaNs | `p₂ - p₁ = (0x1.cp+1023, -0x1p+1023, 0)`; the lines meet at `(0x1.cp+1023, 0, 0)`, `d = 0`, `k = √½` |
| `line-line!`, tolerance 0 | the first row as two parallel lines: first through `(0x1.8p+1022, 0x1.8p+1022, 0)`, second through `(-0x1p+1023, -0x1p+1023, 0)`, both along `(2, 1, 0)` | report 1, eight NaNs | `c₁ = p₁`; `c₂` and `d` as the first row |

The first two problems with every point divided by four are written `measure-given`:
- `point-line!` gives `d = 0x1.90b410d07f01fp+1020` and foot `(0x1.199999999999ap+1021, 0x1.99999999999a0p+1016, 0)`.
- `line-line!` gives `d = 0`, `c₁ = (0x1.c000000000002p+1021, 0, 0)`, `c₂ = (0x1.cp+1021, 0, 0)`, `k = 0x1.6a09e667f3bccp-1`.

Counts, by exact classification of every `measure-not-held` in the Lisp runs (`reclass_lisp.py`):
- `point-line!`: 181 cases with the offset past the top and the whole answer representable.
- `line-line!`: 211 in the skew branch, 24 in the parallel branch, and 10 more where the offset is within `2^-40` of the top.
- Port, general search: 1,709 of 2.2 million `point-line!` cases.

The reach is the top of the format only. It needs an offset above the largest double, so the line's point and the foot must each be above roughly a fifth of it, with opposite signs in one coordinate.

`point-plane!` does not have this: its offset `s n̂` is no longer than `|s|`, which is itself an answer.

### 2. contract: the foot's bound names the wrong number's rounding

Promised:
- `point-line!`: "each number of `f` within `2^-50 r` and a rounding of `p`'s own number".
- `point-plane!`: "… and a rounding of `x`'s own number".
- `line-line!` under `measure-parallel`: what `point-line!` promises.

Taking "a rounding" as half the spacing of doubles at that number, the bound is exceeded where the foot is in the next binade above `p` (or `x`) and `r` is small beside them. The sum's own rounding is half a place of the foot, which is twice half a place of `p`.

| Call | Lisp cases over the bound | Port, of 2.2 M each | Largest ratio |
| --- | --- | --- | --- |
| `point-line!` | 26 | 28 | 2.0000 |
| `point-plane!` | 164 | 227 | 1.96 |
| `line-line!` parallel | 55 | 48 | 1.90 |

The Lisp counts include cases the port search selected for confirmation, so they are not a rate; the port column is.

One, run in Lisp, `point-plane!`:
- point `(-0x1.32ec7367c079ap-5, 0x1.fff9e8c9d1037p+1, -0x1.9c46ab5b9bc54p-1)`;
- plane through `(-0x1.349a84d94f03ap-5, 0x1p+2, -0x1.9c1561192e5bcp-1)` with normal `(0x1.17353b62cdc82p-1, -0x1.fa226da1e4b48p-2, -0x1p+0)`;
- the foot's second number is written `0x1.0000000023dfbp+2`, and its error against the exact foot is `4.3546e-16`;
- `r = 4.669e-4`, so `2^-50 r = 4.15e-19`; half a place of `x`'s second number, which is just under 4, is `2.2204e-16`;
- the bound is therefore `2.2246e-16`, and the error is 1.957 of it;
- half a place of the foot as written, just over 4, is `4.4409e-16`.

With "a rounding of the foot's own number as written" in place of `p`'s or `x`'s, the bound held on every case: largest ratio 1.0000 (exact ties), never above. `line-line!`'s own points are already promised that way ("a rounding of itself"). The arithmetic is as good as the format allows here; the sentence is what needs changing. The contract should also say what "a rounding" is: half a place, or a place.

### 3. contract: which `k` the `line-line!` bounds are in

"`d` within `2^-49 r / k` and each number of `c₁` and `c₂` within `2^-48 r / k²`". `k` is defined two paragraphs above as the exact sine `|v₁ × v₂| / (|v₁| |v₂|)`. The tolerance clause says "`k` as written". The bounds say neither. `k` as written is only within `2^-50` of the sine, so below that the two readings part by any factor.

Measured (`kread.py`, port, 150,000 pairs reported given and not exactly parallel):
- Read with `k` as written, nothing breaks.
- Read with the exact sine, 327 break the bound on the points, by factors up to `1.8e16`. The largest exact sine among them is `4.44e-17 = 2^-54.3`.
- For sines of `2^-54` and above, no pair broke either reading (largest ratio 1.0000).

One, run in Lisp, tolerance 0: first line through `(0, 0, 0)` along `(3, 1, 0)`, second through `(0, 1, 0)` along `(0x1.8000000000001p+1, 1, 0)`.
- Exact sine `4.44e-17`; exact meeting point about `(2.03e16, 6.76e15, 0)`.
- Written: `measure-given`, `d = 0`, `c₁ = c₂ = (0x1.cccccccccccccp+53, 0x1.3333333333332p+52, 0)`, about `(1.62e16, 5.40e15, 0)`, `k = 0x1p-54 = 5.55e-17`.
- The points are a fifth of their size from the exact ones. With `k` as written the bound is `2^-48 / k²`, about `1e18`; it holds and carries no information.

The contract says as much in words ("the promise below says how little is known of where"). It should say "`k` as written" in the bound. It should also say plainly that with a tolerance of zero and a sine near `2^-53`, the points written have no correct places while the report is `measure-given`. A caller's only guard is to pass a tolerance, or to read `k`.

### 4. contract: `point-line!` writes `measure-given` with a distance of zero

Lisp: point `(4 × 2^-1074, 2^-1074, 0)`, line through the origin along `(3, 1, 0)`.
- Written: report 0, `d = +0`, foot `(4 × 2^-1074, 2^-1074, 0)`, `u = (0x1.43d136248490ep-2, -0x1.e5b9d136c6d96p-1, 0)`.
- The exact distance is `2^-1074 / √10`, which rounds to nothing. The written `d` is within the bound.
- `u` is right: the point `(4, 1, 0)` on the same line writes the same `u`, with `d = 0x1.43d136248490dp-2`.

The contract has a zero distance in one place only: "`d` is zero, the report is `measure-no-gradient`, `f` is written and `u` is not numbers". It defines `u = (x - f) / d`. A caller that takes `measure-given` to mean `d > 0` divides by zero. Either the contract says a given distance may be written as zero with its unit vector where the offset is among the smallest numbers, or the call reports it.

972 of the `point-line!` cases in the two large Lisp runs are of this kind. In 32 of them a coordinate is above `2^-1000` and only the offset `x - p` is tiny. `distance!` cannot do this: its `d` is never below its largest difference.

The converse is in the contract and held: `measure-no-gradient` with an exact distance above zero, where the scaled offset across the line is nothing in doubles.

### 5. note: `measure-not-held` within a rounding under the top

- `point-plane!`, Lisp: point `(0x1.ffffffffffffcp+1023, 0x1.b7ce32cd56f88p+998, 0)`, plane through the origin with normal `(1, 0x1.b7ce32cd56f8bp-26, 0)`: report 1. The exact signed distance is under the largest double by 0.049 of its last place, and the foot is tiny.
- Port, same construction: of 400,000 points whose largest number is zero to eight places under the largest double, 8,658 were not held with the exact signed distance at or under the largest double. The farthest was 0.86 of a place under. The same construction for `distance!` and `point-line!` gave none of 400,000 each.
- `line-line!`, Lisp (`cases_c.txt` cases 1 and 2): a nearest point whose exact number is under the largest double by less than a part in `2^50` is not held.
- The other side also happens and is harmless: a length above the largest double by less than half a place is written as the largest double and `measure-given`.

The rotations' table says "as the arithmetic rounds it"; this page's table does not.

### 6. contract: what a tolerance of zero takes as parallel

"A tolerance of zero takes as parallel only lines whose directions, each brought to length one, have a cross product of nothing: the same direction or its opposite, to the last place." The first half is what the code does. The second half is not the same thing: the cross product of two unit vectors that differ in their last places can round to nothing.

Port, 363,414 pairs of directions one or two places apart, tolerance 0:
- 28,695 taken as parallel;
- 25,127 of those not parallel exactly;
- in 2,169 of those, the two unit vectors as the call forms them differ in bits;
- the largest exact sine taken as parallel was `1.43 × 2^-53`.

One, run in Lisp: directions `(0x1.52b84eaca2e1ep-1, 0x1.417dad864eed0p-2, 0)` and `(0x1.52b84eaca2e1ep-2, 0x1.417dad864eed1p-3, 0)`. Report `measure-parallel`, `k = 0`; exact sine `0.617 × 2^-53`; unit vectors `(0x1.ce8e3b721c654p-1, 0x1.b70714d61f369p-2, 0)` and `(0x1.ce8e3b721c654p-1, 0x1.b70714d61f36ap-2, 0)`.

This is within "`k` within `2^-50`". The sentence should say "a cross product that rounds to nothing".

### 7. contract: the gradient "which `distance!` gives from the two points written"

"Where `d` is above zero it is the unit vector `(c₁ - c₂) / d` … which `distance!` gives from the two points written." Each point is known to a rounding of itself at best, so the difference of the two has no more places than `d` over a place of the points.

Lisp, tolerance 0:
- first line through `(0x1.0ffe404f40cb2p+28, 0x1.e6bbc7d119789p+29, 0x1.cd5f722c1e32cp+29)` along `(0x1.6167b0181cffep-1, 0x1.08cf841c20c86p-1, -0x1.89a31dfd6b83cp-2)`;
- second through `(0x1.0ffe404b85839p+28, 0x1.e6bbc7d06bdc9p+29, 0x1.cd5f722c7d938p+29)` along `(-0x1.cd351f29cb722p-1, -0x1.8ef4151960c00p-6, -0x1.9ca1cd5653910p-4)`;
- points about `2^30` from the origin, lines `1.883e-6` apart, `k = 0.72`.

`line-line!` writes `d = 1.8830603820275759e-06` (exact `1.8830603820179616e-06`). `distance!` of the two points written gives `1.8630623350248078e-06` and the unit vector `(0.0960, -0.7038, -0.7038)`; the exact one is `(0.0999, -0.6760, -0.7301)`. That is an error of 0.028 in a number of a unit vector, and 1% in the distance, from a call whose own `d` is right to eleven places.

The call holds the common normal `n̂` to about a rounding over `k`, whatever the distance from the origin (inferred from the source and from the accuracy of `d`), and does not write it. A caller that wants the gradient should be told to form `v₁ × v₂` itself and sign it, or be given it.

### 8. note: wording

- The report table gives `measure-not-held` as "a number of the answer is too large to hold". The sections add the difference of two points, and the source's docstring says so. The table should.
- The plane promise says every third number written is zero, "of a unit vector" included. Under `measure-no-gradient` the unit vector's third number is a NaN, as are all places of a blanked answer. The promise should except places written as not numbers.
- `line-line!` under `measure-parallel` with `p₁ = p₂`: `c₂` is written `+0` where `p₂` has `-0` (Lisp: points `(0, -0, 0)` and `(0, -0, -0)` give `c₂ = (0, 0, 0)`), where `point-line!` of the same point and line writes `p` bit for bit. In every other case the parallel branch's `d` and `c₂` were bit for bit the port's `point-line!` (10,269 cases).
- `measure-no-gradient`'s docstring in the source omits batch 15's parallel directions, which the table has. That is right for now.
- I found no branch that cannot be reached and no false comment in the source. The header comment, "its size is multiplied back at the end, once", is the place of finding 1.

### 9. note: not held among the smallest numbers, a rounding from parallel

Lisp, tolerance 0: first line through the origin along `(1, 2^-1074, 0)`, second through `(0, 4 × 2^-1074, 0)` along `(1, 0, 0)`. The lines meet at `(4, 4 × 2^-1074, 0)`. Written: report 1, eight NaNs. `k` is `2^-1074` and the parameter along the first line is `1 / k`, past the top.

The contract allows it ("which lines within a rounding of parallel and no tolerance may be"), and its bound there is wider than the format. 321 of the Lisp cases are of this kind, all with an exact sine at or under `2^-50`; none above. A reader of "numbers near `2^-1074` … have the answer of the same problem at an ordinary size" may not expect a report that says a number is too large.

### 10. note: what a general-purpose caller is not given

- The parameter of the foot along its line, and of each nearest point along its line. The call computes them; a caller that wants them divides a difference of points by a direction and loses places doing it.
- The common normal of two lines, signed (finding 7).
- Any statement about arrays that overlap. The sizes make an output the same array as an input impossible except for empty arrays, and the rotations' aliasing error has no counterpart here. One sentence would settle it.
- A tolerance above one is accepted and takes every pair as parallel. That follows from the contract; it could say so.

For batch 15: its fixed `2^-26` is compared with a sine formed as `k` is here, so findings 3 and 6 will apply to it in the same words. Its `measure-no-gradient` for parallel directions wants the same "as written".

## What I could not test

- Allocation, and anything about time.
- That overflow gives an infinity and not a signalled error in a caller's own Lisp image. In the runner's image no call signalled; I did not set floating-point traps myself.
- Other processors or compilers, where a multiply and an add might be fused. The port's agreement is for this SBCL 2.6.10 on this machine.
- The contract's "How it is checked" section, `batch14.md`, the rosters and the planted defects: none is in the export.
- The bounds as theorems. The table above is the largest ratio over samples.
- Arrays that are not simple arrays of doubles, and batches larger than 15,000 measures.
- The reference texts were not needed and were not opened; the references are derived from the definitions in the contract.
