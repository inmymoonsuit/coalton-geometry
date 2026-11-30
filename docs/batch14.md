# Batch 14: the distances of space

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It has been reviewed since, by a reader
given the commit, the contract and the reference texts and none of what follows:
[the review](review14.md) and [the answers](batch14a.md).

## What was built

A new package, `coalton-geometry/measure`, and four calls to
[their contract](measure.md#batch-14-distances): `distance!` between two points;
`point-line!` and `point-plane!` from a point to a line and to a plane, with the foot;
and `line-line!` between two lines, with the point of each nearest the other and the sine
of the angle between them. Each writes the gradient of its distance where there is one.
Statuses `MeasureSuccess`, `MeasureBadSize`, `MeasureNonFinite` and `MeasureBadTolerance`,
and five reports.

## Where the method was read

Nowhere but the contract: the formulas are those of any text of analytic geometry. No
code was read.

## How the arithmetic is done

A difference of two points is taken as it is. After that every vector is divided by its
largest number before anything is multiplied by it, so that what is squared is near one;
its size is multiplied back once, at the end, and onto a product already formed, so that
among the smallest numbers there is one rounding and not two. The first form of the foot
multiplied the size by the direction and then by the step, and for a point of the smallest
number there is beside a plane wrote a foot one of them off; the exact reference refused
it.

## What the build changed in the contract

**The tolerance for parallel lines is the caller's.** The draft fixed it at `2^-26`.
The conventions ask for a tolerance to be an argument, and the review of `twist!` had just
found a fixed one withholding an answer. `line-line!` takes `parallel`, a sine; zero takes
only directions that are parallel to the last place.

**What lines within the tolerance are given is said for what it is.** The first line's
point and its foot are a nearest pair only for lines that are parallel. For lines merely
within the tolerance they are not, and the contract now says so instead of calling them
one pair among many.

**The nearest points are promised within `2^-48 r / k²`, not `r / k`.** They are as far
along their lines as `r / k`, and a direction known to a rounding over `k` puts them
within `r / k²`. The drafted bound was not true of nearly parallel lines.

**No tolerance decides that a point is on its line.** It is on the line where nothing of
its offset is across it, as the arithmetic finds it. A point on the line in exact
arithmetic and not in doubles has a distance within the promise of nothing and a direction
the promise says nothing of.

**The distance from a line is from the part of the offset across it**, taken twice over,
where the draft said the cross product. One vector is then both the distance and the
direction of the gradient.

**Every bound has half the smallest number added**, which is what a rounding costs there.

## What was measured

### Against exact arithmetic

| | |
| --- | --- |
| Problems | 820 in two families, 410 of space and the same 410 of a plane, each given to every call it fits: points, lines and planes with every number from the smallest there is to `2^1020`, each size against each; points a part in `10^9` apart; points and lines from one apart to `10^-15` apart and nothing |
| Answers held | 3,682, each number of each within the bound the contract gives |
| Not held | 12, each with a number of its answer, or a difference it is made from, within a factor of four of the top of the format |
| No direction, no gradient | 74 and 61 |
| Taken as parallel | 187, under tolerances of nothing, `10^-6`, `10^-3` and a quarter |

Every input is a rational number, and so is every foot and nearest point; a distance is
the root of a rational, enclosed to a part in `2^200`. The worst error of each kind, as a
share of its bound, at sizes where numbers have their places:

| | |
| --- | --- |
| `distance!`, the distance and the unit vector | 0.488 and 0.434 |
| `point-line!`, the distance, the foot and the unit vector | 0.351, 0.218 and 0.216 |
| `point-plane!`, the signed distance, the foot and the unit normal | 0.316, 0.408 and 0.424 |
| `line-line!`, the sine, the distance and a nearest point | 0.389, 0.150 and 0.106 |
| `line-line!`, lines taken as parallel, the distance and the foot | 0.293 and 0.181 |

Among the smallest numbers the worst is 1.000 of the bound: a rounding of half of one,
which the bound is there.

### The meaning of each gradient

In exact arithmetic the measure of the point moved by about `2^-40` is the measure and the
gradient written times the move, to the second order of the move: `distance!` in each of
its points, `point-line!` and `point-plane!` in the point, three problems and three moves
each. 36 comparisons.

### In the plane

Every problem of the family again with every third number given as zero, 410 of them:
each third number written, of a foot, a nearest point, a unit vector and a normal, is zero
exactly, and the rest are held to the same exact references, which are then the plane's
own formulas.

### Answers known in advance

Three and four make five, with the unit vector `(0.6, 0.8, 0)`. A point two above the
first axis; a point twelve up a line and five off it. Three above a plane and three below
it by its normal. Skew lines one apart along the third axis; lines that meet; parallel
lines five apart; a line given twice; lines an angle of `10^-9` apart with no tolerance,
and within a tolerance of `10^-3` and beyond it.

### The edges

One unit of the smallest number between two points, along an axis and across two; the
largest number, and a difference past it, which is not held. A line's direction of the
smallest number and of the largest; a point at the largest number from a line through
nothing; a point of the smallest number beside a plane whose normal is of the largest.
Lines whose points are the smallest number apart and the largest. Points a part in `10^9`
from where they are measured from, far from nothing. Points `1`, `10^-3`, `10^-7`,
`10^-12` and `10^-15` off a line a hundred along it, and on it; lines that far from
parallel. Zeros of either sign.

### Refusals, a batch and its members, allocation

Every size of every array of the four; a number that is not finite in each input, of
either infinity and of no number; a tolerance that is not finite or is below zero, said
after a size and after a number; a tolerance of nothing of either sign and one above any
sine, which are tolerances; nothing asked; the inputs read and not written. A batch of
four is its four, bit for bit, in each call. Through loops compiled in another file and
package, at both safety policies: 0 bytes a call, each of the four.

### The scale sweep

| Entry | Across the sweep |
| --- | --- |
| The distance between two points, the points scaled | exact at every scale from 2^-1020 to 2^1020 |
| A point and a line, the points scaled; the direction scaled | exact at every scale |
| A point and a plane, the points scaled; the normal scaled | exact at every scale |
| Two lines, their points scaled | exact from 2^-1000 up; at 2^-1020 the nearest points are sums of numbers too small to be normal, and lose places |
| Two lines, their directions scaled | exact at every scale |

Every entry starts at the smallest number there is, as [the rule](../CONTEXT.md#where-every-routine-is-tried) asks.

### The aliasing roster

All four are members. Two sets of points may be one set, and two sets of lines: every
point is then nothing from itself, and every line parallel to itself. No output is of an
input's length.

## What the planted defects showed

`tests/plants/batch14.py`: 57 planted, 57 caught, none invalid, and the restored source passes. The first run caught 48 of 56. Four of the eight missed were sizes that are too long, which the refusals tried only too short for those arrays, and are tried now. Two were checks for a number too large that no fixture reached alone: a signed distance past the top of the format from a point whose foot is not, and lines whose distance is past it and whose nearest points are not, both fixtures now, with a pair of lines of a plane that meet farther away than there are numbers. And two were no defects. A test of the difference for a number too large came before a test of its length that finds the same thing, and is gone from the source; and the sign of the first step toward a foot is put right by the second, so the plant on it was replaced by one the second step does not mend. The sixteen plants that these changes touched, every one of distance!'s among them, were run again on the final source; the other forty-one were caught on a source that differs only in distance!.

## Limits

- **No timing was taken.**
- **No bound is written beside a number.** The bounds are in the contract.
- **A point within a rounding of its line has no direction off it worth the name**, and
  the promise says so in its proportion.
- **The gradient of the distance between two lines has no call.** The contract says what
  it is.
- **Segments and rays are not here.**
