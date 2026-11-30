# The first fix batch: what the consumer's reviews of batches 6 to 10 found

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It waits for the first consumer's
second review. Version 0.11.1.

The library's first consumer reviewed batches 6 to 10 with exact references of its own:
Sturm chains for the feet, rational intervals for everything else, and families that
reached the corners of each promise. Batch 7 was accepted. The other four each had a term,
and three of the four terms were one mistake made in three places. This batch answers every
term and correction, and fixes that mistake where it is made rather than where it showed.

## The one mistake

**A product, or a length, was formed as a double on the way to an answer, and for some
input that double was too small to be a normal number while the answer was not.** A number
that small has few places, so the answer came out with few, or as nothing. The first tests
did not see it because no fixture was that small and the scale sweep stopped at 2^-1020 with
inputs that were still normal; the reviews saw it because their families went to the ends.

| Where | What was formed too early |
| --- | --- |
| The ellipse's `curvature-radius!`, the derivative in the angle | The sine times a factor of ordinary size, before the scales that bring it into range |
| The ellipse's `tangent!`, the turning with a radius | `a sin θ` as one number, before it was divided by a small length |
| The parabola, all three calls | The axis's length, and the distance from the focus, as one number that a unit vector was then divided by |
| The parabola's `curvature-radius!` | Half the parameter, before the division by `f` |
| The spline's `end-shape!` | The turn over the first leg's length, before the weight over the length |

Reordering each by hand would have been the third time: batch 10 had already reordered one
of these for control points above 2^520, and the review found the same routine wrong from
the other side. So the order is no longer chosen.

**What was done.** `internal/scaled` has had, since the spline modules, a way to take a
double apart into a fraction between a half and one and a power of two, and to put one
together again with a single rounding. It now has the arithmetic in between: `times`,
`over`, `times-split` and `over-split`, which multiply and divide such pairs, and
`direction`, which gives a vector's unit vector and its length as such a pair, made from
the vector's two numbers brought to a size near one and never by dividing by the length.
The shared `length-of`, which returned the rounded length, is gone. The six routines above
are rewritten on these: every length, sine and cosine is a pair until a number is written,
and each number written is a product of fractions with the exponents added, put together
once.

**The sweep that would have caught it.** Every entry of the scale sweep is now also run at
six scales from 2^-1074 to 2^-1030, where its inputs are too small to be normal and are
still exact wherever the scaling has not rounded them. Nothing is declared of those runs but
that none is wrong. Of 28 entries, 25 have inputs with few enough places to be run there; of their 128 runs, 21 are exact, 31 have a right value itself too small to be normal, and 76 are refusals of something beyond the format. Each module's own tests have fixtures at the same
sizes, held to exact arithmetic: the reviews' reproducers and more.

## Each review, and its answer

### Batch 6, `held-foot!` and `follow-foot!`

**T1, a held foot's enclosure can miss its foot. Fixed.** At the cusp of the evolute as a
double, `(21/5, 0)` on radii 5 and 2, a least foot asked from 0.05 was written at 2.64 × 10^-5
with a bound of 2.17 × 10^-5, and the foot is at 0. The walk's last step ended with the
equation within its error and no change of sign, and the code took the foot to be between
the step's ends and divided by the slope shown on the step, which is not the slope beyond
it. Now a step that ends so is not a bracket: the walk goes on from its far end, and an
angle at which the equation is within its error is judged by the slope there. The foot is
written within twice `(|E| + e0) / g` of it only where the slope is shown to stay above
`g / 2` over that whole distance, by the terms the walk already carries; otherwise the
point is unresolved. That is the review's own second remedy, and it covers the pass the
review read as having the same shape and could not make fail. The contract's sentence
changed with the code. At the cusp the answers are now unresolved or hold the foot, from
nine angles, with the point at the cusp and a little inside it. A foot's bound, where the
equation is within its error, is twice what it was.

**C1, the order of refusals. Fixed in the code.** A number that is not finite among the
ellipse's own six, with a kind that is none, was refused as a bad kind. The kinds are now
asked last, after the ellipse is accepted, in both calls, and the contract says so.

**C2, what an unanswered point writes. The contract corrected,** for the whole module, as
batch 7's review proposed: one section, "Where there is no answer", and each table's row
now says the places are written as not numbers.

**The note on folds. The contract now says which.** At an angle given within the slope's
error of a fold, the call answers the fold it can enclose there. It does not walk on to a
foot or a second fold that a stretch on one side would have, because whether the angle is
on a stretch cannot be told.

**The removed plant. The roster and batch 6's record corrected.** The argument is now the
review's: persistence holds by the slope's bound integrated across the window, which gives
`ρ' (3g'/4 - Δ) ≥ ρ' g'/2`, and not by the slope being half as large. "It changes no
report" is replaced by what is true, that it makes none false. "Four times the room" is
replaced by what was measured, and by whom: the reviewer's worst error was 0.235 of the
bound on the clean source and 0.035 under the plant.

### Batch 7, `foot-derivatives!`: accepted

**C1, the wording.** As above, for the module.

**The two runner rules. Both written and built.** The guide and the runner's own text say
that a roster's `TESTS` must name the tests of every call that runs a planted line; this
batch's roster for the shared arithmetic names the tests of every module that uses it. And
a chosen run now prints the pass marks of the roster that its tests do not print.

### Batch 8, `curvature-radius!` and `tangent!` of the ellipse

**T1, a tiny angle's derivatives underflow on the way. Fixed, with the promise kept as
written.** At 5 × 10^-324 and at ±10^-300 the derivative of the radius in the angle and the
tangent's derivative in a radius were off by parts in ten thousand, or written as zero.
Both routines are rewritten as above. Inside the sizes promised, at nine angles from the
smallest number there is to a quarter turn less 10^-12, on nine ellipses at the corners of
those sizes, every number given is within its bound, and an angle is refused only where a
number of its answer is beyond the format, which the tests now check against the exact
value. A plant that multiplies the sine in early, and one that forms `a sin θ` as one
number, are in the roster and are caught.

### Batch 9, the parabola

**T1, a subnormal axis or step from the focus makes the unit vectors wrong. Fixed at the
shared helper.** With an axis of `(3, 7)` of the smallest numbers, a derivative of the
residual was 15 parts in a hundred off. Unit vectors are now made from the scaled
components, and `f` and `|X - F|` are pairs. Axes of `(1, 1)`, `(3, 7)`, `(300, 401)`,
`(-5, 2)` and `(0, 1)` of the smallest numbers, and points that near a focus, are fixtures.

**T2, the derivative of the radius in a subnormal parameter. Fixed.** The parameter is taken
apart before it is halved. The review's `-7.06 × 10^-320` is a fixture.

**Changed with it.** A tangent needs only the axis's direction and the size of `1 / f`. It
is now given for a focus too far from the vertex for `f` to be one number, and for a
parameter too far out for the radius of curvature to be held; both were reported not held.

### Batch 10, `end-shape!`

**T1, the curvature where the turn over the first leg's length is subnormal. Fixed.** The
review's case, a second leg of `12346` of the smallest numbers beside a first of
`3 × 2^-32`, was 2.65 times its bound and is a fixture, with a steeper one. The plant that
restored batch 10's old order is replaced by one that forms the turn over the length
first, and it is caught.

The review measured that a first leg too short to be normal is rightly not held, since
the direction's derivatives are beyond the format, and that is unchanged.

## What the rewrite cost, and how that was found

**It allocated.** The first build of the rewritten routines consed from 36 to 150 bytes for
each point, angle or end, where each had been nothing, and the allocation tests refused it. On the pinned
compiler a number put together from a fraction and an exponent was boxed where it was held
in a name and used more than once, or passed on to another of the helpers, and so was a
helper that put two together. The routines are written so that neither happens: a helper
moves only the smaller of two numbers, and a value needed more than once waits in a place
of the output until the numbers made from it are written. All six are at 0 bytes a call
again, at both safety policies. The rule is in the guide.

## What was measured

Both complete checks, on the final tree.

| | |
| --- | --- |
| The ellipse's shape | 54 ellipses and nine more at the corners of the sizes, 853 angles, 1,693 sets of numbers given, each within its bound; worst error 0.151 of its bound; 13 not held, each shown to be beyond the format where it is inside the sizes; 0 bytes a call |
| The parabola | 8 parabolas and the fixtures among the smallest numbers, 332 sets given, 10 at the focus, 28 not held; worst error 0.080 of its bound; 0 bytes a call, each of the three |
| The spline's ends | 63 curves and the fixtures, 140 ends given, 9 not held; worst error 0.124 of its bound; 90 ends against the curve's own derivatives; 0 bytes a call |
| A foot held and followed | 991 points: 877 feet, 76 ends, 38 unresolved, 840 found again; 52 segments, 43 certified; 0 bytes a call |
| The derivatives of a foot's angle | 513 feet, 509 given, worst error 0.033 of its bound; unchanged but for two fixtures at angles too small to be normal |
| Rotations, under the wider sweep | unchanged: 1,596 answers, worst error 0.537 of its bound; its three sweep entries are exact where they reach among the smallest numbers |

Against batch 6's record: the same 877 feet and 43 segments certified, 18 more points,
which are the cusp's, and 38 unresolved where there were 26. The walk no longer writes a
foot on a slope it has not shown.

## What the planted defects showed

| Roster | |
| --- | --- |
| `fixes1.py`, new: two in the walk, and six in the shared arithmetic | 8 of 8 caught |
| `batch8.py`, brought to the rewritten routines, with the two that form a product early | 22 of 22 caught |
| `batch9.py`, the same, with the parameter halved early | 26 of 26 caught |
| `batch10.py`, the same, with the turn over the length formed early | 24 of 24 caught |

**One plant was taken out of `fixes1.py` and stays out**: the enclosure of a foot not
doubled. It weakens what the certificate claims and makes no answer false, and the
reviewer judged the same.

**One was taken out wrongly, and is back.** *Corrected 2026-11-30, after the consumer's
second review.* A foot written with nothing asked of the slope beyond it was missed by the
cusp's fixtures, and this record argued that it makes no answer false. The argument held
for the cusp, where three real roots are near, and not beside a fold with no foot near,
where the nearest roots are a complex pair: there the plant writes a foot where there is
none, and the reviewer measured 816 of them. A fixture of that shape is added,
`held-fold-tests`: points within a hundred units of `2 × 10^-16` of the evolute on both
sides, at three parameters on two ellipses, asked from sixteen angles beside the fold for
both kinds, each foot written held to the exact equation. The plant is restored and is
caught by it. The code did not change.

Five were invalid as first written, an unused name each, and were rewritten.

## Limits

- **No timing was taken.** The rewritten routines do more arithmetic than before.
- **The enclosure of a held foot within its error rests on a showing that no test can
  watch fail**, as above.
- **Outside the sizes the ellipse's shape is promised for**, what is written is measured
  and right in the cases tried, and still not promised.
