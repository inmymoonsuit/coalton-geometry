# The feet of a point on an ellipse

**State: `make-feet-search` and `feet!` are built in batch 5, `held-foot!` and
`follow-foot!` in batch 6, `foot-derivatives!` in batch 7, and `curvature-radius!` and
`tangent!` in batch 8, all 2026-11-29.**
[Batch 5's record](batch5.md), [batch 6's](batch6.md), [batch 7's](batch7.md) and
[batch 8's](batch8.md) have what was measured. The interface is the one settled with the
first consumer, [at the end](#settled-with-the-first-consumer); the code waits for its
review.

Package `coalton-geometry/conic/ellipse`, in [`src/conic/ellipse.ct`](../src/conic/ellipse.ct).

## Where there is no answer

One rule for every call of the module: **a point, an angle or a segment whose report says
no numbers are given has every place of its answer written as not-a-number**, in each
output array of the call. A status other than success is another thing: it is about the
call's inputs, and writes nothing at all.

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

- **`feet!` does not take a hint.** Each point is searched from nothing.
  [A foot followed from where it was](#a-foot-followed-from-where-it-was) is two calls of
  its own.
- **`feet!` does not differentiate.** [The derivatives of a foot's angle](#the-derivatives-of-a-foots-angle)
  are a call of their own.
- **It treats no hyperbola or parabola.**

## A foot followed from where it was

A caller that holds one foot of a point, and moves the point or the ellipse a little, wants
that foot again and not whichever is now nearest. Two calls give it, on the same
`FeetSearch`. Both take a **kind** for each point, `kind-least` or `kind-greatest`, and both
take and return **angles that are not brought into one turn**: an answer is continuous with
the angle given, however many turns that is from zero. **An open finding at about `10^10`
turns**: there, 61 of 1,225 feet measured were written with an enclosure that does not
hold them, the foot lying between two doubles. Nothing was found at a million turns or
fewer. [The third fix batch](fixes3.md#found-beside-it-and-open) has the measurement.

Write `w` for the sign the slope `E'` has at a foot of the kind: below zero at a least foot,
above at a greatest. The **stretch** of an angle is the largest interval about it on which
`E'` has that sign throughout. `E` is monotone on a stretch, so a stretch holds at most one
foot, and it ends at a **fold**, an angle where `E'` is zero.

### From one state

`held-foot!(search, ellipse, points, froms, kinds, step, out, reports) -> EllipseStatus`

For each point, from the angle `froms[i]`: the foot of the kind on that angle's stretch.
`out` is five doubles a point, the angle, a bound on its error, the foot's two coordinates
and its distance; `reports` one number:

| | | |
| --- | --- | --- |
| 0 | `held-foot` | The foot of the stretch: a root of the kind is within the bound of the angle, and from the angle given to it `E'` keeps the kind's sign |
| 1 | `held-locus-end` | The stretch has no foot on the side the equation points to. The angle written is the stretch's end on that side, the fold, within the bound. **Where `E'` has the other sign at the angle given, beyond its error, there is no stretch: the angle written is the angle given and the bound is zero** |
| 2 | `held-unresolved` | Neither could be shown: the walk spent the search's budget of steps, or `E'` is within its error of zero where its own rate of change is too, as at a cusp of the evolute, where neither a fold nor a foot can be enclosed by a slope shown over the enclosure. The places of its answer are written as not numbers |
| 3 | `held-not-held` | A quantity of the equation is too large to hold |

**How.** At an angle `t` with `w E'(t) > e0`, the foot is on the side `E` falls toward zero.
On that side `E'` can lose `κ = |E''(t)| + 4 e0` for each unit of the angle where `E''`
carries it toward zero, and `4 e0` where it does not, and `E''` itself changes by at most
`M3 = 4|α| + |β| + |γ|` for each unit; so `E'` keeps its sign for

    r  =  2 g / (κ + √(κ² + 2 M3 g)),      g = |E'(t)| - e0

The walk steps by the smaller of half of `r` and a little more than Newton's step. Where
`E` has changed sign at the new angle, beyond its error, the foot is between the two and is
found as [a block's foot](#how-the-feet-are-found) is, with the least slope
`g - κ h - M3 h² / 2` of a step `h`. Where it has not, the walk goes on from there.

**Where `E` is within its error of zero at an angle**, whether the angle given or one the
walk has reached, no change of sign is shown and the foot is not shown to lie on either
side. It is within `ρ = 2 (|E| + e0) / g` of that angle provided the slope is shown over
that whole distance: within `x` of the angle the slope loses no more than
`(|E''| + 4 e0) x + M3 x² / 2`, and where that is at most `g / 2` at `x = ρ`, the slope is at
least `g / 2` throughout, `E` changes by `|E| + e0` on the way, and the foot is inside. The
bound written is `ρ`. **Where the slope cannot be shown that far, the point is unresolved.**
That is the case beside a cusp of the evolute, where the slope falls away as the square of
the angle: an earlier build divided by the slope at one end of a step and wrote an enclosure
that reached past the step and missed the foot, which the first consumer's review found.
Where
`w E'` is no longer above `e0`, the fold is enclosed: with `q = |E''| - 4 e0` above zero and
`ρ = 2 (|E'| + e0) / q` so small that `M3 ρ ≤ q`, `E'` changes by at least `ρ q / 2` over
`ρ` and so passes through zero within `ρ` of the angle; and otherwise the point is
unresolved. `E'` and `E''` are computed to within `e0` and `4 e0`.

**Where no step can be taken, the same fold is asked for.** Toward a fold with no foot
before it the slope falls away in proportion to what is left of the way, `r` is that
distance and the step is half of it: the walk closes on the fold by halves, and the steps
come to less than doubles are apart while `w E'` is still a little above `e0`. The
enclosure above does not need `w E'` to have fallen to `e0`. It needs `q` above zero and
`M3 ρ ≤ q`, with `ρ` formed from the slope where the walk stands; so it is asked there,
and the answer is `held-locus-end` with that `ρ`, or unresolved where it cannot be shown,
as beside a cusp. *As built first*, a step that could not be taken was unresolved with no
fold asked for, and every stretch walked to its fold from a distance ended so, whatever
the work allowed: [the second fix batch](fixes2.md) has the case the first consumer met.

**A step that cannot be taken is not always at a fold, and a foot is looked for first.**
Where the step to the foot is less than half a last place of the angle, as it is many
turns on, the walk stops beside the foot with `E` still beyond its error. So where the
walk stops with its slope still shown, the foot's own enclosure is asked first: the slope,
at least `g` here, is shown to stay above half of `g` out to twice `(|E| + e0) / g`, and
the answer is `held-foot` with that bound. Failing that, a fold is enclosed only where it
is ahead of the walk and no foot lies before it: where `E` and `E''` have one sign, and
`|E| - e0` is above what `E` can change by across `ρ`. Otherwise the point is unresolved.
*As built in the second fix batch*, the fold was asked for at once, and an angle within
half a last place of a foot, or with the fold behind it, could be answered as the end of
its stretch: [the third fix batch](fixes3.md) has what was measured. At angles below a
million turns no answer that was measured changed.

**The budget a fold walked to needs.** Each step of the walk is counted against the
search's `budget`, and closing on a fold by halves takes a step for each halving of the way
down to the spacing of doubles at the angle, and a few more. With a smaller budget the
answer is `held-unresolved`, truthfully, and not the fold. *Measured, and not a promise*:
on the first consumer's case the least budget that found the fold was 55 from 0.48 radians
away, 53 from 0.21, 47 from 0.012, 45 from 0.0019 and 40 from 0.00006; over the 256 folds
walked to in the tests' family, from 0.15 and 0.4 radians to either side of the evolute's
parameter, it was from 49 to 60, and 56 or more for 13 of them. **A budget of 64 found
every one**, and a caller that walks to folds should allow no less; the 600 that
`make-feet-search` names is ten times that.

**At an angle given within the slope's error of a fold**, the sign of the slope there cannot
be told, and so neither can whether the angle is on a stretch at all. The call answers the
fold it can enclose: `held-locus-end`, at the angle given, with the bound that holds the
fold. It does not walk on to a foot or a second fold that a stretch on one side of that
fold would have.

The direction is taken from the signs of `E` and `E'` and not from their product, which is
the square of a length and underflows at small scales: the scale sweep found that.

### Along a segment of states

`follow-foot!(search, from, to, points-from, points-to, angles, kinds, step, out, reports) -> EllipseStatus`

Two ellipses and, for each point, two positions. **The path between them is linear in all
eight numbers**: the centre, the two radii, the cosine and the sine, and the point's two
coordinates are each blended in proportion, `q(τ) = q_from + τ (q_to - q_from)` for `τ`
from 0 to 1. The cosine and sine are blended as two numbers, not as an angle, so the pair
is in general shorter than one on the way; the ellipse at each `τ` is the one its six
numbers give. `angles[i]` is the angle of the point's foot at the first state.

| | | |
| --- | --- | --- |
| 0 | `follow-foot` | At every state of the path there is a foot of the kind, moving continuously, from the foot at the first state to the one written for the second: its angle, the bound, its coordinates and its distance at the second state |
| 1 | `follow-not-certified` | That was not shown. **It is not a finding that the foot is lost**: the caller asks `held-foot!` at the second state. The places of its answer are written as not numbers |
| 2 | `follow-not-held` | A quantity is too large to hold at some state |

**The foot at the first state is `held-foot!`'s answer there from `angles[i]`.** Where that
is not a foot, the report is `follow-not-certified`.

**How.** The path is taken in stretches from `τ` to `τ'`. Each of the eight numbers is held,
over a stretch, by its middle and a radius; the coefficients `α`, `β`, `γ` are formed from
those by the rule that a product of two such numbers is within `|m| s + |n| r + r s` of the
product of the middles, with the rounding of each step added. That gives `Δ`, by how much
the three coefficients together can differ over the stretch from those at `τ`, and a bound
`M2*` of `E''` for every state of the stretch. With `e` and `E'` computed at the foot `θ` of
state `τ`:

    g  =  w E'(θ) - e0 - Δ        ρ  =  g / (2 M2*)        λ  =  g / 2

For every state of the stretch and every angle within `ρ` of `θ`, `w E'` is at least `λ`;
and `E` is within `|e| + e0 + Δ` of zero at `θ`, so that where

    ρ λ  >  |e| + e0 + Δ

it has opposite signs at `θ - ρ` and `θ + ρ` for every state of the stretch. One foot of
the kind then lies in that window at every state, and by the implicit function theorem it
moves continuously. The foot at `τ'` is found in the window, and the next stretch starts
from it, twice as long. A stretch that fails the test is halved, up to the search's `depth`
times; the search's `budget` is the number of stretches that may be tried.

**A blended pair that comes within the arithmetic's reach of zero is refused**, with
`EllipseBadRotation`: where the least squared length of the pair on the way is not above
`2^-40` of the greater of its two ends'. An ellipse turned through a half turn between the
two states is such a segment; a caller follows it in two.

### Outcomes of the two calls

As `feet!`'s, with `EllipseBadKind` for a kind that is neither of the two, asked last:
after the sizes, the tolerance, every number being finite, the ellipse's own included, its
radii and its rotation. An angle given that is not finite is
`EllipseNonFinite`. `out` that is the ellipse, the points or the angles, and `reports` that
is `kinds`, are `EllipseOutputAliased`. Nothing is allocated.

## The derivatives of a foot's angle

`foot-derivatives!(search, ellipse, points, angles, out, bounds, reports) -> EllipseStatus`

For each point and the angle of a foot of it, as any of the calls above returned it: how
that angle moves with each of the eight numbers it depends on. `out` is eight doubles a
point, in this order: the derivative in the point's two coordinates, in the centre's two,
in the radius `a`, in the radius `b`, in the cosine `c` and in the sine `s`. `bounds` is
eight doubles a point, a bound on the error of each. `reports` is one number:

| | | |
| --- | --- | --- |
| 0 | `derivative-given` | The eight derivatives and their bounds are written |
| 1 | `derivative-not-shown` | The slope `E'` at the angle is within its error of zero: the point is on the evolute or as near it as the arithmetic's error reaches, where two feet are one and the angle has no derivative. The places of its answer are written as not numbers, the bounds with them |
| 2 | `derivative-not-held` | A quantity, a derivative or a bound is too large to hold |

**The cosine and the sine are two numbers here, as everywhere in this module.** The
derivative in the rotation as an angle `ρ` is the caller's: where its pair is
`(cos ρ, sin ρ)`, it is `-s` times the derivative in `c` plus `c` times the derivative in
`s`.

A foot is a root of `E(θ; q) = 0`, and where `E' = ∂E/∂θ` is not zero the implicit function
theorem gives `∂θ/∂q = -(∂E/∂q) / E'` for each number `q`. With `sin` and `cos` those of
`θ`, `p = X - (cx, cy)`, and `(x0, y0)` the point turned back:

    ∂E/∂X_x = -a c sin - b s cos        ∂E/∂X_y = -a s sin + b c cos
    ∂E/∂cx  = -∂E/∂X_x                  ∂E/∂cy  = -∂E/∂X_y
    ∂E/∂a   = 2 k a sin cos - x0 sin    ∂E/∂b   = -2 k b sin cos + y0 cos
    ∂E/∂c   = 2 c (a² - b²) sin cos - a p_x sin + b p_y cos
    ∂E/∂s   = 2 s (a² - b²) sin cos - a p_y sin - b p_x cos

**What the numbers are.** The formulas at the angle given, each within its bound. At a foot
they are the foot's derivatives; at an angle within its own bound of a foot they differ by a
term of the first order in that distance, which no bound here includes, as for
[the derivatives of a spline's foot](spline-nearest.md#derivatives-of-the-foot-asked-for-apart).

**The bound.** Each numerator is a sum of two or three products of numbers each within
`2^-52` of exact relatively, so it is within `2^-48` of the sum of their magnitudes; the two
in the radii carry `x0` and `y0`, each off by `e_x`, as well. The slope is within `e0` of
exact, and is shown away from zero where its magnitude is above `e0 (1 + 2^-40)`; then its
magnitude is at least `λ = (|E'| - e0)(1 - 2^-40)`, and a quotient `q̂` is within

    (e_n + |q̂| e0) / λ  ×  (1 + 2^-40)  +  2^-40 |q̂|  +  2^-1060

of exact, with `e_n` the numerator's error.

Outcomes are as for the calls above, without a tolerance or a kind. `out` or `bounds` that
is the other, the ellipse, the points or the angles is `EllipseOutputAliased`. Nothing is
allocated: one evaluation of the equation and eight divisions a point.

## The shape at an angle

Two calls that look for nothing: each is a formula of the two radii, the pair and an angle,
evaluated for a batch of angles. Neither takes a `FeetSearch`, and the centre, which is
checked with the rest of the ellipse, has no part in either. Write `sin` and `cos` for
those of the angle `θ`, and

    g  =  a² sin² + b² cos²        k  =  c² + s²

so that `√k √g` is the speed of `P(θ)` with the angle.

### The radius of curvature

`curvature-radius!(ellipse, angles, out, reports) -> EllipseStatus`

`out` is six doubles an angle: the radius of curvature `ρ` of the ellipse at `P(θ)`, then
its derivatives in the radius `a`, in the radius `b`, in the angle, in the cosine `c` and in
the sine `s`.

    ρ      =  √k g^(3/2) / (a b)
    ∂ρ/∂a  =  √k √g (2 a² sin² - b² cos²) / (a² b)
    ∂ρ/∂b  =  √k √g (2 b² cos² - a² sin²) / (a b²)
    ∂ρ/∂θ  =  3 √k √g (a² - b²) sin cos / (a b)
    ∂ρ/∂c  =  ρ c / k              ∂ρ/∂s  =  ρ s / k

It is a radius, above zero, with no sign: the side the ellipse curves to is the left of
[its tangent](#the-unit-tangent) in the sense the angle grows, where the pair is a rotation.
`reports` is one number an angle:

| | | |
| --- | --- | --- |
| 0 | `curvature-given` | The six numbers are written |
| 1 | `curvature-not-held` | The radius, a derivative or a quantity on the way to one is too large to hold, or the radius too small. The places of its answer are written as not numbers |

### The unit tangent

`tangent!(ellipse, angles, senses, out, reports) -> EllipseStatus`

`senses` is one double an angle, `1` or `-1`: the tangent in the sense in which the angle
grows, or the other. Anything else is `EllipseBadSense`. `out` is twelve doubles an angle:
the unit tangent `ŵ`, two numbers, then its derivative in `a`, in `b`, in the angle, in `c`
and in `s`, two numbers each.

    ŵ  =  sense × ( c t_x - s t_y,  s t_x + c t_y ) / √k        (t_x, t_y)  =  (-a sin, b cos) / √g

A unit vector can only turn, so each derivative is the vector a quarter turn on from `ŵ`,
`(-ŵ_y, ŵ_x)`, times the **rate** at which `ŵ` turns with that number:

    with a:   b sin cos / g        with b:  -a sin cos / g        with θ:  a b / g
    with c:  -s / k                with s:   c / k

The rates do not depend on the sense. `reports` is one number an angle:

| | | |
| --- | --- | --- |
| 0 | `tangent-given` | The twelve numbers are written |
| 1 | `tangent-not-held` | A derivative is too large to hold. The places of its answer are written as not numbers |

The derivative in the rotation as an angle is the caller's, as for
[the derivatives of a foot's angle](#the-derivatives-of-a-foots-angle): `-s` times the one in
`c` plus `c` times the one in `s`, which for the tangent is a turn at the rate one.

### What is promised of the two

**Where the two radii and the length of the pair are each between `2^-250` and `2^250`**,
every number given is within its bound, and a number is refused only where it cannot be
held:

| | Within |
| --- | --- |
| `ρ`, and its derivatives in the angle, the cosine and the sine | `2^-47` of itself |
| The derivative of `ρ` in `a` | `2^-46 ρ / a` |
| The derivative of `ρ` in `b` | `2^-46 ρ / b` |
| Each number of `ŵ` | `2^-47` |
| Each number of a derivative of `ŵ` | `2^-46` of the rate it is a multiple of |

and `2^-1060` besides, for a number that small. The derivatives in the radii are each a
difference of two terms, `2 a² sin²` and `b² cos²` in the first, which cancel where the
derivative passes through zero: their bounds are of the size of the terms, not of the
difference.

**Why.** Nothing is squared before it is scaled, and **no product is rounded before it is
whole**. The radii are divided by the greater of the two, `m`. The sine, the cosine, the
length of `(a sin, b cos) / m` and the length of the pair are each kept as a fraction
between a half and one and a power of two; a number written is a product of such
fractions with their exponents added, put together once, at the end. So a sine of
`5 × 10^-324`, which cannot be squared or multiplied by anything below one, loses nothing
on the way to a derivative that is an ordinary number. *As built first*, the products were
formed as doubles in an order chosen by hand, and the first consumer's review found two
that passed through numbers too small to be normal at such an angle. Every step is a
product or a quotient of numbers each of fewer than twenty roundings, and the whole is
fewer than sixty-four, each of `2^-53` relatively: `2^-47`. The difference of the
radii is taken before either is divided, so a near circle loses nothing. The sine and the
cosine are the platform's, under [the one assumption](#the-one-assumption-about-the-platform).
The angle is taken as the double it is.

**Outside those sizes** a step can underflow where the answer itself would not, and what
the calls then do is measured by [the scale sweep](rosters.md) and recorded in
[batch 8's record](batch8.md), not promised.

### Outcomes of the two

| Status | When |
| --- | --- |
| `EllipseSuccess` | Every angle has its numbers or its report |
| `EllipseBadSize` | The ellipse is not six numbers, or an output or the senses are not of the length the angles need |
| `EllipseNonFinite` | A number of the ellipse or an angle is not finite |
| `EllipseBadRadius`, `EllipseBadRotation` | As for every call here |
| `EllipseBadSense` | A sense is neither `1` nor `-1` |

Every status but the first writes nothing. The radii of curvature of one angle are six
numbers, as an ellipse is: written over the ellipse they are `EllipseOutputAliased`. Nothing
is allocated.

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
8. **The radius of curvature and the tangent** are of the ellipse the six numbers describe,
   so the length of the pair is in the radius, and both are differentiated in the cosine and
   the sine as well as in what the consumer asked for: the radii and the angle. The tangent's
   sense is the consumer's `turn`.
7. **The derivatives** are in the cosine and the sine as two numbers, eight in all, the
   consumer applying its own chain rule for the rotation as an angle.
6. **The two calls that follow a foot** were described by the consumer and agreed as built:
   the kind in place of its own word for it; an end reported at the angle given where the
   slope has the other sign there; the follow started from the one-state answer; and a cusp
   left unresolved, which it accepts as the safer side.
5. **A report for each point, not a refusal**, near the evolute: the feet that are certain,
   with the count marked as at least that, and the nearest or the farthest unmarked where
   the pair that is merging could be it. The cusps come under the same rule.
