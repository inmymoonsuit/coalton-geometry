# Measures of space

**State: batch 14 is built, 2026-11-30**, and [its record](batch14.md) has what was
measured. It has been reviewed: [the review](review14.md) is kept as its reviewer wrote it,
and [the answers](batch14a.md) say what each finding changed. Batch 15 is built too, and
[its record](batch15.md) has what was measured; [its review](review15.md) and
[the answers](batch15a.md) are beside it. Where the build changed a promise
this page says what changed, as [the rotations' page](rotation.md) does. The module is
general-purpose: it is written to the mathematics, not to one consumer's needs, and it is
reviewed batch by batch by a reader who is given the contract and the commit and writes
tests of their own.

Package `coalton-geometry/measure`, in [`src/measure.ct`](../src/measure.ct).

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
| 14 | Distances: between two points; from a point to a line and to a plane, with the foot; between two lines, with the nearest point of each | [Its contract](#batch-14-distances); [built](batch14.md) |
| 15 | Angles: between two directions; and from one direction to another about an axis, signed and followed across whole turns | [Its contract](#batch-15-angles); [built](batch15.md) |

**Not in scope:** segments, rays and half-planes, which need the ends looked at and are a
later batch if they are wanted; distances to curves and surfaces, which are
[the next module's](plan.md); areas, volumes and centroids; tolerant predicates, such as
whether two lines meet, which belong with the exact predicates of the roadmap.

## Conventions

- **Everything is of space, and a caller in a plane loses nothing by it.** A point is
  three doubles. Where every third number given is zero, a point's, a direction's and a
  normal's, **every third number written is zero exactly**: of a foot, of a nearest point,
  of a unit vector and of a gradient, but where an answer or a gradient is not given and
  its places are written as not numbers. And every other number is what the formula of the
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

- **No output can be an input.** An answer is not of the length of a point, a line or a
  plane, and a wrong length is refused; so the question of an output written over an
  input does not arise, and two inputs may be one array.
- **A tolerance is the caller's**, an argument in the units of what it is compared with,
  as [the conventions](../CONTEXT.md) ask. One call of batch 14 has one: the sine at and
  below which two lines are taken as parallel.

Statuses, found in this order: `MeasureBadSize`, an array of the wrong length;
`MeasureNonFinite`, a number of an array that is not finite; `MeasureBadTolerance`, a
tolerance that is not finite or is below zero; and `MeasureSuccess`. Reports, one number a
measure, shared by every call of the module:

| | | |
| --- | --- | --- |
| 0 | `measure-given` | Every number is written |
| 1 | `measure-not-held` | A number of the answer, as the arithmetic rounds it, or a difference of two points it is made from, is too large to hold. Every place is written as not a number, but from `angle!`, where it is a gradient that is too large: only that gradient's places are not numbers, and the angle, the sine and the other gradient are written |
| 2 | `measure-no-direction` | A direction given is three zeros. Every place is written as not a number |
| 3 | `measure-no-gradient` | The measure is written and has no gradient there: two points that are one, a point on the line it is measured from, directions whose cross product is nothing. The gradient's places are written as not numbers |
| 4 | `measure-parallel` | From `line-line!` alone: the sine of the angle between the lines is no more than the tolerance given. The distance written is from the first line's point to the second line, and the points are that point and its foot |
| 5 | `measure-along-axis` | From `angle-about!` alone: a direction has nothing across the axis, as the arithmetic finds it, and no angle about it. The angle is written as not a number, and the sine as nothing |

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

**Among the smallest numbers a rounding is half of one of them.** Every bound below has
that added: `2^-1075`. A length of one and a half of the smallest number is written as one
or as two of it, and no arithmetic in doubles does better.

**A rounding of a number**, where a bound below names one, is half its last place as it
is written: the most that one sum of doubles costs.

**A number at the top of the format is held or not as the arithmetic rounds it.** An
answer within a rounding under the largest number there is may be reported as not held,
and one within a rounding over it written as that largest number.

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
smallest number along an axis has that length exactly.

### From a point to a line

`point-line!(points, lines, out, reports) -> MeasureStatus`

For each point `x` and line through `p` along `v`: `out` is seven doubles, the distance
`d` from the point to the line, the foot `f`, which is the point of the line nearest `x`,
and the unit vector `u = (x - f) / d`, which is the gradient of `d` in `x`.

- A point on the line, as the arithmetic finds it, with nothing of its offset across the
  line: `d` is zero, the report is `measure-no-gradient`, `f` is written and `u` is not
  numbers. **No tolerance decides this.** A point that is on the line in exact arithmetic
  and not in doubles is given a distance within the promise of nothing, which is a
  rounding of `r`, and a unit vector the promise says nothing of.
- `measure-no-direction` where `v` is three zeros.
- **A distance below half the smallest number there is, is written as nothing**, with the
  report `measure-given` and the unit vector, which is right: the point is off its line,
  by less than the format can say. A distance of zero under `measure-given` is that, and
  a caller that divides by `d` looks at `d` and not at the report.
- `measure-not-held` where `x - p`, the distance or a number of the foot is past the top
  of the format. The foot is written wherever it is a number: where it is across nothing
  from the line's own point and what is between them is past the top, it is taken in two
  halves. *As built first*, that was reported as not held; [the review](review14.md)
  found it.

The distance is the length of the part of `x - p` across `v`: the offset less its part
along the line, with what that subtraction leaves along the line by rounding taken out a
second time. It is not a difference of squares, which would lose half the places of a
point near the line. *As drafted*, this said the cross product; the part across is the
same length, and is also the direction the unit vector needs, so one is formed and not
both.

**Promised,** with `r = |x - p|`: `d` within `2^-50 r`, each number of `f` within
`2^-50 r` and a rounding of itself, and each number of `u` within `2^-50 r / d`. *As
drafted*, the foot's rounding was of `p`'s own number, and a foot twice as far from
nothing as `p` has a rounding twice that.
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
- `measure-not-held` where `x - p`, the signed distance or a number of the foot is past
  the top of the format.

**Promised,** with `r = |x - p|`: `s` within `2^-50 r`, each number of `f` within
`2^-50 r` and a rounding of itself, each number of the unit normal within `2^-51`.

### Between two lines

`line-line!(first, second, parallel, out, reports) -> MeasureStatus`

For each pair of lines, through `p₁` along `v₁` and through `p₂` along `v₂`: `out` is
eight doubles, the distance `d` between the lines, the point `c₁` of the first nearest
the second, the point `c₂` of the second nearest the first, and
`k = |v₁ × v₂| / (|v₁| |v₂|)`, the sine of the angle between them, which says how well the
two points are known and is never written above one. `parallel` is a tolerance, one
double for the call: the sine at and below which two lines are taken as parallel.

- **Lines that meet** have `d` of zero, or of a rounding, and `c₁` and `c₂` are the
  meeting point twice, to the promise.
- **Lines taken as parallel**, where `k` as written is no more than `parallel`: the report
  is `measure-parallel`, `d` is the distance from `p₁` to the second line, `c₁` is `p₁`,
  bit for bit, and `c₂` is its foot on the second line. Of lines that are parallel, every
  point of the first is as near the second as any other, and this pair is one of them. Of
  lines that are only within the tolerance of it, these are not the nearest points and
  `d` is not the least distance: they are what the report says they are.
- **A tolerance of zero** takes as parallel only lines whose directions, each brought to
  length one, have a cross product that rounds to nothing: the same direction or its
  opposite, and directions a last place or two apart, with a sine up to about `2^-53`.
  Directions a little farther apart than that are measured as the lines the doubles are,
  which meet or pass far away. **With a sine as written near `2^-53` the points written
  have no place right, and the report is `measure-given`**: the promise below is then
  wider than the points are far, and says so only to a caller that works it out. A caller
  that cannot have that passes a tolerance, or reads `k`.
- **A tolerance above one** takes every pair of lines as parallel.
- `measure-no-direction` where either direction is three zeros.
- `measure-not-held` where `p₂ - p₁`, the distance or a number of either point is past the
  top of the format, which lines within a rounding of parallel and no tolerance may be.
  It is also the report where the way along a line to its point is past the top, which
  needs a sine below `2^-1023`: lines a rounding from parallel among the smallest numbers
  there are, whose points may then be ordinary numbers and are not written. Each point is
  written wherever it is a number otherwise, as a foot is.

**Promised,** with `r = |p₂ - p₁|`: `k` within `2^-50` of the sine; and, **with `k` as it
is written**, which is all a caller has of it: where the report is `measure-given`, `d`
within `2^-49 r / k` and each number of `c₁` and `c₂` within `2^-48 r / k²` and a rounding
of itself; where it is `measure-parallel`, what `point-line!` promises of `p₁` and the
second line. *As drafted*, the points were promised
within `r / k`. They are as far along their lines as `r / k`, and that far along a line
whose direction is known to a rounding over `k` is known to `r / k²`; and the drafted
`2^-26`, fixed in the call, would have left them no places at all where it stopped.

The gradient of `d` has no place in this call. Where `d` is above zero it is the unit
vector along `v₁ × v₂`, with the sign that takes it from `c₂` toward `c₁`, for the first
line moved as a whole, and its negative for the second. **A caller forms it from the
directions**, and signs it by its product with `p₁ - p₂`. *As drafted*, this said that
`distance!` gives it from the two points written; it does not, to any use, where the
lines are close beside how far they are from nothing, since each point is known only to a
rounding of itself. Nor are the parameters of the points along their lines written. Both
are a later batch's, with the gradients batch 15 names.

### What is got from what

| Wanted | From |
| --- | --- |
| A line and a plane that do not meet, their distance | `point-plane!`, of the line's point |
| Two parallel planes, their distance | `point-plane!`, of one plane's point and the other plane |
| A point and an axis | `point-line!`; an axis is a line |

### How it is checked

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

*Built, 2026-11-30, with [the record](batch15.md).* The draft of this batch had a fixed
`2^-26` in each call, below which a gradient or an angle was not written. Neither is here.
The reviews of `twist!` and of batch 14 each found a fixed tolerance withholding an answer
that was known, and [the conventions](../CONTEXT.md) ask for a tolerance to be the
caller's. So each call writes what the arithmetic has, and writes beside it the sine that
says how well it is known; a caller with a tolerance compares that sine with its own.

### Between two directions

`angle!(first, second, out, reports) -> MeasureStatus`

For each pair of directions `a` and `b`: `out` is eight doubles, the angle
`θ = atan2(|a × b|, a · b)`, in `[0, π]`; its gradient in `a`, three doubles; its gradient
in `b`, three; and `k = |a × b| / (|a| |b|)`, the sine of the angle, never written above
one, which says how well the gradients are known.

The angle is from the arctangent of the cross product's length over the dot product, and
not from an arccosine or an arcsine alone: those lose half their places where the
directions are nearly parallel or nearly square, and this form loses none anywhere. With
`n̂` the unit vector along `a × b`, the gradients are

    ∂θ/∂a  =  (â × n̂) / |a|            ∂θ/∂b  =  (n̂ × b̂) / |b|

each across its own direction, and each as long as that direction is short.

- **Directions whose cross product is nothing**, each brought to length one: one direction
  twice, or a direction and its opposite, and directions a last place or two apart, with a
  sine up to about `2^-53`. `θ` is written, nothing or the double nearest a half turn; `k`
  is written as nothing; the report is `measure-no-gradient`, and the gradients are not
  numbers. The angle has a corner there, as a distance has between two points that are
  one. **No tolerance decides it.** Directions a little farther apart than that are given
  gradients, to the promise below, which says in `k` how little it then is.
- **A direction among the smallest numbers has a gradient past the top of the format**,
  since the gradient is as long as the direction is short. The report is
  `measure-not-held`, that gradient's three places are not numbers, and **the angle, the
  sine and the other direction's gradient are written** wherever they are numbers, which
  the angle and the sine always are. *As built first*, both gradients were withheld where
  one was too large; [the review](review15.md) counted four in ten of such cases with a
  gradient that was known and not written.
- `measure-no-direction` where either is three zeros. Every place is not a number.

**Promised:** `θ` within `2^-50`, at every angle, and `k` within `2^-50` of the sine; and,
with `k` as it is written, each number of the gradient in `a` within `2^-48 / (|a| k)` and
half the smallest number there is, and the same for `b`. **The angle is not held to its
own size:** an angle of `10^-10` is known to `2^-50`, not to that many of its own places,
since the cross product of two directions that close has few. Directions along the axes
keep them, and an angle of `10^-200` between such is written exactly.

### From one direction to another about an axis

`angle-about!(first, second, axes, held, out, reports) -> MeasureStatus`

For each pair of directions `a` and `b`, axis direction `n` and angle held before: `out`
is two doubles. The first is **the signed angle from `a` to `b` about `n`**: the angle
between the parts of `a` and `b` across `n`, counter-clockwise seen from the tip of `n`,

    θ  =  atan2( (a × b) · n̂ ,  a⊥ · b⊥ )        a⊥ = a - (a · n̂) n̂

and of its values a whole number of turns apart, the one nearest the angle held, exactly
as [`twist!`](rotation.md#batch-13-an-angle-followed-about-an-axis) follows its angle and
by the same code: for an angle held below `2^50` turns the candidate written is the
nearest, but within `2^-49 / m` of a tie, where either may be; from there on doubles are a
half turn apart and more, and the angle written is within `2^-51` of itself of the nearest
candidate, which says no more than that. A caller that wants the angle in `(-π, π]` gives an angle held of zero. The
second number is `m`, the lesser of the sines of the angles `a` and `b` make with the
axis, never written above one, which says how well the angle is known.

- **A direction with nothing across the axis**, as the arithmetic finds it. That is the
  axis's own direction or its opposite, to the last place; and it is a direction so near
  the axis that what is left of it, after its part along the axis is taken away, is a
  rounding that lies more along the axis than across it. The report is
  `measure-along-axis`, the angle is not a number, and `m` is written as nothing. **No
  tolerance decides it.** A direction a little off the axis is given an angle, to the
  promise below, which says in `m` how little it then is: with `m` as written below
  `2^-49` it promises nothing. **Under `measure-given` the angle is always a number.** *As
  built first*, a direction within about `2^-158` of its axis and not its own could be
  given an angle that was no number; [the review](review15.md) found it.
- **`m` is the lesser of two sines and does not say whose**; a caller that must know which
  direction is along the axis asks `angle!` of each. Below about `2^-56` it is what the
  arithmetic leaves and not the sine, which is within its promise and is no magnitude to
  read.
- `measure-no-direction` where any of the three is three zeros.
- Reversing the axis and the sign of the angle held negates the angle; so does exchanging
  `a` and `b`, with the sign of the angle held: to the promise, and not always to the last
  place. **But at a tie**: a half turn from an angle held of nothing is written as the
  half turn above nothing either way round.
- **With an angle held of zero the angle written is from the double nearest `-π` to the
  double nearest `π`**, both of which are inside `(-π, π]` as numbers, since that double
  is below `π`. An exact half turn is written as the one above nothing.
- `measure-not-held` does not arise, as it does not for `twist!`.
- Any two of the three arrays of directions may be one array.

**Promised,** with `m` as it is written: `m` within `2^-50` of the lesser sine, and the
angle within `2^-49 / m`, and `2^-51` of itself besides, which is the whole turns added.
From `2^50` turns an angle held is no angle, as for `twist!`.

The gradient of this angle has no place in this batch. In `a` it is `-(n̂ × a⊥) / |a⊥|²`
and in `b` it is `(n̂ × b⊥) / |b⊥|²`; a later batch may write them, with the gradient of
`twist!`'s angle and of the distance between two lines, which are asked for too.

### What is got from what

| Wanted | From |
| --- | --- |
| The angle between two lines, in `[0, π/2]` | `angle!` of their directions, and `π - θ` where `θ` is past a quarter turn |
| The angle between two planes | `angle!` of their normals |
| The angle between a line and a plane | a quarter turn less `angle!` of the direction and the normal, folded as for two lines |
| A dihedral angle, signed, about the line two planes meet in | `angle-about!` of the two normals about that line's direction |
| The signed angle of a plane, from one direction to another | `angle-about!` about `(0, 0, 1)`, with third numbers of zero |

### How it is checked

- **Exact references.** The cross and dot products are rational; the angle is held by the
  cosine and the sine of the angle written, summed in rational intervals, being along the
  pair the arctangent is of, with whole turns taken out by an interval of π, as `twist!`'s
  is. The gradients are rational numbers over the root of one, enclosed.
- **The meaning of each gradient**, in exact arithmetic: the cosine of the angle of a
  direction moved a little is the cosine, less the sine times the gradient times the move.
- **Fixtures from one unit of the smallest number to the largest**, in each direction and
  mixed; angles of nothing, a quarter turn, a half turn, and a hair from each; forty pairs
  of square directions, for the sine at one; directions along the axis, the axis's own at
  another length, and to `10^-15` off it; an angle followed through ten turns each way; an
  angle held at the top of the format, and beside a tie many turns out.
- **A family in the plane**, as in batch 14: third numbers of zero in, a third number of
  zero in each gradient out, and the signed angle about `(0, 0, 1)` held to the arctangent
  of the plane's cross and dot.
- **The two rosters, planted defects, allocation, an independent review.** No angle moves
  with the scale of any direction; a gradient moves against its own direction's.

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
3. **No fixed tolerance, in either batch.** Batch 14's one tolerance is an argument;
   batch 15's two, drafted at `2^-26`, are gone, and each call writes the sine a caller's
   own tolerance is compared with. A caller that wants parallel directions or a direction
   along an axis decided for it gets, at a tolerance of nothing, only the last place.
4. **`line-line!` writes a pair of points for lines taken as parallel**, with a report,
   where it could have written none. A caller that draws the distance needs somewhere to
   draw it. For lines within the tolerance and not parallel the pair is not the nearest.
5. **Gradients of the line-to-line distance and of the angle about an axis are named and
   not written**, nor the parameters of feet and nearest points along their lines. The
   review of batch 14 asked for the common normal of two lines and for the parameters;
   they wait for the batch that writes gradients.
