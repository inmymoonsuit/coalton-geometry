# Batch 15: the angles of space

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It has been reviewed since, by a reader
given the commit, the contract and the reference texts and none of what follows:
[the review](review15.md) and [the answers](batch15a.md).

## What was built

Two calls in `coalton-geometry/measure`, to [their contract](measure.md#batch-15-angles):
`angle!`, the angle between two directions, with its gradient in each and the sine of it;
and `angle-about!`, the signed angle from one direction to another about an axis, followed
across whole turns from an angle held before, with the lesser of the sines the two
directions make with the axis. A new report, `measure-along-axis`.

Before it, as a change of its own that altered no number: the turns an angle is followed
across, which `twist!` counted, moved to `src/turns.ct`, an internal package of one
function that `twist!` and `angle-about!` both call. There is one of it, and the planted
defects that were in those lines are in the new file and are caught there.

## Where the method was read

Nowhere but the contract. No code was read.

## What the build changed in the contract

**Neither call has a fixed tolerance.** The draft withheld the gradients of `angle!` where
the sine was no more than `2^-26`, and the angle of `angle-about!` where a direction made
a sine that small with its axis. Two reviews had by then found a fixed tolerance
withholding an answer that was known. Each call now writes what the arithmetic has and the
sine beside it; the reports of no gradient and of along the axis are given only where a
cross product is nothing, which is the same direction to the last place.

**`angle!` writes its sine**, an eighth number, since its promise is in it.

**A direction among the smallest numbers has an angle and no gradient that can be held.**
The gradient is as long as the direction is short. `angle!` then reports not held and
still writes the angle and the sine, which are numbers; the report's row says so.

**A direction that is its axis's own is found by its cross product with the axis.** Taking
its part along the axis away leaves a rounding and not nothing, and the first form of
`angle-about!` gave such a direction an angle, with a sine of `10^-17` beside it. The
cross product of two directions that are one is nothing exactly.

## What was measured

### Against exact arithmetic

| | |
| --- | --- |
| Problems | 820 in two families, 434 of space and 386 of a plane, each given to both calls: directions and axes with every number from the smallest there is to `2^1020`, each size against each; directions from one apart to `10^-15` apart and nothing, on the side of one direction and of its opposite; directions that far from their axis; angles held to `10^30` |
| Answers held | 1,477, each number of each within the bound the contract gives |
| Not held | 175, each a gradient of a direction among the smallest numbers, with its angle and its sine written and held |
| No direction, no gradient | 46 and 16 |
| Along the axis | 7 |

The worst error of each kind, as a share of its bound:

| | |
| --- | --- |
| `angle!`, the angle, the sine and a gradient | 0.569, 0.440 and 0.120 |
| `angle-about!`, the angle and the lesser sine | 0.474 and 0.318 |
| Among the smallest numbers, any | 0.110 |

### The meaning of each gradient

In exact arithmetic the cosine of the angle of a direction moved by about `2^-40` is the
cosine less the sine times the gradient written times the move, to the second order of
the move: four pairs of directions, three moves, each direction. 24 comparisons.

### Followed

A direction turned about `(1, 2, 2)` through 72 radians each way, more than eleven turns,
in steps of 0.9, each answer given back as the next call's angle held, from a direction
that stays, both leaning along the axis: at each of the 323 steps the angle written is the
angle turned to, to `10^-12`. Beside a tie many turns out, the four angles held that the
review of `twist!` found a quotient rounded to mistake: the nearer candidate each time.

### In the plane

The family again with every third number of a direction zero and the axis the third, 386
problems: the third number of each gradient written is zero exactly, and the signed angle
about the third axis is held to the same exact reference, which is then the arctangent of
the plane's cross and dot.

### Answers known in advance

A quarter turn between the first two axes, with the gradients `(0, -1, 0)` and
`(-1, 0, 0)`; and between directions of lengths 3 and 7, with gradients a third and a
seventh as long. One direction twice, and a direction and its opposite. About an axis: a
quarter turn each way as the axis is turned over, the same followed to two turns and a
half, a half turn written on the side of the angle held, directions that lean along the
axis, and one direction twice at an angle held of -20.

### The edges

A direction of the smallest number there is, whose angle is written and whose gradient is
not held; of the largest; and both in one problem. Forty pairs of square directions, whose
sine is written as one at most. An angle of `10^-200`, written exactly. Directions from
one apart to `10^-15` apart and nothing, on the side of one direction and of its opposite.
Directions that far from their axis; the axis's own direction at other lengths and in the
other sense. An angle held at the top of the format.

### Refusals, a batch and its members, allocation

Every size of every array of the two; a number that is not finite in each input, of either
infinity and of no number, said after a wrong size; nothing asked; the inputs read and not
written; one array for both directions, and for both and the axis. A batch of four is its
four, bit for bit, in each call. Through loops compiled in another file and package, at
both safety policies: 0 bytes a call, each of the two.

### The scale sweep

| Entry | Across the sweep |
| --- | --- |
| The angle between two directions, the first scaled; the second scaled | exact from 2^-1020 to 2^1000; at 2^1020 the gradient in the scaled direction is too small to be normal, and loses places. Among the smallest numbers the gradient is past the top of the format and the entry is refused |
| The angle about an axis, the directions scaled; the axis scaled | exact at every scale |

Every entry starts at the smallest number there is.

### The aliasing roster

Both are members. Two sets of directions may be one set; and of `angle-about!`, any two of
the two sets and the axes.

## What the planted defects showed

`tests/plants/batch15.py`: 47 planted, 47 caught, none invalid, and the restored source passes. The first run caught 45; the two others left a name unused, which is no defect a reader could make and still compile, and were rewritten and are caught. One branch of the arctangent has no plant: the sign of the quarter of the plane that only the angle about an axis reaches moves the answer by a whole turn, which following it then takes out, so a defect there changes no number. Two plants of batch 14 whose lines the new calls repeat were given more of their own surroundings, and are caught again.

## A red check on the way, and what it added

The first run of the complete check on this batch failed, in a test of the ellipse from an
earlier batch. The new test file had named some of its functions as that one names
its own; the test files are one package, so the later file's were the functions
for both, and the earlier file's tests ran them. The runs of the batch's own tests could
not show it, since they do not run the earlier file. The new names were changed, and
there is a check now, with planted controls, that no name is defined at the top of two
test files. Nothing red was committed.

## Limits

- **No timing was taken.**
- **No bound is written beside a number.** The bounds are in the contract.
- **An angle is not held to its own size**, and the contract says where it is all the same.
- **The gradient of the angle about an axis has no call.** The contract gives it.
- **A direction within a rounding of its axis, and not its own, is given an angle that
  means nothing**, with a sine beside it that says so.
