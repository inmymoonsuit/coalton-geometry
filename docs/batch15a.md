# Batch 15a: the answers to the review of the angles

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. Version 0.15.1.

[The review](review15.md) is kept as its reviewer wrote it. It found one defect in the
code, three faults of the contract, and made four notes; every other promise held on
180,795 calls of the library against references of its own, with each gradient held to
what the angle moves by and to no formula of it. Each finding is answered here with a fix
or a reason, in its order. None is disputed.

## The defect

**1. `angle-about!` wrote an angle that was no number, and reported it given. Fixed, in
the code.** A direction's part across the axis is the direction less its part along,
taken twice over. For a direction far nearer the axis than a rounding of its own length,
what the two subtractions leave is a rounding, and a rounding may lie any way: here it lay
along the axis. Brought to length one and taken for the part across, it had neither a
cosine nor a sine with the other direction's part, and the arctangent of nothing over
nothing is no number.

Each part, once it is of length one, now has its own part along the axis taken away once
more and is brought to length one again. Where less than half of it is then left, it was
along the axis and no part across it, and the direction is reported as along the axis: as
the arithmetic finds it, which is the report's own words. What is left otherwise is
across the axis to a rounding, and two such parts always have an angle. No tolerance on a
caller's numbers decides this; the half is of the arithmetic's own residue.

The reviewer's two directions are fixtures, and so is a grid of six axes with a direction
from `2^-40` to the smallest number there is off each, on each side of the call: every
answer is an angle that is a number, or a report of along the axis. The first tests had
directions down to `10^-15` off their axis, and the defect begins near `2^-158`.

## The contract

**2. `measure-not-held` from `angle!` withheld a gradient that was known. Fixed, in the
code.** Each gradient is written where it is a number, and the report is of not held where
either is not. The batch's own reason for having no fixed tolerance was that an answer
that is known is written, and this was one that was not.

**3. The symmetries, stated without their tie. Reworded:** reversing the axis, or
exchanging the directions, negates the angle to the promise, but at a tie, where a half
turn from an angle held of nothing is the half turn above nothing either way round.

**4. What "nearest" means among many turns. Reworded, in both pages**, as the reviewer
gives it: for an angle held below `2^50` turns the candidate written is the nearest, but
within `2^-49 / m` of a tie; from there the angle written is within `2^-51` of itself of
the nearest candidate and says no more. `twist!`'s page said "past `2^52` turns" and that
the answer is within a half turn of the angle held "whatever that is"; it says `2^50` now,
and why. The code is as it was: the count of turns is mended below `2^52` of them, and
between `2^50` and `2^52` the mending is of a difference that doubles a half turn apart
cannot hold.

## The notes

**5. Two docstrings.** `measure-not-held`'s says what `angle!` writes under it.
`angle-from`'s premise, two numbers not both nothing, is now kept by its caller.

**6. The double nearest `-π` at an angle held of zero.** Said: it is inside `(-π, π]` as a
number, and an exact half turn is written as the one above nothing.

**7. What `m` tells a caller.** Said: it does not say whose sine it is, and below about
`2^-56` it is what the arithmetic leaves and no magnitude to read.

**8. Symmetry to the promise and not to the bit.** Said.

## What the review could not test

Allocation is measured by the library's own tests, at nothing a call for both. The
exponents between `2^-130` and `2^-200` that the review did not sample are in the new
fixtures, at `2^-145`, `2^-158` and `2^-170`. `followed` through `twist!` is `twist!`'s own
tests and review.

## What was measured after

On the committed tree, at both policies: `MEASURE-ANGLES-PASS answers=1533 not-held=177 no-direction=46 no-gradient=16 along-axis=97`; the worst error 0.569 of its bound; each of the 177 not held with a gradient past the top of the format and the other, where it is a number, written and held; every direction a hair across its axis an angle that is a number or a report of along the axis; 0 bytes a call, each of the two.

`tests/plants/batch15.py`: 49 planted, 49 caught, none invalid, and the restored source passes, all of them run on the final source. Seven are new: each gradient written or withheld for the other, a gradient too large reported as given, a rounding left along the axis taken for a part across it, looked for in one direction only, and reported as given or with a sine of one. The first run on the mended source caught 49 of 53. Two of the four missed were no defects, and showed a test that was no longer needed: the cross product that found a direction the axis's own to the last place finds nothing that the test of what is left does not, and is gone from the source. The other two left one number of a unit part's own stray part in it, or left it not quite of length one; each changes an answer only where the sine beside it says the angle means nothing, which is no promise broken, and they are gone from the roster.
