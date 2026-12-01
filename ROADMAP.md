# Roadmap

## Where it stands

**Three modules are built**: [B-spline basis functions](docs/spline-basis.md) in batch 1,
[B-spline curves](docs/spline-curve.md) in batch 2, with their derivatives, and
[the nearest parameter to a point](docs/spline-nearest.md) in batch 3. The records of
[batch 1](docs/batch1.md), [batch 2](docs/batch2.md) and [batch 3](docs/batch3.md) have
what was measured, and [batch 3a](docs/batch3a.md) what an outside audit of the three found. The
library's first consumer has reviewed the code of each with tests of its own and found no
defect. [The batch plan](docs/plan.md)
has the order of what follows. That consumer has reviewed batch 3 too and found no
defect. The
derivatives of the nearest parameter are built in batch 4 ([its record](docs/batch4.md)) and
wait for that consumer's review, as do [the feet of a point on an ellipse](docs/conic-ellipse.md),
built in batch 5 ([its record](docs/batch5.md)), and a foot followed from where it was, in
batch 6 ([its record](docs/batch6.md)), and the derivatives of a foot's angle, in batch 7
([its record](docs/batch7.md)), and its radius of curvature and unit tangent at an angle, in
batch 8 ([its record](docs/batch8.md)), and [a parabola by its focus and its vertex](docs/conic-parabola.md),
in batch 9 ([its record](docs/batch9.md)), and the shape of a spline at a clamped end, in batch 10
([its record](docs/batch10.md)). That is the last of the seven things the first consumer asked for. The general
modules of the plan follow: [rotations](docs/rotation.md), whose three batches are built ([batch 11's record](docs/batch11.md), [batch 12's](docs/batch12.md), [batch 13's](docs/batch13.md)),
then [measures](docs/measure.md), which are built ([batch 14's record](docs/batch14.md), [batch 15's](docs/batch15.md)), and [surfaces](docs/surface.md), which are built and reviewed ([the review](docs/review16.md), [the answers](docs/batch16a.md)).

## Before a first module

All four are done, and none of them was code.

1. ~~**The scope, agreed.**~~ Done 2026-11-22: [the design notes](docs/design.md) record
   what the library is, how data is held, how derivatives and branches are reported, and
   that it may depend on the sister library and does not yet.
2. ~~**What the design notes left open**, where the first module met it.~~ Done
   2026-11-23: the layout of a derivative in its array and the conventions for splines
   are fixed by [the first contract](docs/spline-basis.md). How near to degenerate counts
   did not arise, since a basis has no nearly degenerate input that it treats as one.
3. ~~**The consumer's review**~~ Done 2026-11-22: it accepted [the batch plan](docs/plan.md)
   and [the first module's contract](docs/spline-basis.md), answered the contract's five
   questions, and had one convention tightened.
4. ~~**A reference text on splines**~~ In hand since 2026-11-23, for the citation the
   provenance rule asks for: [the reference texts](docs/references.md) name it, its
   edition and the sections the first module reads.

## What a first consumer expects to need

The sister library's order of work came from its first consumer saying what it would use
first, and that kept it from building what nobody called. The same was asked here. This is
that consumer's list, a constraint solver written in Coalton, in the order it expects to
reach each need. It is a ranking, not a commitment, and nothing in it is started.

1. **Curves of the plane**, for a solver that holds points on them and makes them tangent:
   - B-spline basis functions and their derivatives to the order needed, with the
     derivatives at the ends.
   - The parameter of the nearest point of a curve to a given point: a global start, then
     a safeguarded Newton iteration. It is called for every held point at every step, so
     its cost per call matters.
   - For an ellipse: nearest and farthest points, the parameter of a given point, the
     radius of curvature, the quadrant points.
   - For a parabola: parameter, derivative, radius of curvature, construction from a
     focus.
   - Every such parameter with its derivative with respect to the inputs, by the implicit
     function theorem, so that a solver's Jacobian stays exact.
   - Lines, circles and arcs need only trigonometry; the consumer does those itself.
2. **Rotations**, for placing rigid bodies:
   - The exponential and the logarithm between a rotation vector and a unit quaternion,
     with series near zero and a branch near a half turn.
   - Composition, and the left and right Jacobians.
   - A quaternion and its negative treated as the one rotation they are.
   - The angle about an axis followed continuously across whole turns.
3. **Primitives whose derivatives behave where they kink**:
   - Distances and angles between points, lines, planes and axes.
   - An angle from the arctangent of a cross product and a dot product, never from an
     arccosine near its ends.
   - The distance between two lines with the parallel case named.
   - Where a derivative does not exist, the call says so and returns none.
4. **Later**: nearest points on a plane, a cylinder, a cone and a sphere, and on a curve
   of space. Freeform surfaces are a modelling kernel's.

Its terms are the sister library's: every contract holds or refuses by name; each batch is
reviewed from an export of a commit, against exact or high-precision arithmetic, by tests
the author has not seen; the four questions are asked of every routine; nothing is copied.
Where a consumer has an existing implementation it must agree with, agreement is the
consumer's to judge, and a difference has to be explainable, not zero.

## Candidates beyond that list

Named so that the boundary can be argued about, not as a plan.

- **Predicates of the plane**: orientation of three points, a point against a circle
  through three, a point against a segment. The exact sign, or a refusal.
- **Intersections** of lines, circles, arcs, ellipses and splines, with multiplicity
  reported and tangency named.
- **Knot insertion and subdivision** of a spline.

## Refused

- A modelling kernel: solids, boolean operations, topology, tessellation.
- Any tolerance, unit or drawing convention chosen by the library.
- A second linear algebra. What a module needs of that kind it takes from coalton-linalg.

## Tooling shared with the sister library

The check runner, the dependency registration, the toolchain checker and the two rosters'
machinery were copied from coalton-linalg, so that this repository can be cloned and
checked alone. They are two copies now. If the same change is ever needed in both, that is
the moment to lift them into one place both depend on, and not before. Until then each
library tells the other before changing its copy in a way the other should follow.

Hosted continuous integration on the pinned toolchain is wanted by both and built by
neither.
