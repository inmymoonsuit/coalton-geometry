# Batch 13: the angle of a rotation about an axis, followed

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It has been reviewed since, by a reader
given the commit, the contract and the reference texts and none of what follows:
[the review](review13.md) and [the answers](batch13a.md), which changed three things here.

## What was built

One call in `coalton-geometry/rotation`, to
[its contract](rotation.md#batch-13-an-angle-followed-about-an-axis): `twist!`, which for
each quaternion, axis and angle held before writes the angle of the part of the rotation
that is about the axis, the one of its values a whole number of turns apart that is
nearest the angle held, and the cosine of half the angle by which the rest of the rotation
turns the axis. Two new reports, `rotation-no-twist` and `rotation-no-axis`.

## Where the method was read

Nowhere but the contract. The decomposition is the projection of the quaternion's vector
part on the axis, and the contract derives it. No code was read.

## What the build changed in the contract

**`rotation-not-held` is not among the reports.** The draft gave it for an angle held near
the top of the format. The angle written is the twist's own and whole turns of the angle
held less it: that is within a part in `2^52` of the angle held, and the largest number
there is, times one part more in `2^53`, rounds to itself. Fourteen calls at the largest
number of each sign write it back with report 0. A check for a number that cannot occur
was a branch nothing could reach and no planted defect in it could be caught, so it is
gone, and the contract says why.

**No quadrant is looked at.** The draft's `2 atan2(p, w)` is in `(-2π, 2π]`, and so is the
answer before the turns are added. The quadrant moves it by a whole turn exactly, which
the angle held then decides, so the branch that chose it decided nothing and a defect
planted in it could not have been caught. The angle is twice the arctangent of whichever ratio is at most one, and the branch is
gone.

**An angle held past `2^52` turns** is said in the contract to be no angle: doubles are
more than a turn apart there. The promise's second part, `2^-51` of the angle itself,
already covered it; the first reference written did not, and was corrected, not the call.

## What was measured

### Against exact arithmetic

| | |
| --- | --- |
| Answers held | 687: the known cases, 392 rotations built as a swing and a twist, and a family of 291 quaternions, axes and angles held, with every number of each from the smallest there is to `2^1020`, and angles held to `10^30` |
| No twist | 65, each with an exact share about the axis no more than `2^-26` |
| No rotation, no axis | 4 and 5 |
| The worst error | 0.432 of its bound |

The share about the axis is a root of a rational number and is enclosed to a part in
`2^200`. The angle is held as the logarithm is, by the exponential: the whole turns in the
angle written are taken out with an interval of π narrower than `2^-1400`, and the cosine
and the sine of half of what is left must be along `(w, p)`, to within the promise. The
answer is also within a half turn of the angle held, by the same interval.

### The meaning

A formula evaluated exactly can be the wrong formula. 392 rotations are built as a swing
after a twist of a known angle, and as the twist after the swing, the product formed in
exact arithmetic: about axes of whole numbers and whole lengths, 1, 3, 5 and 7, each swing
about an axis across its twist's exactly, twists from -3 to 3.1 radians and swings from
none to a hair on both sides of a half turn. Each gives back the angle it was built with,
and the cosine of half its swing.

### Followed

A hinge about `(1, 2, 2)` is turned through 72 radians each way, more than eleven turns,
in steps of 0.9, each answer given back as the next call's angle held: alone, and under
two swings. At each of the 969 steps the angle written is the angle turned to, to `10^-12`.

### The edges

No swing, where the cosine written is one. A swing a hair short of a half turn, with the
share about the axis `2^-25`, `2^-26 (1 + 2^-20)`, `2^-26`, `2^-26 (1 - 2^-20)`, `2^-27`,
nothing and the smallest number there is: the first two are answered and the rest are no
twist. A twist of exactly a half turn, which is written on the side of the angle held. A
quaternion, its negative, and the same of another length by `10^200` either way. A
quaternion and an axis of the smallest number there is alone, of the largest, and of both
together; a twist of the smallest size there is, which is written as twice that number
exactly. Nothing to turn and nothing to turn about, with a zero of either sign. Angles
held of `10^3`, `10^9`, `10^15`, `2^52`, `2^60`, `10^100`, `-10^300`, `2^1022` and the
largest number there is.

### Refusals, a batch and its members, allocation

Every size of every array; a number that is not finite in each of the three inputs, of
either infinity and of no number, said after a wrong size; nothing asked, which is a call
with nothing to do; the inputs read and not written. A batch of four, of an answer, no
twist, no rotation and no axis, is its four, bit for bit. Through a loop compiled in
another file and package, at both safety policies: 0 bytes a call.

### The scale sweep

| Entry | Across the sweep |
| --- | --- |
| The twist about an axis, the quaternion scaled | exact at every scale from 2^-1020 to 2^1020, and among the smallest numbers, from one of them up |
| The twist about an axis, the axis scaled | the same |

Both start at the smallest number there is, as [the rule](../CONTEXT.md#where-every-routine-is-tried) asks.

### The aliasing roster

A member. A quaternion is four numbers, an axis three, an angle held one and an answer
two, so no two of its arrays of doubles are of one length.

## What the planted defects showed

`tests/plants/batch13.py`: 41 planted, 41 caught, none invalid, and the restored source passes. The first run caught 40. The one missed was no defect: the quaternions' size compared with the output's instead of with the count refuses exactly the calls the right comparison does, since the output's own size is checked beside it. It was replaced by one that lets too many quaternions through, which is caught.

## Limits

- **No timing was taken.**
- **No bound is written beside a number.** The bounds are in the contract.
- **The derivative of the twist's angle has no call**, nor the swing as a quaternion. The
  contract says where each comes from.
- **Near a swing of a half turn the angle is poor**, in the proportion the contract gives,
  and below a share of `2^-26` it is not written.
