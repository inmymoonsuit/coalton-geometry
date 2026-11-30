# Measures of space

**State: scope and contract, 2026-11-30; not built.** Nothing here is in the library yet.
The build may change a promise, and where it does this page will say what changed and
what was measured, as [the rotations' page](rotation.md) does. The module is
general-purpose: it is written to the mathematics, not to one consumer's needs, and it is
reviewed batch by batch by a reader who is given the contract and the commit and writes
tests of their own.

Package `coalton-geometry/measure`, to be in `src/measure.ct`.

## What it is for

How far apart two things are, and at what angle: points, lines and planes of space. Each
is a short formula, and each has places where the short formula is wrong in doubles or
has no answer at all: two points that are one, lines that are parallel, a direction of
nothing, a difference that loses its places, a product too large or too small to hold.
This module is the formulas with those places found, said and tested. A caller that moves
the things, a solver or an editor's dragging, also needs how each measure moves with
them; so each call writes the gradient too, where there is one, and says where there is
none.

## Scope, in two batches

| Batch | What | State |
| --- | --- | --- |
| 14 | Distances: between two points; from a point to a line and to a plane, with the foot; between two lines, with the nearest point of each | [Its contract](#batch-14-distances); not built |
| 15 | Angles: between two directions; and from one direction to another about an axis, signed and followed across whole turns | [Its contract](#batch-15-angles); not built |

**Not in scope:** segments, rays and half-planes, which need the ends looked at and are a
later batch if they are wanted; distances to curves and surfaces, which are
[the next module's](plan.md); areas, volumes and centroids; tolerant predicates, such as
whether two lines meet, which belong with the exact predicates of the roadmap.

## Conventions

- **Everything is of space, and a caller in a plane loses nothing by it.** A point is
  three doubles. Where every third number given is zero, a point's, a direction's and a
  normal's, **every third number written is zero exactly**: of a foot, of a nearest point,
  of a unit vector and of a gradient. And every other number is what the formula of the
  plane gives, within the same bound: a term that is a product with zero is zero and
  changes no sum. A line of the plane is then a line here, and also a plane here whose
  normal lies in the plane; the signed angle of the plane is `angle-about!` with the axis
  `(0, 0, 1)`. This is promised of every call of the module. Should a call be unable to
  keep it, its section will name the call and say why; none is expected to.
- **A direction is three doubles of any length but nothing.** It is not asked to be of
  length one, and no answer depends on its length. A direction of three zeros is no
  direction, and is reported.
- **A line is six doubles**: a point on it, then its direction. **A plane is six
  doubles**: a point on it, then its normal, a direction. The same line or plane given by
  another of its points, or a direction of another length, is the same and has the same
  answers, to the rounding the promise allows.
- **An axis is a line whose direction's sense matters.** Only the signed angle of batch 15
  takes one, and it takes the direction alone.
- **A batch is one array**, a thing after a thing, as everywhere in the library; statuses,
  the order in which they are found, and the rule that any status but success writes
  nothing are [the rotations'](rotation.md#batch-11-the-exponential-the-logarithm-composition-and-action).
  An answer that is not given is written as not numbers, in every one of its places.
- **A gradient is with respect to the numbers as given.** Where a direction comes in, the
  gradient is with respect to its three numbers, not to a unit vector along it.

Statuses: `MeasureSuccess`, `MeasureBadSize`, `MeasureNonFinite`. Reports, one number a
measure, shared by every call of the module:

| | | |
| --- | --- | --- |
| 0 | `measure-given` | Every number is written |
| 1 | `measure-not-held` | A number of the answer is too large to hold. Every place is written as not a number |
| 2 | `measure-no-direction` | A direction given is three zeros. Every place is written as not a number |
| 3 | `measure-no-gradient` | The measure is written and has no gradient there: two points that are one, a point on the line it is measured from, directions that are parallel. The gradient's places are written as not numbers |
| 4 | `measure-parallel` | From `line-line!` alone: the lines are parallel, or as near it as leaves the nearest points fewer than half their places. The distance is written, and one pair of nearest points among the many |
| 5 | `measure-along-axis` | From `angle-about!` alone: a direction is along the axis, or as near it as leaves the angle fewer than half its places. The angle is written as not a number, and the second number is written |

## How the arithmetic is done

As in the rest of the library since [its first fix batch](fixes1.md): no product and no
length is formed as a double on the way to an answer unless its factors have been brought
into range first. A difference of two points is taken as it is, since it is the nearest
double to itself or exact; a length is taken of numbers divided by the largest of them;
and a quotient of two lengths is formed from their parts. So a problem of numbers near
`2^-1074`, or near the top of the format, has the answer of the same problem at an
ordinary size, where that answer is a double at all.

**A difference of two points is where the places go.** Two points a hair apart, far from
the origin, have a difference with few places, and nothing done afterwards gets them back.
That loss is the caller's numbers', not the call's, and every promise below is stated on
the differences as the doubles give them.

## Batch 14: distances

### Between two points

`distance!(first, second, out, reports) -> MeasureStatus`

For each pair of points `a` and `b`: `out` is four doubles, the distance `d = |b - a|` and
the unit vector `u = (b - a) / d`. The gradient of `d` in `b` is `u`, and in `a` it is
`-u`.

- Two points that are one: `d` is zero, the report is `measure-no-gradient`, and `u` is
  not numbers. The distance has a corner there.
- `measure-not-held` where `b - a` or its length is past the top of the format.

**Promised:** `d` within `2^-51 d` of the length of the difference as the doubles give it,
and each number of `u` within `2^-51`. At every size: a difference of one unit of the
smallest number has that length exactly.

### From a point to a line

`point-line!(points, lines, out, reports) -> MeasureStatus`

For each point `x` and line through `p` along `v`: `out` is seven doubles, the distance
`d` from the point to the line, the foot `f`, which is the point of the line nearest `x`,
and the unit vector `u = (x - f) / d`, which is the gradient of `d` in `x`.

- A point on the line, to the arithmetic: `d` is zero, the report is
  `measure-no-gradient`, `f` is written and `u` is not numbers.
- `measure-no-direction` where `v` is three zeros.

The distance is the length of the part of `x - p` across `v`, taken from the cross
product, not from a difference of squares, so that a point near the line keeps its
places.

**Promised,** with `r = |x - p|`: `d` within `2^-50 r`, each number of `f` within
`2^-50 r` and a rounding of `p`'s own number, and each number of `u` within `2^-50 r / d`.
The last says what is true: a point close to the line beside its distance from `p` has a
direction off the line that is poorly known, in that proportion.

### From a point to a plane

`point-plane!(points, planes, out, reports) -> MeasureStatus`

For each point `x` and plane through `p` with normal `n`: `out` is seven doubles, the
**signed** distance `s = (x - p) · n / |n|`, above zero on the side the normal points to,
the foot `f = x - s n / |n|`, and the unit normal `n / |n|`, which is the gradient of `s`
in `x`, everywhere. There is no place without a gradient: the signed distance has no
corner.

- `measure-no-direction` where `n` is three zeros.

**Promised,** with `r = |x - p|`: `s` within `2^-50 r`, each number of `f` within
`2^-50 r` and a rounding of `x`'s own number, each number of the unit normal within
`2^-51`.

### Between two lines

`line-line!(first, second, out, reports) -> MeasureStatus`

For each pair of lines, through `p₁` along `v₁` and through `p₂` along `v₂`: `out` is
eight doubles, the distance `d` between the lines, the point `c₁` of the first nearest
the second, the point `c₂` of the second nearest the first, and
`k = |v₁ × v₂| / (|v₁| |v₂|)`, the sine of the angle between them, which says how well the
two points are known.

- **Lines that meet** have `d` of zero, or of a rounding, and `c₁` and `c₂` are the
  meeting point twice, to the promise.
- **Parallel lines**, where `k` is no more than `2^-26`: the report is `measure-parallel`,
  `d` is the distance from `p₁` to the second line, `c₁` is `p₁` and `c₂` is its foot on
  the second line. Every point of the first line is as near the second as any other, and
  this pair is one of them.
- `measure-no-direction` where either direction is three zeros.

**Promised,** with `r = |p₂ - p₁|`: `k` within `2^-50`; where the report is
`measure-given`, `d` within `2^-49 r / k` and each number of `c₁` and `c₂` within
`2^-49 r / k` and a rounding of its own line's point; where it is `measure-parallel`, what
`point-line!` promises.

The gradient of `d` has no place in this call. Where `d` is above zero it is the unit
vector `(c₁ - c₂) / d` for the first line moved as a whole, and its negative for the
second, which `distance!` gives from the two points written.

### What is got from what

| Wanted | From |
| --- | --- |
| A line and a plane that do not meet, their distance | `point-plane!`, of the line's point |
| Two parallel planes, their distance | `point-plane!`, of one plane's point and the other plane |
| A point and an axis | `point-line!`; an axis is a line |

### How it will be checked

- **Exact references.** Every input is a rational number; a distance is the root of a
  rational, enclosed to a part in `2^200`; feet and nearest points are rational.
- **The meaning of each gradient.** In exact arithmetic, the measure of the point moved a
  little is the measure and the gradient times the move, to the second order of the move.
- **Fixtures from one unit of the smallest number to the largest inputs whose answer is a
  double**, [as the library's rule asks](../CONTEXT.md#where-every-routine-is-tried), and
  mixed in one problem; points a hair apart and far from the origin; a point on its line;
  lines that meet, that are skew, that are parallel and on both sides of `2^-26` of it;
  a direction of every length; zeros of either sign.
- **The same thing given another way** has the same answers: another point of a line,
  a direction of another length or the other sense.
- **A family in the plane.** Every call with every third number zero: each third number
  written is zero exactly, and the rest are held to the plane's own formulas in exact
  arithmetic, to the bounds above.
- **The two rosters, planted defects, allocation, an independent review**, as for every
  batch. Each distance moves with the scale to the first power, and each unit vector and
  `k` not at all.

## Batch 15: angles

### Between two directions

`angle!(first, second, out, reports) -> MeasureStatus`

For each pair of directions `a` and `b`: `out` is seven doubles, the angle
`θ = atan2(|a × b|, a · b)`, in `[0, π]`, and its gradients in `a` and in `b`.

The angle is from the arctangent of the cross product's length over the dot product, and
not from an arccosine or an arcsine alone: those lose half their places where the
directions are nearly parallel or nearly square, and this form loses none anywhere.

- **Parallel directions, of one sense or opposite**, where `|a × b| / (|a| |b|)` is no
  more than `2^-26`: `θ` is written, near nothing or near a half turn, the report is
  `measure-no-gradient`, and the gradients are not numbers. The angle has a corner there,
  as a distance has between two points that are one.
- `measure-no-direction` where either is three zeros.

**Promised:** `θ` within `2^-50`, at every angle; each number of the gradient in `a`
within `2^-48 / (|a| k)` with `k` the sine of the angle, and the same for `b`.

### From one direction to another about an axis

`angle-about!(first, second, axes, held, out, reports) -> MeasureStatus`

For each pair of directions `a` and `b`, axis direction `n` and angle held before: `out`
is two doubles. The first is **the signed angle from `a` to `b` about `n`**: the angle
between the parts of `a` and `b` across `n`, counter-clockwise seen from the tip of `n`,

    θ  =  atan2( (a × b) · n̂ ,  a⊥ · b⊥ )        a⊥ = a - (a · n̂) n̂

and of its values a whole number of turns apart, the one nearest the angle held, as
[`twist!`](rotation.md#batch-13-an-angle-followed-about-an-axis) follows its angle. A
caller that wants the angle in `(-π, π]` gives an angle held of zero. The second number is
the lesser of the sines of the angles `a` and `b` make with the axis, which says how well
the angle is known.

- `measure-along-axis` where that second number is no more than `2^-26`: a direction
  along the axis has no part across it and no angle about it. The angle is not a number,
  and the second number is written.
- `measure-no-direction` where any of the three is three zeros.
- Reversing the axis negates the angle; exchanging `a` and `b` negates it.

**Promised,** with `m` the second number as written: `m` within `2^-50`, and the angle
within `2^-49 / m`, and `2^-51` of itself besides, which is the whole turns added.

The gradient of this angle has no place in this batch. In `a` it is `-(n̂ × a⊥) / |a⊥|²`
and in `b` it is `(n̂ × b⊥) / |b⊥|²`; a later batch may write them, with the gradient of
`twist!`'s angle, which is asked for too.

### What is got from what

| Wanted | From |
| --- | --- |
| The angle between two lines, in `[0, π/2]` | `angle!` of their directions, and `π - θ` where `θ` is past a quarter turn |
| The angle between two planes | `angle!` of their normals |
| The angle between a line and a plane | a quarter turn less `angle!` of the direction and the normal, folded as for two lines |
| A dihedral angle, signed, about the line two planes meet in | `angle-about!` of the two normals about that line's direction |

### How it will be checked

- **Exact references.** The cross and dot products are rational; the angle is held by the
  cosine and the sine of the angle written, summed in rational intervals, being along the
  pair the arctangent is of, with whole turns taken out by an interval of π, as `twist!`'s
  is.
- **The meaning of each gradient**, in exact arithmetic, as in batch 14.
- **Fixtures from one unit of the smallest number to the largest**, in each direction and
  mixed; angles of nothing, a quarter turn, a half turn, and a hair from each; directions
  along the axis and on both sides of `2^-26` of it; an angle followed through ten turns
  each way; an angle held at the top of the format.
- **A family in the plane**, as in batch 14: third numbers of zero in, zero out, and the
  signed angle about `(0, 0, 1)` held to the arctangent of the plane's cross and dot.
- **The two rosters, planted defects, allocation, an independent review.** No angle moves
  with the scale of any direction.

## Where the method is read

The formulas are those of any text of analytic geometry, and the arctangent of the cross
product's length over the dot product is the form commonly given for an angle that keeps
its places. Nothing here is taken from code;
[the provenance page](provenance.md) has the rule and will name each source when a batch
is built.

## Open, for the reviewer to weigh

1. **Space only. Decided, 2026-11-30:** one set of calls, and the promise to a caller in
   the plane that [the conventions](#conventions) now make. A second set for the plane
   would be the same formulas with fewer terms, and two things to keep in agreement.
2. **Lines by a point and a direction, planes by a point and a normal.** A plane by four
   numbers, a normal and an offset, is shorter and loses the places of a plane far from
   the origin; it is not offered.
3. **`2^-26` for parallel and for along the axis**, as `twist!` has it: half the places of
   a double. A caller with its own tolerance reads `k` or `m`, which are written whatever
   the report.
4. **`line-line!` writes a pair of points for parallel lines**, with a report, where it
   could have written none. A caller that draws the distance needs somewhere to draw it.
5. **Gradients of the line-to-line distance and of the angle about an axis are named and
   not written.** Each is a formula of what the call does write.
