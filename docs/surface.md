# Nearest points on surfaces of space

**State: built, 2026-11-30, in three passes over the whole module, and reviewed** by a
reader given the commit and this page and none of the tests: [the review](review16.md) is
kept as its reviewer wrote it, and [the answers](batch16a.md) say what each finding
changed. Where they changed a promise this page says so. The module was
blocked out whole before any of it was detailed: every call in the general position
first, then the places with no single answer, then sizes, bounds and allocation.
[What each pass measured](#what-was-measured) is at the end.

Package `coalton-geometry/surface`, in [`src/surface.ct`](../src/surface.ct). It stands
beside [the measures](measure.md), whose conventions and arithmetic it shares, and repeats
none of them.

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

The distance is above zero outside the surface and below it inside. The unit normal is the
gradient of the distance in the point, so no gradient is written apart. A circle has no
inside: its distance is not below zero, and its direction is the unit vector from the
nearest point to the point given, which is the gradient of that distance.

| Call | The surface, as doubles | Where there is no single answer |
| --- | --- | --- |
| `point-sphere!` | centre (3), radius: 4 | the point is the centre |
| `point-cylinder!` | a point of the axis (3), the axis's direction (3), radius: 7 | the point is on the axis |
| `point-cone!` | apex (3), the axis's direction from the apex (3), the cosine and the sine of the half angle: 8 | the point is on the axis inside; and the apex, which is nearest to a whole region and has no normal |
| `point-circle!` | centre (3), the normal of its plane (3), radius: 7 | the point is on the circle's axis |

**The plane is the measures'**: `point-plane!` is the nearest point on a plane.

**The curve of space is the circle.** A spline curve of space is the spline module's own
extension, later, on the search it already has; an ellipse of space is the ellipse module
in a plane's frame, later.

## Conventions

- **A direction is three doubles of any length but nothing**, as in the measures: an axis
  and a normal are not asked to be of length one, and no answer depends on their length.
- **A cone is one nappe**, from the apex along the axis's direction, with no end. Its half
  angle is given as a cosine and a sine, both above zero; the pair may be of any length
  and is brought to length one. **A pair of any ratio is a cone.** Where one of the two is
  no more than `2^-1075` of the other it is nothing once the pair is of length one, and the
  answers are those of the cone it then is, a plane's half or the axis alone, which are
  the given cone's to within the promise. *As built first*, a point on the axis inside a
  cone whose cosine was so lost was reported as at the apex, with a distance of the wrong
  sign; [the review](review16.md) found it. A caller with both nappes asks twice, with the
  direction reversed.
- **A cylinder and a cone have no ends.** Capped and trimmed surfaces need their edges
  looked at and are a modelling kernel's.
- **A radius of nothing is a surface**: a sphere and a circle of nothing are a point,
  nearest from everywhere, and a cylinder of nothing is its axis. A radius below nothing
  is no surface.
- **Where every third number given is zero, every third number written is zero exactly**,
  but of a circle's normal, which is then along the third axis: the plane promise of the
  measures. A sphere is then a circle of the plane, a cylinder two lines and a cone two
  rays.
- **Inputs are read whole before an answer is written**, so the answers of a cylinder or a
  circle, which are seven numbers as it is, may be written over it.
- **A difference of two points is taken as the doubles give it**, and every promise is of
  that difference, as in the measures.
- **Arithmetic is IEEE double with the floating-point traps off**, as the library's own
  loading leaves them and as [the basis module](spline-basis.md) says of the whole
  library. A caller that turns them on gets a signal where this page says report 1.

## Statuses and reports

A status is about the inputs, and any status but success writes nothing: a length that is
not what the call needs, or a number given that is not finite. An empty batch is a
success.

| Report | | What is written |
| --- | --- | --- |
| 0 | `surface-given` | All seven numbers |
| 1 | `surface-not-held` | Nothing: a number of the answer, or the difference of the point and the surface's own, is past the top of the format |
| 2 | `surface-no-direction` | Nothing: an axis or a normal of three zeros |
| 3 | `surface-no-surface` | Nothing: a radius below zero, or a half angle whose cosine or sine is not above zero |
| 4 | `surface-many-nearest` | The distance alone: the point is where the surface is as near in every direction about it |
| 5 | `surface-at-apex` | The distance and the apex: the cone has no normal there |
| 6 | `surface-on-curve` | The distance, which is nothing, and the nearest point of the circle: a point of a circle has no direction from it |

A place not written is written as not a number. **Where more than one report would do,
the first of these is given**: no direction, no surface, not held.

**The point written under `surface-on-curve` is the nearest point of the circle**, the
centre and the radius out along the direction from the axis, as under `surface-given`. It
is the point given to within the promise of a nearest point, and not bit for bit: *as
written first*, this page said "the point", and [the review](review16.md) measured 793 of
1,720 such answers that differ from the point given in their last places.

**No tolerance decides a report.** A point is at a centre, on an axis or at an apex as the
arithmetic finds it:

- **A sphere's centre** is the point whose difference from it is three zeros. The distance
  written is the radius, below zero.
- **On an axis** is a point with nothing of its offset across the axis, after the part
  along it has been taken away twice; or with what is left being a rounding that lies
  along the axis: brought to length one, less than half of it is across. A cylinder writes its radius below zero; a cone, inside,
  the distance to its side, below zero; a circle, the distance to every point of it. A
  point that is on an axis in exact arithmetic and not in doubles is `surface-given`, with
  a distance within its promise and a direction the promise says nothing of, as below.
- **At an apex** is a point not ahead of the apex along the cone's side: with `h` its
  height along the axis and `r` its distance from it, `c h + s r` not above zero. That is
  the apex itself, everything behind it, and the points level with it along the side; and
  on the axis, the points not above the apex. The distance written is the point's distance
  from the apex, which is not below zero.
- **On a circle** is a point whose two numbers in the half plane of the axis, its height
  and its distance from the axis less the radius, are both nothing as the doubles give
  them.
- With a radius of nothing, the centre of a sphere and the axis of a cylinder are reported
  as many nearest with a distance of nothing, and the centre of a circle as on the curve.
  **The two are not alike, and are left so**: a sphere or a cylinder of nothing has one
  nearest point there, the point given, and it is not written, since the report that has
  no direction and one point is the circle's; a caller that meets a distance of nothing
  under many nearest has the point already.

## What is promised

With `r` the length of the difference of the point and the surface's own point as the
doubles give it, `R` the radius, which for a cone is nothing, `ρ` the point's distance
from the axis, `d` the distance itself, and `ε = 2^-48`.
Every bound has `2^-1072` added, for the roundings among the smallest numbers; and each
number of a nearest point has a rounding of itself added, which is half its last place as
it is written.

| | The distance | Each number of the nearest point | Each number of the direction |
| --- | --- | --- | --- |
| Sphere | `ε (r + R)` | `ε R` | `ε` |
| Cylinder | `ε (r + R)` | `ε r + R ε r / ρ` | `ε r / ρ` |
| Cone | `4 ε r` | `4 ε r + 2 r (ε + ε r / ρ)` | `ε + ε r / ρ` |
| Circle | `2 ε (r + R)` | `R ε r / ρ` | `ε + ε r / ρ + 2 ε (r + R) / d` |

- **`ε r / ρ` is how well the direction from an axis is known**: a point close to the axis
  beside its distance from the surface's own point has a direction from the axis that is
  poorly known, in that proportion, as the measures say of a point and a line. Where it
  is one or more the promise of the direction and of the nearest point says nothing but
  this: **under `surface-given` every number is a number; the direction is of length one
  to `4 ε`; a cylinder's is across its axis to `4 ε`, and a cone's leans from its axis by
  the sine of the half angle to `4 ε`; and a circle's nearest point is in the circle's
  plane to `4 ε R` and the roundings of its own three numbers.**
- **A circle's direction is poorly known near the circle too**, in the proportion of the
  sizes to the distance `d`, since it is the direction of a small difference.
- **At an apex** the distance is within `4 ε r` and the apex is written bit for bit. A
  point given within `2 ε r` of the line where the apex begins to be nearest may be
  reported either way, and its distance is within the promise either way.
- **`surface-many-nearest` is reported only for a point within `ε r` of the axis**, and
  its distance is then within `2 ε (r + R)`.
- **`surface-on-curve` is reported only for a point within `2 ε (r + R)` of the circle.**
- **`surface-not-held` is reported only where a number of the answer is past the top of
  the format**, as the arithmetic rounds it, or the difference of the points is. A product
  or a sum on the way that is past the top where the answer is not is formed another way:
  a distance less a radius in units of the larger; and a number of a nearest point, where
  a part of it or a sum of its parts is past the top, from the halves of its parts, each
  formed as a half. *As built first*, only a sum of a cylinder's three parts was so
  formed: a part past the top by itself, of a cylinder's nearest point or a cone's, was
  reported as not held, and [the review](review16.md) found both.
- **No call allocates.**

## What was measured

**The first pass**, blocking: each call against the same answer worked in rational
numbers, with every root enclosed to `2^-200`: 300 problems of ordinary size in the
general position, and five known by hand; 1,152 answers given and 48 at an apex. The scale
sweep found that the circle's two numbers in the half plane of its axis lost their places
among the smallest numbers, and they are formed in units of the larger of the offset and
the radius.

**The second pass**, shapes: every report at 37 places known by hand; the plane promise
over 300 problems, with every third number written zero exactly; refusals, which write
nothing, for four wrong sizes and every place of every input made infinite or not a
number; and batches of mixed reports, each answer what it is alone, bit for bit.

**The third pass**, refining:

- **Every size.** 1,500 problems, each of the four surfaces: 4,511 answers given, 13 not
  held, 598 with many nearest, 758 at an apex and 21 on the curve. The worst number of a
  nearest point is at 0.90 of its bound, which is the rounding of its own last place;
  the worst distance at 0.08 and the worst direction at 0.05; and among the smallest
  numbers the worst of any kind at 0.24. Lengths from the smallest number there is to `2^1023`;
  axes and pairs of every length; radii of nothing, a millionth of the offset and a
  million times it; points a hair apart at `2^52` from nothing; points on and beside an
  axis, by steps from `1` to `2^-60` of the offset, for an axis no double holds, one along
  a coordinate and one of whole numbers; points on axes whose numbers are one number, such as `(1, 1, 0)`, and beside them;
  points of each surface and beside it; and three problems at the top of the format.
- **A point on an axis that no double holds** is settled as the measures settled it: the
  unit part across the axis has its part along taken away once more, and where less than
  half is left the point is on the axis. On an axis such as `(1, 1, 0)` what the arithmetic
  leaves of a point on it is along the axis exactly, and without this it was written as
  the direction from the axis. Otherwise what is left is across the axis to a
  rounding, which the tests hold of every direction written.
- **At the top of the format** two things were formed another way, each with a fixture
  that fails without it: a distance less a radius, where the distance from the centre is
  past the top and the difference is not; and a cylinder's nearest point, where two of its
  three parts are past the top together.
- **The tests' own reference was wrong twice**, and the library right: a point exactly on
  an axis was given a part across it by the root in the reference's unit vector, and its
  distance from a circle was taken along a direction it does not have.
- **Allocation**, through loops compiled in another file and package: 0 bytes a call of
  four, for each call.
- **The planted defects.** `tests/plants/surface.py`: 38 planted, 38 caught, and the restored source passes: 35 in one run, and the three that take what a rounding left along an axis for a part across it once the fixtures on even axes were added, which the first run showed were wanted. Two more were planted and taken out as no defects: a length checked against another that is checked to be the same, and a height along an axis without a correction far below its promise.
- **The rosters**: seven entries of the scale sweep, the lengths scaled and the directions
  scaled, each exact from `2^-1020` to `2^1020` and started at the smallest number there
  is; four of the aliasing roster.

**After the review**, whose own tests were of 269,694 cases against references of its
own: 1,560 problems at every size, the review's among them: 4,544 answers given, 20 not held, 614 with many nearest, 774 at an apex and 21 on the curve; the worst number of a nearest point at 0.90 of its bound, the worst distance at 0.08 and the worst direction at 0.05; 0 bytes a call. `tests/plants/surface.py`: 41 planted, 41 caught, in one run on the final source, and the restored source passes. Five are new with these answers: each of the three defects put back, a part halved after it is formed, and a cone's nearest point formed at its own size. One more was planted and taken out as no defect: a cone's own apex is answered before the line it changed is reached.

Both complete checks pass at safety 1 and safety 0 on Windows x86-64, SBCL 2.6.10 and the
pinned Coalton compiler.

## Not in the module

- **Second derivatives**: how the normal turns as the point moves. A later batch if a
  caller asks.
- **The gradients in the surface's own numbers**, its centre, axis and radius. They follow
  from the three written: the distance's gradient in a centre is the normal's negative,
  and in a radius it is one below zero. Those in an axis are a later batch if asked for.
- **Ends, caps and trims**, and freeform surfaces, which are a modelling kernel's.
- **The shared helpers** of this module and the measures are written in each: lifting
  them to one internal package is owed, and changes no answer.
