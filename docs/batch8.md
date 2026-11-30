# Batch 8: the radius of curvature and the unit tangent of an ellipse

State: completed 2026-11-29; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It waits for the first consumer's
review.

The fifth of the seven things the consumer asked for, which it numbers G5.

## What was built

`curvature-radius!` and `tangent!`, in package `coalton-geometry/conic/ellipse`, to
[their section of the contract](conic-ellipse.md#the-shape-at-an-angle): for a batch of
angles, the radius of curvature of the ellipse there, and its unit tangent in either
sense, each with its derivatives in the two radii, the angle, the cosine and the sine.
Neither takes a search. A new status, `EllipseBadSense`.

The refusals of an ellipse were in the call that loads one into a search's workspace. They
are now a function of their own, which that call and these two ask, so that there is one
copy of them.

## Where the method was read

Nowhere. The radius of curvature of a parametric curve and the derivative of a unit vector
are in any text of the calculus; the formulas are derived in the contract.

## What was measured

### Against exact arithmetic

Each number given is compared with its formula in rational intervals, with the sine and
cosine of the angle summed from their series and each square root enclosed to a part in
2^200.

| | |
| --- | --- |
| Ellipses | 54: nine pairs of radii, in either order, a circle, two near circles, ratios to 40, to 7000 and to 10^120, and radii near 10^-70; six pairs, of one angle, of no one angle, a quarter turn, and of lengths 5 × 10^50 and 10^-60 |
| Angles of each | 14: zero, 10^-9, the doubles nearest a quarter and a half turn, and ten more to 9 either way |
| Numbers given | 1526 sets, six of a radius or twelve of a tangent, each number within the bound the contract gives for it |
| Not held | 6, all among the known cases below |
| The worst error | 0.144 of its bound |

### The formulas themselves

An exact evaluation of a wrong formula would pass that. So each formula of a derivative is
held to what it is the derivative of, in the same exact arithmetic: for four ellipses at
six angles, each of the five numbers is moved by 2^-40 each way, and the radius and each
number of the tangent move by their derivatives times that, to a part in 10^9. 360
differences.

### Answers known in advance

Radii 5 and 2 at the two ends: radii of curvature 4/5 and 25/2, tangents along the other
axis, turning with the angle at 5/2 and 2/5. A pair of length 5: every length five times
as long, and the derivatives in the pair `ρ c / k` and `ρ s / k`. A circle: its radius at
every angle, which does not move with the angle and moves one for one with the two radii
together, and a tangent that turns one for one with the angle. Radii 10^200 and 10^-200:
no radius can be held at either end, and at the end of the long axis no rate of turning.
Radii 10^200 and 10^-100 at the end of the long axis: every other number is finite and the
radius underflows to nothing, and none is given. A pair of length above the largest double:
every number of a tangent would be finite and none right, and none is given.

### Refusals, a batch and its angles, allocation

Every size; an angle or a number of the ellipse that is not finite; a radius of zero or
below; a rotation of no direction; a sense of 0, 2, 1/2, the double below -1, and one that
is not finite; no angle at all, which is a call with nothing to do; the radii of curvature
of one angle written over the ellipse. A batch of four angles is its angles, bit for bit,
and the other sense is every number of the tangent with its sign changed. Through loops
compiled in another file and package, at both safety policies: 0 bytes a call.

### The scale sweep

| Entry | Across the sweep |
| --- | --- |
| The radius of curvature, the radii scaled | exact from 2^-1020 to 2^1020 |
| The radius of curvature, the pair scaled | exact from 2^-1000 to 2^1020; at 2^-1020 a derivative is itself too small to be a normal number |
| The unit tangent, the radii scaled | exact from 2^-1020 to 2^1000; at 2^1020 a derivative is itself too small to be a normal number |
| The unit tangent, the pair scaled | the same |

The sweep moves the two radii together, or the pair. It does not move them apart, and the
contract's promise is for radii and a pair between 2^-250 and 2^250: the family above has
radii 10^120 apart inside that, and the known cases have what happens beyond it.

### The aliasing roster

Both are members. The six numbers of one angle's radius of curvature are as many as the
ellipse's: refused. An angle and its sense may be one array where the angle is 1 or -1, and
neither is written: the same.

## What the planted defects showed

`tests/plants/batch8.py`: 22 planted, 22 caught on the first run, none invalid, and the
restored source passes. Each ran against this batch's tests and the two rosters alone, 18
seconds a run.

Two plants of [batch 5's roster](batch5.md) have their sites in the refusals that moved
into a function of their own, a radius of zero accepted and a rotation of no direction
accepted. Both were run again against the whole suite, and both are caught.

## Limits

- **No timing was taken.**
- **No bound is written beside a number.** The bounds are in the contract, as multiples of
  the numbers themselves and of `ρ / a`, `ρ / b` and the rates of turning, which a caller
  has.
- **Beyond radii and a pair between 2^-250 and 2^250 nothing is promised.** What was seen
  there is above.
- **The angle is taken as the double it is.** An angle known only to within a bound moves
  the radius and the tangent by their derivatives in it, which are given.
