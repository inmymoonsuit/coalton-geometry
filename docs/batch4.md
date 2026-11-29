# Batch 4: the derivatives of a foot

State: completed 2026-11-29; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It waits for the first consumer's
review.

This is the first of seven things the consumer asked for in the order it needs them, which
it numbers G1 to G7; [the plan](plan.md) has the order.

## What was built

`differentiate!`, in package `coalton-geometry/spline/nearest`, to
[its section of the search's contract](spline-nearest.md#derivatives-of-the-foot-asked-for-apart):
for a batch of points and the parameter of each one's foot, the derivative of that
parameter with respect to each coordinate of the point and of each control point of the
foot's span, a bound on the error of each, and a report where there is no derivative.

It uses the search's handle and its workspaces, and one evaluation of the curve a point.
The search's routine that evaluates the curve and measures the result was split in two for
it, so that the evaluation's own status can be read; the search is otherwise as it was, and
its planted defects are each still caught.

## Where the method was read

Nowhere. The formulas are the implicit function theorem applied to the residual, and the
bound is derived in the contract from the bounds the search already had.

## What was measured

### Against exact arithmetic

Every entry given is compared with the same formula evaluated in exact rational arithmetic,
from the exact basis functions and the exact curve at the parameter as the double it is.

| | |
| --- | --- |
| Curves | 20, of degrees 2 to 5, in one, two and three dimensions, one family 10^6 from the origin |
| Parameters | 120, the feet `nearest!` found and the known cases |
| Derivatives given | 93 points, each entry within the bound returned for it |
| At an end of the domain | 20 |
| At a knot where the bending has two values | 1 |
| Not shown | 2 |
| The worst error | 0.018 of its bound |

**The bounds are loose by a factor of about fifty** on these curves. They are sums of
magnitudes, as the search's own are. They are valid, and a caller that compares a
derivative with its bound learns that it is at least that good.

### The formula itself

An exact evaluation of a wrong formula would pass the comparison above. So the formula is
held to what it is the derivative of: on a cubic of the plane, with the point and then each
control point of the span moved by 2^-24 in each coordinate, the exact foot, isolated in
rationals by the search's own reference, moves by the derivative times that, to a part in a
thousand. Ten differences.

### Answers known in advance

The parabola y = x² seen from (0, -1): the foot is the vertex, `h` is 3, and the derivative
is a third along the parabola's tangent and zero across it. From its centre of curvature at
(0, 1/2), where `h` is exactly zero, and from above it, where the vertex is a greatest
point: not shown. The same parabola 1000 and 10^6 from the origin, seen from 10^-3 to 10^-9 inside its centre
of curvature, where `h` is small and its error is most of a derivative's: eight cases, each
given and within its bound. Each end of the domain; a parameter that is not a number, one outside the
domain and one that is not finite; a parabola 2^600 across, too large to hold. A quadratic
at its interior knot, which has no derivative, and beside it, which has; a cubic at its
simple knot, which has.

### Refusals, a batch and its points, allocation

Every size; a control point or a point that is not finite, with nothing written; the sizes
asked before the values; no point at all; an output that is an input or another output. A
batch of six points is its points, bit for bit. Through a loop compiled in another file and
package, at both safety policies: 0 bytes a call.

### The scale sweep

| Entry | Across the sweep |
| --- | --- |
| The curve and the points scaled | exact from 2^-520 to 2^400. From 2^510 `h`, a product of two lengths, cannot be held; below 2^-600 the number added for underflow is all there is of its bound and no derivative is shown. Both are limits |
| The knots scaled | exact from 2^-400 to 2^520, with the same two limits at the other ends |

### The aliasing roster

`differentiate!` is a member. With two points of the plane, the points, their derivatives
and the bounds have four entries each, and the spans and the reports two; each such pair
has an output in it and is refused.

## What the planted defects showed

Fifteen edits to the source of `differentiate!`, each applied alone and each caught:
`python tools/plants.py tests/plants/batch4.py`. The seventeen of the search were run again
on the source as changed, and each is still caught.

| Planted | Noticed first by |
| --- | --- |
| `h` taken to be the squared speed, with nothing for the curve's bending | the known answers |
| The derivatives in the control points with their sign lost | the known answers |
| Those derivatives without the gap times the basis's own derivative | the known answers |
| A derivative given where `h` is below zero | the known answers |
| The end of the domain differentiated as a point inside it | the known answers |
| A parameter that is not a number let through to the evaluation | the known answers |
| A knot where the bending has two values reported as too large to hold | the known answers |
| Bounds taken to be one number a point | the known answers |
| The bounds allowed to be the array of points | the aliasing roster |
| The points not looked at for a number that is not finite | the refusals |
| The derivatives in the control points placed a row of the basis apart | the known answers |
| The span never written | the known answers |
| A point with no derivative left with what was there before | the known answers |
| The bound of a derivative with nothing for the error of `h` | the known answers |
| The bound of a derivative in the point with nothing for the error of the curve's own derivative | the curves against exact arithmetic |

**The first run of this roster did not catch one of the fifteen**, and one was not a test.

- *The bound with nothing for the error of `h`* as first written left a name unused, so the
  compiler warned, the build was refused and nothing was tested. Written so that it
  compiles, it was missed: no case had an `h` small enough beside its own error for that
  term to matter. The parabola seen from just inside its centre of curvature was added, and
  it is caught.

## Limits

- **No timing was taken.**
- **The derivatives are of the root of the residual at the parameter given.** The distance
  of that parameter from the foot is not in the bound; the contract says so.
- **An end of the domain is reported and not decided.** Whether the foot moves there is in
  the measures `nearest!` returned.
- **Degrees above 5 and dimensions above 3 were not tested.**
