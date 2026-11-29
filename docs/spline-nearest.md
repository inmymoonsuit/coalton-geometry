# The nearest parameter of a B-spline curve to a point

**State: `make-search` and `nearest!` are built in batch 3, 2026-11-23**, to the contract
whose shape the library's first consumer accepted and whose derivation it checked by hand.
[The record](batch3.md) has what was measured, and [batch 3a](batch3a.md) what an outside
audit changed. `differentiate!` was built in batch 4, to
[its own section](#derivatives-of-the-foot-asked-for-apart). Building it changed the derivation in four places after that check, each marked
where it stands and [listed at the end](#as-built-what-changed-after-the-derivation-was-checked).
The consumer has since checked the first of them by hand, accepted the second, and
reviewed the code with a reference of its own and found no defect.

Package `coalton-geometry/spline/nearest`. It stands on [the curve module](spline-curve.md)
and [the basis module](spline-basis.md), and on [the conventions](../CONTEXT.md#curves):
a nearest point is a foot, or an end of the domain.

## What it is for

A solver that holds a point on a curve asks, at every step, which parameter of the curve
is nearest to the point. It asks for many points against one curve, and the curve's
control points have moved since the last step. The answer must be the nearest of the
whole curve and not the one continued from the step before; and where the curve offers
two answers the solver must be told, not given one.

## What is asked, exactly

For a curve `C` on the domain `[a, b]` and a point `X`, the parameter `t` at which
`|C(t) - X|` is least. A least distance is reached either

- at an **interior foot**, where `(C(t) - X) · C'(t) = 0`, or
- at an **end of the domain**, `a` or `b`, where the curve stops before a foot is reached.

## What a search is

`make-search(basis, dimension, depth, budget) -> Search`

A handle for one basis and one dimension. It allocates every workspace a later call uses,
and no later call allocates. Two numbers bound the work spent on one point: `depth`, how
many times one interval of the curve may be halved, and `budget`, how many intervals may
be looked at in all. The first alone is no bound on the work, since where nothing can be
set aside the intervals double at every halving; a curve that is a single point is such a
case. A point that spends either is reported `unresolved`.

*Found by the tests.* The draft had `depth` alone and called it a bound on the work. At a
depth of 60 a search that set nothing aside did not end.

The curve must be smooth enough to search. A typed error is raised, before anything is
allocated, for:

- a degree below 2;
- a basis made for an order below 2;
- an interior knot repeated more than `p - 1` times, where the tangent can turn or the
  curve can break;
- a dimension of zero, or above 256, the most the bounds below are derived for.

The control points are not held: they are an argument of every call.

## Searching

`nearest!(search, controls, points, hints, step, tie, feet, reports, measures) -> SearchStatus`

- `controls`: the control points, as [the curve module](spline-curve.md#what-a-curve-is)
  takes them.
- `points`: `count` points, `dimension` coordinates each.
- `hints`: either no entry, or `count` parameters, one for each point: a guess, such as
  the answer of the step before. A hint supplements the same initial upper bound as an
  unhinted search; it never replaces that bound or consumes interval budget. An
  out-of-domain hint is ignored. A helpful hint may resolve a budget-limited query.
- `step`: a tolerance in the units of the parameter, at least zero. A foot is returned
  inside an interval no wider than this that holds it, or as narrow as the arithmetic can
  make it where that is wider.
- `tie`: a tolerance in the units of length, at least zero, for reporting a second answer.

Written, for each point in turn:

- `feet`, `count` doubles: the parameter. At an end of the domain it is that end exactly,
  the knot's own value.
- `reports`, `count` unsigned integers: what kind of answer it is. See below.
- `measures`, `4 × count` doubles: the distance `|C(t) - X|`; the residual
  `(C(t) - X) · C'(t)` as computed at the returned parameter; a bound on how far that
  computed residual can be from the exact one at that parameter; and the speed `|C'(t)|`
  there, by which a caller can decline a foot where the curve nearly stops.

### The report for a point

One code for each point.

| Report | Meaning | Parameter and measures |
| --- | --- | --- |
| `foot` | The nearest point of the curve, at a parameter strictly inside the domain | written |
| `start`, `end` | The nearest point of the curve is at that end of the domain | written; the parameter is the end exactly |
| `tied` | A second least point of the distance, apart from the one returned, is within `tie` of being as near, or could not be shown not to be | written, for the nearer of those found |
| `unresolved` | The depth, budget, or finite arithmetic could not certify one answer. This includes a potentially winning interval with an unrepresentable measure. | not a number, in every entry: no parameter is returned |

**`start` and `end` say that the parameter returned is that end, and the residual says how
the end was reached.** A reported `foot` is strictly interior. All four measures of any
resolved answer (including `tied`) are finite.

- **A residual beyond its returned bound**, above it at the start or below minus it at the
  end: the distance strictly rises from that end into the curve, and the end is the least
  point.
- **A residual within its returned bound of zero**: the end is the least point at least *to
  within that bound*. The least point is the end itself or a foot no farther from it in the
  parameter than `(|residual| + bound) / H`, with `H` the lower bound of the residual's
  derivative that showed the interval convex; the two measures do not say which. This is
  the point on the normal at an end, where a foot is about to leave the end or has just
  reached it. It is reported and not withheld: the parameter is right to the first
  promise below, and a caller that needs to know that the end is strictly the least point
  reads the two measures.

An interval that might hold the nearest point and whose measures cannot be held is still
`unresolved`: a residual that is not finite is evidence of nothing.

`tied` and `unresolved` are reports and not refusals: the other points of the batch are
answered.

### What is promised

Each of these is proved in [the derivation below](#the-bounds-derived), with the
arithmetic's own error inside it.

1. **A foot is a foot.** For a report of `foot`, the returned parameter lies in an
   interval of the curve on which the squared distance is convex, so that the interval
   holds one least point and no other; and either it lies between two parameters no more
   than `step` apart at which the residual is shown to have opposite signs, or the
   residual at it is zero to within its bound, which is as narrow as the arithmetic can
   make it.
2. **Nearest means of the whole curve.** For a report of `foot`, `start` or `end`, every
   other least point of the distance, every other foot that is a local minimum and the
   other end, is farther than the returned distance by more than `tie`. Every part of the
   curve that was set aside was set aside by a bound that holds for all of it, not by
   sampling it.
3. **A second answer is never hidden.** If a part of the curve apart from the one
   returned could hold a least point within `tie` of as near, and the bounds cannot
   exclude it, the report is `tied` or `unresolved`. The report errs toward saying so.
4. **A hint changes none of the three.** They hold whatever hints are given.

*Changed by the derivation.* The draft's second promise spoke of every point of the curve
outside the answer's interval, which is false of any curve: the points beside a foot are
barely farther than the foot. It is a promise about other least points. The first now
says what is certain where the residual is too small to have a sign.

## How it searches

In outline; the next section has the bounds.

- **Each span is taken in turn, and an interval of it is looked at through its middle.**
  The curve is evaluated there to the second order.
- **Set aside by distance.** A curve segment lies in the convex hull of the control points
  of its span, and its derivative curve in the hull of its own. So the speed over a span
  is at most the largest of the derivative's control points there, and the distance at the
  middle of an interval, less that speed times half its width, bounds the distance to all
  of it from below. An interval whose bound is above the least distance found so far by
  more than `tie` holds no answer and no tie.
- **Set aside as rising or falling.** Where the residual is shown to keep one sign over an
  interval, the distance only rises or only falls across it and no least point lies in it,
  unless it is the end of the domain that the distance falls toward.
- **Convex, then one least point.** Where the squared distance is shown convex over an
  interval it holds one least point. The residuals at its two ends say where: at an end of
  the interval, or between, where Newton's method finds it inside a bracket that is
  halved whenever a step would leave it.
- **Otherwise halved**, until `depth` is spent.
- **The least of what was found is the answer.** Two candidates in intervals that touch,
  each convex, are one least point and not two.

## The bounds, derived

Everything here is in exact arithmetic unless it is called *computed*. `D` is the
dimension, `u` is `2^-53`, and `γ(k)` is as in [the basis contract](spline-basis.md#the-error-bound).

**One device for every comparison.** Each test below is arranged as one computed number
against a sum of terms that are not negative, and the sum is multiplied by `1 + 2^-40`
before the comparison. A sum of terms that are not negative is off, as computed, by no
more than its worst term is and a few roundings more; the longest term here is a sum over
the `D` coordinates, off by at most `γ(D)` of itself. With the dimension at most 256 the
whole is off by less than `2^-44` of itself, which the margin covers with room. So a
comparison can only err toward keeping an interval, never toward setting one aside. That
is where the limit on the dimension comes from.

**And one for underflow.** A product that underflows loses less than `2^-1074`, which no
relative margin covers. So `2^-1060` is added to every bound that is formed from
products, and the sums of magnitudes that bound the third differences carry `2^-1030` at
each level, of which the `2^-40` taken is more than an underflow at that level and every
division after it can have lost. Where the knots are so large or so small that these
additions are what the bounds consist of, nothing can be shown and a point is
`unresolved`: the search has a range of scales, which [the record](batch3.md) gives as
measured, and outside it the answer is that there is none, never a wrong one.

### What is known of a whole span

For a span, with `P[j]` its control points:

- `Q[j] = p (P[j] - P[j-1]) / (knot[j+p] - knot[j])`, the `p` control points of the
  derivative. The derivative at any parameter of the span is a combination of them with
  weights that are not negative and sum to one, so `|C'(t)| ≤ M1`, the largest `|Q[j]|`.
- In the same way `|C'''(t)| ≤ M3`, the largest length of the control points of the third
  derivative, which is zero for a curve of degree 2. Those are differences of differences,
  and a computed difference of computed numbers can lose every digit. So `M3` is taken as
  its computed value plus `2^-40` times the same expression with every difference made a
  sum of magnitudes, which bounds what the differences lost. `M1` needs no such term: each
  of its differences is of two numbers the caller gave, so that its rounding, with that of
  the multiplication, the division and the length, is a few units of roundoff relative to
  `M1` itself, which the device above absorbs. When the degree times a difference overflows,
  the quotient is formed first; if the difference itself overflows, halve the two
  coordinates before subtracting and restore the factor of two afterward. A non-finite
  component gives an infinite norm bound, never a missing candidate for the maximum.
- `W1 = 2p / Δ1` and `W2 = 4p(p - 1) / (Δ1 Δ2)`, with `Δ1` the least `knot[j+p] - knot[j]`
  and `Δ2` the least `knot[j+p-1] - knot[j]` over the span's control points. They bound the
  sums of the basis contract's `S` for the first and the second derivative: each step of
  `S` multiplies the sum of the row before it by at most twice the degree reached over the
  least knot difference, and a row of values sums to one. For `W2` divide by the longer
  difference first, then by the shorter one, rather than forming their product. One least
  positive double covers a subnormal final quotient.

`A` is the largest magnitude of a coordinate of a control point, and `B` of the point `X`.

### The error of what is computed at a parameter

From [the curve contract's bound](spline-curve.md#the-error-bound), in which the weights
sum to one and `S` sums to at most `W`: writing `τ = (p + 1)²(p + 2) × 2^-1074`, each
coordinate of the computed point, first and second derivative is within

    ε0 = (γ(6p + 2) + τ) A  +  τ (A + 1)
    ε1 = (γ(6p + 2) + τ) A W1  +  τ (A (W1 + 1) + 1)
    ε2 = (γ(6p + 2) + τ) A W2  +  τ (A (W1 + 1) + 1)

of its exact value. The terms in `τ` are that contract's underflow terms. For the point,
`V` times the `p + 1` magnitudes is at most `(p + 1)²(p + 2) × 2^-1074 A`. For the
derivatives the sums of the basis contract's `U` are, in units of `2^-1074`, at most
`W1 p²(p + 1) + p(p + 1)` for the first and `W2 p(p - 1)² + W1 p(p - 1) + p(p + 1)` for the
second, each step of `U` carrying the sum before it as a step of `S` does and adding one
unit for each entry it forms. With the products that can underflow, and the factor
`1 + γ` on all of it, every coefficient is within the `τ` beside it. The first consumer
found the `τ` of an earlier draft too small from degree 2 and gave this one.

Write `δ = C(t) - X`. Each computed coordinate of it is within
`E0 = ε0 + 2^-52 (A + B)` of exact. Lengths are computed scaled by their largest
coordinate, so that no square leaves the range; with `x̂` for a computed `x`:

| Quantity | Computed as | Its error is at most |
| --- | --- | --- |
| the distance `d = \|δ\|` | the length of `δ̂` | `e_d = D E0 + 2^-40 d̂` |
| the speed `s = \|C'\|` | the length of `Ĉ'` | `e_s = D ε1 + 2^-40 ŝ` |
| `a = \|C''\|` | the length of `Ĉ''` | `e_a = D ε2 + 2^-40 â` |
| the residual `g = δ · C'` | the sum of products | `e_g = ε1 \|δ̂\|₁ + E0 \|Ĉ'\|₁ + D E0 ε1 + 2^-40 Σ \|δ̂ Ĉ'\|` |
| `w = δ · C''` | the sum of products | `e_w = ε2 \|δ̂\|₁ + E0 \|Ĉ''\|₁ + D E0 ε2 + 2^-40 Σ \|δ̂ Ĉ''\|` |

A length is within the error of its vector, and `D` times the largest coordinate error
bounds that; the `2^-40` terms are the rounding of forming the length or the sum, which
the limit on the dimension keeps below them. `e_g` is
the bound returned among the measures.

### What follows for a whole interval

An interval `I` inside one span, with middle `m` and `r` at least the distance from `m` to
either end. With the quantities above computed at `m`, for every `t` in `I`:

    |C''(t)|        ≤  K2    =  â + e_a + M3 r
    |C'(t)|         ≥  sLow  =  ŝ - e_s - K2 r,  or zero if that is negative
    |C'(t)|         ≤  sUp   =  ŝ + e_s + K2 r
    |C(t) - X|      ≥  d̂ - e_d - M1 r
    |C(t) - X|      ≤  dUp   =  d̂ + e_d + M1 r

each by the mean value inequality from the bound on the next derivative. The derivative of
the residual along the curve is `h = C' · C' + δ · C''`. Since
`δ(t) · C''(t) = w(m) + (C(t) - C(m)) · C''(t) + δ(m) · (C''(t) - C''(m))`,

    h(t)   ≥  sLow² + ŵ - e_w - M1 r K2 - (d̂ + e_d) M3 r
    |h(t)| ≤  hUp  =  sUp² + dUp K2

and the residual at `t` differs from the residual at `m` by at most `hUp r`.

### The four tests of an interval

`U` is the least of `d̂ + e_d` over every parameter evaluated so far for this point: the
nearest point of the curve is no farther than that.

1. **Set aside by distance** when `d̂ > (U + tie + e_d + M1 r)(1 + 2^-40)`. Then every
   point of `I` is farther than `U + tie`, so `I` holds neither the nearest point nor a
   least point within `tie` of it.
2. **Rising** when `ĝ > (e_g + hUp r)(1 + 2^-40)`: the residual is above zero on all of
   `I`, the distance rises across it, and no least point of the curve's distance lies in
   `I` unless its left end is the start of the domain. That end is then a candidate.
   **Falling** is the same with the sign and the ends exchanged.
3. **Convex** when the lower bound of `h` above is shown above zero: with the terms that
   are not negative on each side, `sLow² + max(ŵ, 0)`, lowered by `1 - 2^-40`, against
   `max(-ŵ, 0) + e_w + M1 r K2 + (d̂ + e_d) M3 r`. The squared distance is then strictly
   convex on `I` and has one least point there. The residual is computed at the two ends
   of `I`, each with its `e_g`:
   - above its bound at the left end: the least point of `I` is its left end, a candidate
     if that is the start of the domain and otherwise not a least point of the curve;
   - below minus its bound at the right end: the same for the right end and the end of the
     domain;
   - below at the left and above at the right: a foot lies strictly between, and is found
     as the next section says;
   - at a clamped domain end with ambiguous residual, its sign is also the sign of
     `(P[end] - X) · (P[j+1] - P[j])`, with the first or last control-point edge in
     increasing parameter order: the omitted knot factor is positive. Differences are
     of inputs. `2^-40` times the sum of absolute products covers their relative rounding
     and that of the dot product in at most 256 dimensions; `2^-1060` covers product
     underflows. If every product has an exactly zero factor, the residual is exactly
     zero;
   - otherwise the residual at an end of `I` is zero to within its bound, and that end is
     the candidate; where that is so at both ends, the nearer of them. This is so at an end
     of the domain as at a boundary between two intervals: the least point of `I` is within
     `(|ĝ| + e_g) / H` of that end in the parameter, and
     [the report](#the-report-for-a-point) says what an end of the domain reached this way means.
4. **Otherwise halved.** An interval that has been halved `depth` times is kept as
   unresolved, with the lower bound of the distance over it. Once `budget` intervals have
   been looked at for a point, every interval not yet looked at is unresolved, with no
   bound on what it holds.

As an interval shrinks about a foot at which `h` is above zero, the lower bound of `h`
tends to `h` itself, so the convex test succeeds after finitely many halvings. That is why
the third derivative is in it: a bound from the second alone does not tend to anything.

### Finding a foot between two ends

A bracket whose left end has a residual shown below zero and whose right end one shown
above. The iterate starts at the middle. At each iterate the residual and `h` are
computed. If the residual is within its `e_g` of zero, the iterate is returned. Otherwise
it replaces the end of the bracket whose sign it shares; if the bracket is then no wider
than `step`, or its ends are neighbouring doubles, it is returned.

*As built.* The next iterate is the Newton step where `h` is above zero, the step is at
most half as long as the one before it, and it lands strictly inside the bracket; it is
the bracket's middle otherwise. So either the steps halve or the bracket does, and the
search ends; a limit of 4096 passes stands behind that, and a search that reached it would
leave its interval unresolved. The draft had asked instead that the pass before had halved
the bracket, which would have made every other pass a bisection and thrown away what
Newton's method had gained.

Newton's method approaches from one side and can leave the other end of the bracket where
it was. So a Newton step shorter than a quarter of `step` is carried half of `step`
further, to land on the far side of the foot. The bracket is then no wider than `step`:
those are the two parameters of the first promise. Where the arithmetic cannot show a sign
that close to the foot, the residual there is within its bound, which is the other half of
that promise.

### Choosing among the candidates

Intervals are taken in increasing order of the parameter. A candidate from a convex
interval that begins where the convex interval of the candidate before it ended is the
same least point, since a function convex on each of two intervals that touch, with a
continuous derivative, is convex on both: the nearer of the two is kept and the other is
not a second answer.

**A candidate is a parameter at or near a least point, not the least point.** The distance
computed at it bounds the least point's from above. From below, a candidate at an end of
the domain, where the least point is that end exactly, is bounded by `d̂ - e_d`. A
candidate of a convex interval is bounded by less: with `H` the lower bound of `h` that
showed the interval convex, half the squared distance lies above its tangent parabola of
curvature `H` at the candidate, whose least value is lower by the squared residual over
`2H`. So the distance at the least point is at least

    floor  =  √( (d̂ - e_d)² - (|ĝ| + e_g)² / H ),  or zero if that is negative

The implementation does not square dimensioned distances. For positive lower distance
`L` it computes an upper bound `q` on `(|ĝ| + e_g)/(√H L)` and uses
`L √((1-q)(1+q))` for `q < 1`, rounding conservatively, or zero otherwise. Overflow
cannot turn a finite candidate's lower bound into infinity. Non-finite measures,
uncertainties, or a non-finite convexity gain are not sign or convexity certificates.

*Found by the tests.* The derivation the consumer checked compared `d̂ - e_d` of one
candidate with another's distance. A parameter returned within `step` of a foot is that
far from it along the curve, and on a curve that crosses a point twice the two computed
distances were `4 × 10^-12` and `2 × 10^-15`, where both least points are at distance
zero: an exact tie was reported as none. The floor above is what was missing.

With `d1`, `e1` the distance and its error at the nearest candidate:

- **`unresolved`** if there is no candidate, or if some unresolved interval's lower bound
  of the distance is at most `(d1 + e1 + tie)(1 + 2^-40)`;
- otherwise **`tied`** if another candidate's floor is at most that;
- otherwise `start`, `end` or `foot`, by the parameter.

**Why this is the nearest of the whole curve.** The distance is continuous on a closed
domain, so it has a least value, reached at a least point of the kinds above. Every
interval was set aside by test 1, which excludes it from holding anything within `tie` of
the nearest; or by test 2, which excludes a least point inside it; or was convex, and gave
its one least point as a candidate or showed it not to be one; or is unresolved and is
reported. So the nearest point is among the candidates, and any other least point within
`tie` of it is a candidate too or lies in an interval that is reported.

**A hint** can only lower `U` after the middles of all spans have seeded it. `U` enters test 1 alone, and what
test 1 sets aside with any `U` that is truly an upper bound holds nothing the promises
speak of.

## Derivatives of the foot, asked for apart

**Built in batch 4**, 2026-11-29; [its record](batch4.md) has what was measured.

`differentiate!(search, controls, points, feet, by-point, by-controls, spans, bounds, reports) -> SearchStatus`

Not computed by `nearest!`, and so costing nothing to a caller that does not ask. `feet` is
`count` parameters, one for each point, as `nearest!` returned them. For each point whose
report here is `given`:

- `by-point`, `dimension` doubles: the derivative of the foot's parameter with respect to
  each coordinate of the point, `C'(t) / h`.
- `by-controls`, `(p + 1) × dimension` doubles, the control points of the span in order and
  the coordinates of each together, and the span into `spans`: the derivative with respect
  to each coordinate of each control point of the span,
  `-(N[j](t) C'(t) + N'[j](t) (C(t) - X)) / h`. A control point outside the span does not
  move the foot.
- `bounds`, two doubles: the largest error of an entry of `by-point`, and of `by-controls`.

Here `h = C'(t) · C'(t) + (C(t) - X) · C''(t)`, the derivative of the residual
`g = (C - X) · C'` along the curve. The residual is zero at a foot, and where `h` is not
zero the implicit function theorem gives the parameter of that root as a function of the
point and of the control points, with these derivatives: differentiate `g = 0` in a
coordinate of `X`, which enters `g` as `-C'`, and in a coordinate of a control point
`P[j]`, which enters `C` as `N[j]` and `C'` as `N'[j]`.

**What the numbers are.** The two formulas evaluated at the parameter given, each within
its bound. At a foot they are the foot's derivatives. `nearest!` returns a parameter within
`step` of the foot, or one whose residual is within its bound of zero, and the formulas'
values differ from the foot's derivatives by a term of the first order in that distance,
which no bound here includes: a caller that needs the derivatives closer asks `nearest!`
for a smaller `step`.

### The report for a parameter

| Report | Meaning |
| --- | --- |
| `derivative-given`, 0 | The entries and the bounds are written |
| `derivative-at-end`, 1 | The parameter is an end of the domain. The foot of a point from which the distance strictly rises at that end does not move, and both derivatives are zero; the foot of a point on the normal at the end has no derivative. Which it is, the residual `nearest!` returned and its bound say, and this call does not look |
| `derivative-at-knot`, 2 | The parameter is a knot at which the second derivative of the curve has two values, one from each side: a knot repeated `p - 1` times, and so every interior knot of a curve of degree 2. `h` has two values there and so has each derivative |
| `derivative-not-shown`, 3 | The computed `h` is not above the bound of its own error: `h` is not shown to be above zero. At a strict least point of the distance `h` is above zero, so the parameter is not shown to be one. It is the point at or beyond the centre of curvature, where the implicit function has no derivative or the root is a greatest point |
| `derivative-no-parameter`, 4 | The parameter is not a number, as for a point `nearest!` left unresolved, or is outside the domain |
| `derivative-not-held`, 5 | A quantity, an entry or a bound is too large to hold |

For every report but the first, every entry of the point and both its bounds are written as
not a number, and its span as zero. A report is not a refusal: the other points of the
batch are answered.

### The bound, derived

With the errors of [what is computed at a parameter](#the-error-of-what-is-computed-at-a-parameter),
on the span the parameter is on:

- `ĥ` is the sum of the squares of the computed `C'` and the computed `w = δ · C''`. Each
  square is within `2 ε1 |Ĉ'| + ε1²` of exact, and `ŵ` within `e_w`, so that

      e_h  =  2 ε1 |Ĉ'|₁  +  D ε1²  +  e_w  +  2^-40 (Σ Ĉ'² + |ŵ|)  +  2^-1060

  the last two terms being the rounding of the sums and what an underflow can lose. `h` is
  shown above zero where `ĥ > e_h (1 + 2^-40)`, and then `h ≥ h_low = (ĥ - e_h)(1 - 2^-40)`.
- A basis value is within `η0 = γ(6p + 2) + τ` of exact, since it is at most one, and a
  basis derivative within `η1 = (γ(6p + 2) + τ) W1 + τ (W1 + 1)`, since the sum of the basis
  contract's `S` over the row is at most `W1`: the `ε` of the curve with one for `A`.
- A numerator `n`, computed as `n̂` with error at most `e_n`, over `h`:
  `n/h - n̂/ĥ = (n - n̂)/h + n̂ (ĥ - h)/(h ĥ)`, so the computed quotient `q̂` is within

      (e_n + |q̂| e_h) / h_low  ×  (1 + 2^-40)  +  2^-40 |q̂|  +  2^-1060

  of exact, the last two terms being the rounding of the division and of this bound's own
  arithmetic.
- For `by-point`, `n = C'_c` and `e_n = ε1`.
- For `by-controls`, `n = -(N[j] C'_c + N'[j] δ_c)` and

      e_n  =  |N̂[j]| ε1 + η0 |Ĉ'_c| + η0 ε1  +  |N̂'[j]| E0 + η1 |δ̂_c| + η1 E0
              +  2^-40 (|N̂[j] Ĉ'_c| + |N̂'[j] δ̂_c|)  +  2^-1060

  each product being off by its two factors' errors, and the sum by its rounding.

A bound is the largest of its entries' bounds. It is of the kind the search's own bounds
are: valid, and built from sums of magnitudes, so that the error measured against it is
small. [The record](batch4.md) has how small.

### Outcomes of this call

- `SearchBadSize`: `controls` does not hold `n × dimension` numbers; `points` is not whole
  points; or `feet`, `by-point`, `by-controls`, `spans`, `bounds` or `reports` is not the
  length the count of points gives it.
- `SearchNonFinite`: a control point or a point has a coordinate that is not finite. A
  parameter that is not finite is a report, not this.
- The sizes are asked first. Either status writes nothing.
- An output that is an input or another output is the typed error `OutputAliased`:
  `by-point`, `by-controls` or `bounds` that is `controls`, `points`, `feet`, the basis's
  knots or one of the other two; and `spans` that is `reports`.
- No point: a success that writes nothing.

Nothing is allocated. Each point costs one evaluation of the curve to the second order and
`(p + 2) × dimension` divisions.

## Outcomes of a call

`SearchStatus` is about the inputs, and a refusal writes nothing.

| SearchStatus | Meaning |
| --- | --- |
| SearchSuccess | Every point has its parameter, its report and its measures |
| SearchBadSize | An array's length is not what the call needs |
| SearchBadTolerance | `step` or `tie` is negative or not a number |
| SearchNonFinite | A coordinate of a point or of a control point, or a hint that is given, is not finite. The whole array of control points is checked: a search of the whole curve uses all of it |

An output that is one of the call's inputs, or another of its outputs, is the typed error
`OutputAliased`.

## What it does not do

- Curves of degree 1, and curves with a knot where the tangent can turn. A corner can be
  the nearest point without being a foot; it needs the derivative from each side, which
  the basis module does not yet give.
- The farthest point.
- Rational curves.
- A choice between two answers.

## Cost

For a search that can visit intervals, the control points of each span are differenced once a call. For
each point, one value evaluation per span plus at most one for a hint; then one for each
span to set it aside or not; then, for each interval that
survives, a few halvings, two evaluations at its ends, and a Newton iteration of a handful
of steps with two more to close the bracket. Endpoint probes use only the first derivative.
Empty and zero-budget batches still validate all inputs but build no span bounds and
evaluate no curve. On one local Windows x86-64 SBCL release build at safety 1, an empty
2D batch on 128 cubic spans took about 20 µs before this change and 0.19 µs afterward
(median of five runs of 100,000 warmed calls afterward). This is not a timing of a
nonempty search or a portable performance guarantee.

## Where the method is read

The convex hull property of a segment and of its derivative: the reference text, 5.7 and
5.6. The bounds over an interval, the tests, the bracket with its Newton step and the rule
for a tie are derived above from those, from the two contracts this module stands on, from
the mean value inequality and from the convexity of a function whose second derivative is
above zero; no text to hand gives them and none was read for them. The draft had named a
chapter on Newton's method in floating point to be read when the batch was built. It was
not read: what the search needs of Newton's method is that a step from inside a bracket
either lands inside it or is replaced, which is derived here.

## Settled with the first consumer before this draft

Its facts of 2026-11-23, each of which the draft is written to.

1. **The globally nearest foot at every step, with no memory.** A previous parameter may
   be offered as a hint for speed, never as a constraint.
2. **A near-tie is reported, not broken.** It would hand the step back.
3. **An end is returned exactly, with a flag** that it is an end and not a foot.
4. **The stopping tolerance is the caller's, in the units of the parameter.**
5. **The residual at the answer is returned with a bound.**
6. **Derivatives of the foot are optional** and cost nothing unless asked for.
7. **Many points against one array of control points.**
8. **A workspace for the search is this batch's**, not the curve module's.

## Settled with the first consumer on the draft

Its answers of 2026-11-23 to the draft's nine questions, and two behaviours it asked the
contract to be written to.

1. **A tie is the difference of the two distances from the point.**
2. **Reports are one array of codes.**
3. **Outcomes are for each point.** It hands back a whole step if any point is tied or
   unresolved.
4. **A bracket no wider than `step` may replace a step that changes the parameter by at
   most `step`.** It is the stronger rule.
5. **A point that exhausts `depth` is reported `unresolved`, and no parameter is returned
   for it.**
6. **Degree at least 2 and no knot where the tangent can turn** covers what it holds.
7. **Hints are an array that may have no entry.**
8. **Derivatives are a call of their own.**
9. **The whole array of control points is checked finite on every call.**
10. **The speed at the foot is returned**, since its own rule declines a foot where the
    speed is at most a small multiple of the size of the control points.
11. **An answer is interior only when its parameter is strictly inside the domain.** The
    report is decided by the parameter, as said above.

## As built: what changed after the derivation was checked

Four things, each found by building or by the tests. The interface is as the consumer
accepted it but for the second. On 2026-11-23 it checked the first by hand and found it
sound, accepted the second, and found no defect in a review that covered all four.

1. **A candidate is not its least point.** The tie rule compared distances computed at
   returned parameters. A least point is only near its parameter, so each candidate now
   carries a lower bound of the distance at the least point itself, the `floor` of
   [the derivation](#choosing-among-the-candidates). The tests found an exact tie reported
   as none.
2. **`make-search` takes a `budget` as well as a `depth`.** A depth alone does not bound
   the work.
3. **A second device, for underflow**, beside the one for rounding, and with it a range of
   scales outside which every point is unresolved.
4. **The rule for when a Newton step is taken** is that it is at most half the step before,
   not that the pass before halved the bracket.

And `differentiate!` is left for a batch of its own.
