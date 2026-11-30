# Batch 10: the shape of a plane curve at a clamped end

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It waits for the first consumer's
review.

The last of the seven things the consumer asked for, which it numbers G7.

## What was built

`end-shape!`, in package `coalton-geometry/spline/curve`, to
[its section of the contract](spline-curve.md#the-shape-at-a-clamped-end): for each end
asked for of a plane curve clamped there, the unit direction in which the curve leaves the
end, its signed curvature there as it is traversed from that end, and the derivatives of
both in the three control points at the end. A new type, `EndStatus`.

## Where the method was read

Nowhere new. The first and second derivatives of a curve at a clamped end, in its first
three control points and first two knot spans, follow from the derivative of a B-spline
the basis module already implements, and the curvature of a plane curve is its usual
formula; the contract derives the closed form.

## What was measured

### Against exact arithmetic

Each number given is compared with its formula in rational intervals, with the length of
the first leg enclosed to a part in 2^200.

| | |
| --- | --- |
| Curves | 63: degrees 1, 2, 3 and 5, of one span and of several, with even and uneven knots, a first span a ten-millionth of the next, and a knot repeated inside; control points within 1, within 10^-3 and within 10^60 of the origin, and 10^4 times their own spread away from it |
| Ends | 138, both of each curve and the known cases |
| Given | 134, seventeen numbers each, each within the bound the contract gives for it |
| No direction, not held | 1 and 3, all among the known cases below |
| The worst error | 0.172 of its bound |

### Against the curve itself

The closed form is not what `evaluate!` computes, so each is a check of the other: at
90 ends the direction is that of the first derivative `evaluate!` gives at the
end's parameter, to a part in 10^12, and the curvature is the cross product of its first
and second derivatives over the cube of the speed, to a part in 10^7, with the direction
turned about and the curvature's sign changed at the last end. Those derivatives are sums
over the control points, good to a part in 10^16 of the largest coordinate, so an end
whose first leg is less than a hundredth of that is left out of this comparison, and is
still held to exact arithmetic above.

### The formulas of the derivatives

For four triples of control points and three weights, each coordinate of each point is
moved by 2^-40 each way, in exact arithmetic, and the direction and the curvature move by
their derivatives times that, to a part in 10^9; the direction does not move with the
third point. 216 differences.

### Answers known in advance

A quadratic through (0, 0), (1, 0), (1, 1): it leaves the first end along x with
curvature 1/2, to the left, and the last along -y with curvature -1/2. A curve of degree
one on two control points: its leg, no curvature, and every derivative of the curvature
nothing. Three control points in a line: no curvature, which changes as the third leaves
the line at `w / |L1|²`. A first leg of no length: no direction at that end, and the other
end has its own. Control points at opposite ends of the format, and a first leg of 10^-200
before a second of 1: not held.

### Refusals, a batch and its ends, allocation

Every size; an end that is neither; a first end and a last end that are not clamped, each
with its other end still answered; a coordinate that is not finite in each of the six
control points two ends use, and in one that only the other end uses, which the end asked
for does not see; no end at all, which is a call with nothing to do; the numbers of two
ends written over seventeen control points, those of one end over the basis's own knots,
and the reports over the ends asked for. A batch of three ends, one of them twice, is its
ends, bit for bit. Through a loop compiled in another file and package, at both safety
policies: 0 bytes a call.

### The scale sweep, and the defect it found

| Entry | Across the sweep |
| --- | --- |
| The control points scaled, the knots left | exact from 2^-512 to 2^400; from 2^510 a derivative of the curvature is itself too small to be a normal number; at 2^-520 and below those derivatives are too large to hold and both ends are refused, the direction with them |

**As first written the call was wrong from 2^520 up**, and the sweep said so: the weight
was divided by the length of the first leg twice before it met anything else, which is
2^-1040 at that scale and loses its last places, and nothing at all from 2^537; the
curvature then came out a few parts in 10^13 off, and then zero, with no report. Each
factor is now divided by the length before it meets the others, so that no product is
smaller than the number it is on the way to. A plant that puts the old order back is in
the roster, and only the sweep catches it.

### The aliasing roster

`end-shape!` is a member. The numbers of two ends are as many as seventeen control
points': refused. The reports of two ends are as many as the ends asked for: refused.

## What the planted defects showed

`tests/plants/batch10.py`: 24 planted, 24 caught, and the restored source passes. Each ran
against this batch's tests and the two rosters alone, 13 seconds a run.

**Three were invalid as first written**: each left a name unused, which the build refuses,
so nothing was tested. They were rewritten to a mistake that compiles: the last end taken
to be clamped where all but its last knot are one; the three control points of the last
end taken in the first end's order; and the basis's knots left out of what the output may
not be.

## Limits

- **No timing was taken.**
- **The plane only.** A direction exists in any dimension; the signed curvature does not.
- **A clamped end only.** Elsewhere `evaluate!` gives the derivatives a caller needs.
- **A first leg of no length is reported, not resolved.** The curve may leave such an end
  in the direction of its second leg; this call does not say so.
- **Where the derivatives of the curvature cannot be held, nothing is given**, the
  direction included.
- **No bound is written beside a number.** The bounds are in the contract.
