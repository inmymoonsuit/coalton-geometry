# The feet of a point on an ellipse

**State: `make-feet-search` and `feet!` are built in batch 5, 2026-11-29.**
[The record](batch5.md) has what was measured. The interface is the one settled with the
first consumer, [at the end](#settled-with-the-first-consumer); the code waits for its
review.

Package `coalton-geometry/conic/ellipse`, in [`src/conic/ellipse.ct`](../src/conic/ellipse.ct).

## What it is for

A **foot** of a point `X` on an ellipse is a point of the ellipse at which the line to `X`
is normal to it. The nearest point of the ellipse to `X` is a foot, and so is the farthest.
There are two feet, or four, by where `X` lies. This call returns every one, says which is
nearest and which farthest, and says so where it cannot.

## An ellipse, an angle

An ellipse is six doubles in an array: the centre `(cx, cy)`; the radius `a` along its
first axis and `b` along its second, each above zero, **neither required to be the
longer**; and `c` and `s`, the cosine and the sine of the angle of its first axis from the
x axis. With `a = b` it is a circle.

A point of the ellipse is named by its **angle** `θ`, the eccentric angle:

    P(θ)  =  (cx, cy)  +  (c a cos θ - s b sin θ,  s a cos θ + c b sin θ)

An angle is returned in `(-π, π]`, to the rounding of `π`. It is not the polar angle of `P`
about the centre, unless the ellipse is a circle.

**The pair `c`, `s` is taken as it is given.** It is not assumed that `c² + s²` is one, and
no angle is formed from it: the ellipse is exactly the curve the formula above gives for
those two doubles, which is an ellipse turned by their direction and larger by their
length `√k`, `k = c² + s²`. A caller that computes a cosine and a sine in its own way gets
the feet of exactly the ellipse its own numbers describe. Both zero is refused.

## A search

`make-feet-search(depth, budget) -> FeetSearch`

The workspaces of `feet!`, allocated once, for any ellipse and any number of points. Not
for two calls at one time. In looking for the feet of one point an arc may be halved `depth`
times, and `budget` arcs may be looked at in all; an arc that would need more is left
unresolved. A depth of 44 and a budget of 600 leave nothing unresolved that the arithmetic
could resolve: the first eight arcs are an eighth of a turn each, and 44 halvings bring one
to the spacing of doubles. Smaller numbers bound the work and are answered truthfully, with
more left unresolved.

## The call

`feet!(search, ellipse, points, step, tie, feet, marks) -> EllipseStatus`

- `points`: `count` points of the plane, two doubles each.
- `step`: a tolerance on an angle, at least zero. A foot's enclosure is narrowed until its
  bound is within `step` or the arithmetic can do no better. With zero, as narrow as the
  arithmetic allows.
- `tie`: a tolerance on a distance, at least zero, for reporting a second foot as near or
  as far.
- `feet`, `20 × count` doubles: for each point up to four feet **in increasing order of the
  angle**, five doubles each: the angle; a bound on the error of the angle; the foot's two
  coordinates; and its distance from the point. Places with no foot hold not a number.
- `marks`, `8 × count` numbers: for each point, how many feet are written; the number of
  the nearest foot and of the farthest, or 4 (`foot-unknown`) where it is not known; a
  report; and the kind of each of the four places: `kind-none` 0, `kind-least` 1 for a foot
  at which the distance along the ellipse is least, `kind-greatest` 2 where it is greatest.

### The report

A sum of these, and zero where every foot is written and the nearest and the farthest are
each one foot:

| | | |
| --- | --- | --- |
| 1 | `report-nearest-tied` | A second least foot is within `tie` of the nearest, or could not be shown not to be. The nearer of those found is marked |
| 2 | `report-farthest-tied` | The same for the farthest |
| 4 | `report-arc-unresolved` | On some arc the feet could not be counted. The feet written are feet; there may be others |
| 8 | `report-nearest-unknown` | An arc that could not be resolved may hold the nearest foot, or no least foot was found. None is marked |
| 16 | `report-farthest-unknown` | The same for the farthest |
| 32 | `report-every-angle` | The foot equation is zero to within its error at every angle tried: the centre of a circle, where every angle is a foot, or an ellipse and a point too small for the arithmetic to tell from one. No foot is written |
| 64 | `report-not-held` | A quantity of the foot equation is too large to hold. No foot is written |

A report is not a refusal: the other points of the batch are answered.

**Where an arc is unresolved.** Two feet become one as the point reaches the **evolute** of
the ellipse, the curve of its centres of curvature, and three at a cusp of it. On the
evolute, and as near it as the arithmetic's error reaches, the feet there cannot be told
from one another or counted. The arc that holds them is left unresolved; the feet
elsewhere are written; and the nearest or the farthest is marked only if no point of that
arc can be nearer or farther than it by the tie. From the centre of an ellipse that is not
a circle there are four feet, two pairs, and each pair is a tie.

### What is promised

For the ellipse and the point as the doubles given, and for each foot written:

1. **It is a foot.** The exact foot equation has a root of the kind written within the
   bound written of the angle written, and no other in the block of arcs it was found in.
   Very near the evolute the bound can be wider than the distance to the next foot, which
   is then inside the same enclosure and is written with its own.
2. **It is of the kind written.**
3. **Where the report has no 4**, the feet written are all the feet there are.
4. **A foot marked nearest** is a least foot, and no foot written or unwritten is nearer by
   more than its distance's error; where the report has no 1, every other least foot is
   farther by more than `tie`. The same for the farthest.

The position and the distance written are those of the angle written, to the rounding of
their own arithmetic; the distance of the foot itself differs by at most the longer radius,
times the pair's `|c| + |s|`, times the angle's bound.

### Outcomes

- `EllipseBadSize`: `ellipse` is not six doubles, `points` is not whole points, or `feet`
  or `marks` is not the length the count gives it.
- `EllipseBadTolerance`: `step` or `tie` is below zero or not finite.
- `EllipseNonFinite`: a number of the ellipse or a coordinate of a point is not finite.
- `EllipseBadRadius`: a radius is not above zero.
- `EllipseBadRotation`: the cosine and the sine given are both zero.
- Asked in that order. Any of them writes nothing.
- `feet` that is `ellipse` or `points` is the typed error `EllipseOutputAliased`.
- No point: a success that writes nothing.

Nothing is allocated.

## The foot equation

Write `p = X - (cx, cy)` and `(x0, y0) = (c p_x + s p_y, c p_y - s p_x)`, the point turned
back by the pair. Half the derivative of the squared distance to `P(θ)` along the ellipse
is `-E(θ)`, with

    E(θ)  =  α sin θ cos θ  -  β sin θ  +  γ cos θ,      α = k (a² - b²),  β = a x0,  γ = b y0

which is exact for any pair: the two columns of the pair's matrix are at right angles and
of one length, whatever that length is.

A foot is a root of `E`. The distance is least where `E` falls through zero, and greatest
where it rises. `E` is a trigonometric polynomial of the second order, so it has at most
four roots in a turn unless it is zero everywhere, which is the centre of a circle. Its
derivatives are bounded for every angle:

    E'(θ)  =  α cos 2θ - β cos θ - γ sin θ
    |E''|  ≤  M2  =  2|α| + |β| + |γ|

## The one assumption about the platform

**The sine and the cosine of a double are each within one unit in the last place of the
exact value.** It is used for the angles the search itself evaluates the equation at, and
for nothing given by the caller: the rotation comes as numbers, not as an angle. Every bound
below rests on it. The tests measure it against sines and cosines summed in exact rationals;
[the record](batch5.md) has what they found.

## The error of what is computed

With `u = 2^-53`, and `p = X - (cx, cy)` computed by two subtractions:

- **The point turned back.** `x0` is two products and a sum, of a difference rounded once and
  a number of the pair, which is exact. Each of `x0`, `y0` is within
  `e_x = 2^-49 (|c| + |s|)(|p_x| + |p_y|) + 2^-1060` of exact.
- **The coefficients.** `α` is computed as `(c² + s²)((a - b)(a + b))`, within `7u` of exact
  relatively. `β` and `γ` are within `a e_x` and `b e_x` of exact, with their own rounding.
- **`E` and `E'` at an angle.** A sine and a cosine each off by `2^-52`, two products and
  two sums. Since neither exceeds one, for every angle the computed `E` and `E'` are within

      e0  =  (a + b) e_x (1 + 2^-40)  +  2^-48 (|α| + |β| + |γ|)  +  2^-1060

  of the exact ones of the exact ellipse and point. `E'` is computed as
  `α (cos θ - sin θ)(cos θ + sin θ) - β cos θ - γ sin θ`, whose first factor is a difference
  of two numbers each off by `2^-52`: an error of `2^-51` at most, times a factor below
  `1.5` and `α`, which `2^-48` covers.
- **`M2`** is computed as `(2|α| + |β| + |γ|)(1 + 2^-40) + 2 e0`, which is above the exact
  one.

Where `e0` or `M2` cannot be held the report is `report-not-held`.

## How the feet are found

**An origin.** `E` is evaluated at eight angles, and the one at which it is largest is the
origin `θ0`, provided that

    |E(θ0)|  >  2 e0 + (|E'(θ0)| + e0) δ + M2 δ²,      δ = 2^-40

so that no root lies within `δ` of it. Where none of the eight passes, the report is
`report-every-angle`. The turn from `θ0` to `θ0 + 2π` is then searched. The double `2π` is
within `2^-50` of a whole turn, far inside `δ`, so the search's two ends are in the same
root-free neighbourhood and no foot is lost or counted twice.

**An arc** `I`, with middle `m` and half-width `r`, is put to two tests in turn, and is
halved where it passes neither:

1. **No foot.** `|E(m)| > e0 + (|E'(m)| + e0) r + M2 r² / 2`: by Taylor's theorem `E` has the
   sign of `E(m)` on all of `I`.
2. **Monotone.** `|E'(m)| > e0 + M2 r`: `E'` has one sign on `I` and is at least
   `λ = |E'(m)| - e0 - M2 r` in magnitude there.

An arc halved `depth` times, or looked at after `budget` have been, is put to the two tests
and is **unresolved** if it passes neither. Each comparison is made against the sum
multiplied by `1 + 2^-40`.

**A block** is a run of neighbouring monotone arcs. Two that touch have one sign of `E'`,
since `E'` is continuous and is beyond its error at their common end, so `E` is monotone on
the whole block and has at most one root in it, with `λ` the least of its arcs'. The sign
of `E` at each end of a block is known from the arc beside it where that is an arc with no
foot, and from the origin's sign at the two ends of the turn. Beside an unresolved arc `E`
is evaluated at the end, and its sign is known where it is beyond `e0`.

- Signs known and opposite: **one foot**, found as below.
- Signs known and the same: no foot.
- A sign not known: `E` there is within `2 e0` of zero, so a root of the block is within
  `2 e0 / λ` of that end, if it has one. Where the other end's sign leaves that possible,
  the end is treated as an unresolved arc of that half-width.

**The foot of a block** is followed from the block's middle by Newton's step, taken where it
lands strictly inside the bracket and replaced by the bracket's middle where it does not.
The bracket is closed in from the side of each sign found. At any angle `t` of the block,
since `|E'| ≥ λ` on it,

    |t - θ*|  ≤  (|E(t)| + e0) / λ

which is the bound written. The search stops when that is within `step`, when `E(t)` is
within `e0` of zero, when the angle no longer moves, or after 64 steps. An angle above `π`
is brought into `(-π, π]` by the double `2π`, and its bound grows by `2^-50` for that.

**The kind** is the sign of `E'` on the block: falling is a least foot.

## The nearest and the farthest

The distance from the point to `P(t)` is computed from the formula for `P`, less `p`, scaled
by its larger coordinate so that no square leaves the range, to within
`e_d0 = 2^-48 ((|c| + |s|)(a + b) + |p_x| + |p_y|) + 2^-1060`. A point of the ellipse moves
by at most `v = (|c| + |s|) max(a, b)` for each unit of the angle, so the distance at the
foot itself is within `e_d = v × bound + e_d0` of the one computed at `t`.

For an unresolved arc with middle `m` and half-width `r`, every distance on it is within
`v r + e_d0` of the one at `m`. `U_min` is the least any distance on any unresolved
arc can be, and `U_max` the greatest.

- The **nearest** is the least foot of least distance `d`. It is marked where
  `U_min > d + e_d + tie`, and is tied where another least foot has
  `d' - e_d' ≤ d + e_d + tie`.
- The **farthest** is the greatest foot of greatest distance, the same way.

## What it does not do

- **It does not take a hint.** Each point is searched from nothing. The foot continued
  along a branch from where it was is the next batch.
- **It does not differentiate.** The derivatives of a foot's angle are a batch after.
- **It treats no hyperbola or parabola.**

## Cost

Not measured. In count: eight evaluations of `E` for the origin; one for each arc looked
at, of which there are a few tens for a point away from the evolute; and for each foot a
handful of Newton steps. An evaluation is one sine and one cosine.

## Where the method is read

- **How many feet there are and where**: two from outside the evolute, four from inside,
  with two becoming one on it. G. Glaeser, H. Stachel and B. Odehnal, *The Universe of
  Conics*, second edition, 9.3.
- **The foot equation in the angle, and that it has no root that is not a foot**, where the
  quartic in a multiplier has: P. Luo, *A Certified Interval Method for the Distance from a
  Point to an Ellipse* (preprint, 2026), section 2. Read for the statement; the tests here
  and the derivation above do not rest on its proofs.
- **What breaks the other routes**: the quartic solved in closed form and Newton's
  iteration from a guess. N. Chernov and S. Wijewickrema, *Algorithms for projecting points
  onto conics* (2013), sections 2 and 3. Neither route is taken.
- **The search itself**, the two tests of an arc and the blocks, is derived above from
  Taylor's theorem, as [the spline search's](spline-nearest.md) was. No text gives it and
  no implementation was read.

[The register](provenance.md#the-register) has each entry.

## Settled with the first consumer

Asked on 2026-11-29 and answered the same day:

1. **The angle is the eccentric angle.** This call returns it in `(-π, π]`. The call that
   follows a foot along its branch, in the next batch, takes and returns angles unwrapped,
   continuous with the one it is given.
2. **The rotation is given as its cosine and sine**, taken as given, with no assumption that
   the sum of their squares is one. The consumer forms them its own way and differentiates
   through the rotation itself. An earlier build took the angle; it was changed before any
   commit.
3. **No order of the radii**, and a circle with its centre reported.
4. **Batched**, with nothing allocated. The consumer mostly calls it with one point.
5. **A report for each point, not a refusal**, near the evolute: the feet that are certain,
   with the count marked as at least that, and the nearest or the farthest unmarked where
   the pair that is merging could be it. The cusps come under the same rule.
