# Nearest points on surfaces of space

**State: two of three passes are built, 2026-11-30.** Every call is right in the general
position at ordinary sizes, every report is reached at a place known by hand, the plane
promise is held, and refusals and batches are tested. Nothing is promised yet of extreme
sizes, bounds or allocation, and a point very near an axis that is not along a coordinate
is the last pass's to settle. This page is the whole module blocked out before any of it is detailed: what
it holds, the shape every call shares, and the three passes it is built in. Numbers,
bounds and the wording of promises are left for the last pass on purpose.

Package `coalton-geometry/surface`, in [`src/surface.ct`](../src/surface.ct). It stands
beside [the measures](measure.md) and repeats none of them.

## What it is for

Where on a surface a point is nearest, how far that is, and which way the surface faces
there. A caller that holds a point on a surface, or a surface against a point, needs those
three and how the distance moves with the point; and it needs to be told the places with
no single answer: the centre of a sphere, the axis of a cylinder, the apex of a cone.

## The calls

Every call has one shape, which is `point-plane!`'s: a batch of points against a batch of
surfaces, seven doubles written for each, and a report for each.

    point-X!(points, surfaces, out, reports) -> SurfaceStatus

    out, for each:  signed distance, nearest point (3), unit normal at it (3)

The distance is positive outside the surface and negative inside. The unit normal is the
gradient of the distance in the point, so no gradient is written apart. A circle has no
inside: its distance is not below zero, and its direction is the unit vector from the
nearest point to the point given.

| Call | The surface, as doubles | Where there is no single answer |
| --- | --- | --- |
| `point-sphere!` | centre (3), radius: 4 | the point is the centre |
| `point-cylinder!` | axis as a line (6), radius: 7 | the point is on the axis |
| `point-cone!` | apex (3), axis direction (3), half angle as cosine and sine: 8 | the point is on the axis inside; and the apex, which is nearest to a whole region and has no normal |
| `point-circle!` | centre (3), normal (3), radius: 7 | the point is on the circle's axis |

**The plane is built already**: `point-plane!` of the measures is the nearest point on a
plane, and this module points to it.

**The curve of space is the circle.** A spline curve of space is the spline module's own
extension, later, on the search it already has; an ellipse of space is the ellipse module
in a plane's frame, later.

## Reports

One set for the module, in the measures' words where they are the same.

| Report | Meaning |
| --- | --- |
| given | The seven numbers are the answer |
| not held | A number of the exact answer is past the top of the format; the rest is written |
| no direction | The surface's own direction is nothing: an axis or a normal of three zeros |
| no surface | A radius that is negative or no number, a half angle that is no angle |
| many nearest | The point is where every direction is as near: the distance is written, the nearest point and normal are not |
| at an apex | The nearest point is the cone's apex: distance and point are written, the normal is not |
| on the curve | The point is on the circle: the distance, of nothing, and the point are written, the direction is not |

Statuses are the measures': success, a bad size, a number given that is not finite. Any
status but success writes nothing.

## What is carried over, undetailed

These are the library's standing terms. They are named here so that the first pass leaves
room for them, and they are filled in by the last.

- The plane promise: every third number given as zero, every third number written is zero.
- Sizes from the smallest number there is to the largest a promise allows.
- No tolerance of the library's own: a place with no answer is as the arithmetic finds it.
- A bound for every number written, and no allocation in a call.
- Inputs and outputs that are the same array, answered for.

## The three passes

Each pass is one commit over the whole module. Nothing is refined in one call while
another is not yet blocked in.

| Pass | What is done to all four calls | What is run |
| --- | --- | --- |
| 1. Blocking, built | The package, the statuses and reports, every call written by its short formula and right in the general position; this page's tables made true. One test a call, against exact arithmetic, at ordinary sizes | The module's own tests while building; both complete checks once at the commit |
| 2. Shapes, built | The places with no single answer found and reported; radius of nothing; the cone's regions; the plane promise; the batch and aliasing rosters | The same |
| 3. Refining | Extreme sizes, the bounds and their wording, allocation, planted defects, the scale sweep. Then one independent review of the whole module, and one batch of answers | The same, the planted defects once, and the review |

**One review, at the end, of the module whole**, by a reader given the commit and this
contract and none of the tests, as before. The earlier modules were reviewed batch by
batch; this one is small enough, and alike enough across its calls, that three reviews
would find the same things three times.

## What the first pass measured

Each call against the same answer worked in rational numbers, with every root enclosed to
`2^-200`: 300 problems of ordinary size in the general position, and five known by hand.
1,152 answers given and 48 at an apex, each number within `2^-44` of the size of its
problem, which is a blocking tolerance and no promise. One entry a call in the scale
sweep, with every length scaled from the smallest number there is to `2^1020`; and one in
the aliasing roster. Both complete checks pass at safety 1 and safety 0.

The circle's two numbers in the half plane of its axis are formed in units of the larger
of the offset and the radius: as first written they were formed at their own size, and
among the smallest numbers the direction lost its places, which the sweep found.

## What the second pass measured

- **Every report at a place known by hand**, 37 of them: a centre, an axis and a surface's
  own point; a cone's apex, behind it on and off the axis, level with it along the side,
  and its axis inside; a point of a circle; no axis, a radius below nothing, a half angle
  whose cosine or sine is not above zero; and an offset too large to hold.
- **A radius of nothing is a surface**, as proposed: a sphere and a circle of nothing are
  a point, which is nearest from everywhere, and a cylinder of nothing is its axis. At that
  point or on that axis the distance is nothing and no direction is written, under the
  report of many nearest for a sphere and a cylinder, and of on the curve for a circle.
- **The plane promise**: 300 problems with every third number given as zero, but of a
  circle's normal, which is then along the third axis. Every third number written is zero
  exactly, and every other number is held as in space: 1,126 given and 74 at an apex.
- **Refusals** write nothing: four wrong sizes and every place of every input made
  infinite or not a number, for each call. **Batches**: each answer of a batch of mixed
  reports is what it is alone, bit for bit.

**Left for the last pass, found here**: a point on an axis that no double holds exactly,
such as an axis along `(2, 2, 1)`, is not found to be on it, since a rounding is left
across the axis; the measures met the same and it is settled as they settled it.

## Left open, each with what is proposed

1. **The cone is one nappe**, from the apex along the axis direction. A caller with both
   asks twice, with the direction reversed.
2. **The cone's half angle is given as its cosine and its sine**, both positive, as the
   ellipse's rotation is given, and not as an angle: no sine or cosine is then taken in
   the call. As built, the pair may be of any length and is brought to length one.
3. **A radius of nothing is a surface**: a sphere that is a point, a cylinder that is its
   axis. Only a negative radius is none.
4. **The cylinder and the cone have no ends.** Capped and trimmed surfaces need their
   edges looked at and are a modelling kernel's.
5. **Second derivatives are not written.** The normal is the first; how the normal turns
   as the point moves is a later batch if a caller asks.
