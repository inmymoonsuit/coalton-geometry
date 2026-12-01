# Batch 16a: the answers to the review of the surface module

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. Version 0.16.3.

[The review](review16.md) is kept as its reviewer wrote it. It was one review of the whole
module, at the end of its third pass. It found three defects in the code, all at the ends
of the format, one vagueness the code and the contract shared, and ten faults of the
contract's wording; every other promise it could measure held on 269,694 cases against
references of its own. Each finding is answered here with a fix or a reason, in its
order. None is disputed.

## The defects

**1. A cone whose cosine is lost, on its axis. Fixed, in the code.** Brought to length
one, a pair whose cosine is no more than `2^-1075` of its sine has a cosine of nothing. A
point is ahead of the apex where `c h + s r` is above zero, and on the axis, where `r` is
nothing, that was `c h`: nothing, for every point of the axis. So a point on the axis
inside the cone was reported as at the apex, with its distance from the apex, above zero,
where the distance to the side is below it. On the axis the point is now ahead of the apex
where it is above it, whatever the cosine. The reviewer's other remedy, to call such a
pair no surface, was not taken: off the axis every answer of such a cone was already
within its promise, and a pair of any ratio is a cone. The contract says so.

**2. A cylinder's nearest point, a part of it past the top by itself. Fixed, in the
code.** The nearest point is the axis's own point, the step along the axis and the radius
out from it. The third pass formed the three as their halves where a sum of them was past
the top; but the step along the axis is a product, and where the product is past the top
by itself its half was the half of no number. Each part is now formed as a half before it
is added: the size the offset was measured at is halved, and the product made of that.

**3. A cone's nearest point, the same. Fixed, in the code**, by the same routine: the
apex and the step along the side from it, which has two parts and had no halving at all.

Both were reported as not held where every number of the answer is a number. The
reviewer's inputs for all three are fixtures, with a second of each of its own, and each
fixture was watched to fail on the source as it was.

**4. What is written under `surface-on-curve`. The contract, and the docstring.** The
nearest point of the circle is written, as under `surface-given`: the centre and the
radius out along the direction from the axis. It is the point given to within the promise
of a nearest point, and the page said "the point". Writing the point given bit for bit was
the other remedy; the nearest point of the circle is what the place holds under every
other report, and a caller that wants the point given has it.

## The contract

**1. The half angle's range.** Said, with finding 1: a pair of any ratio is a cone.

**2. "The point" under `surface-on-curve`.** Finding 4.

**3. The remedy at the top of the format, narrower than the promise.** The promise stands
and the code now keeps it, by findings 2 and 3; the sentence names a part and a sum both.

**4. `R` for a cone, and `d` before it is defined.** Both are in the line that opens the
promises: `R` is nothing for a cone, and `d` is the distance.

**5. "More along the axis than across it."** Reworded to what the code tests: brought to
length one, less than half of what is left is across the axis.

**6. Two structural promises with no tolerance.** Given: a cylinder's direction is across
its axis to `4 ε`, and a circle's nearest point is in its plane to `4 ε R` and the
roundings of its own three numbers, which is what the library's tests hold and what the
review measured, at 0.015 and 0.963 of those.

**7. The order of the reports.** Said: no direction, then no surface, then not held.

**8. The floating-point traps.** Said, as the basis module says it of the whole library.

**9. A sphere and a cylinder of nothing do not write their one nearest point, and a
circle of nothing does. Left, with the reason given.** The report with one point and no
direction is the circle's, and the point not written is the point given, which the caller
has. The page says that the two are not alike.

**10. "Above zero" of the distance from an apex.** It is not below zero: at the apex
itself it is nothing.

## The docstrings and the notes

The docstring of `surface-on-curve` says what is written. `sum3` is `sum-along`, and says
that the product or a sum may be past the top. The header's "less than half" is now the
contract's too. The minor notes ask for nothing: a point on an axis or a circle in exact
arithmetic is reported by what the roundings leave, as the contract says, and the margins
the review measured are beside the library's own on [the contract's page](surface.md).

## What the review could not test

Allocation, which the library's own tests measure at nothing a call. That the direction is
the gradient was taken through the reference direction by both; it is the unit vector from
the nearest point, and the distance moves by it.

## What was measured after

1,560 problems at every size, the review's among them: 4,544 answers given, 20 not held, 614 with many nearest, 774 at an apex and 21 on the curve; the worst number of a nearest point at 0.90 of its bound, the worst distance at 0.08 and the worst direction at 0.05; 0 bytes a call.

`tests/plants/surface.py`: 41 planted, 41 caught, in one run on the final source, and the restored source passes. Five are new with these answers: each of the three defects put back, a part halved after it is formed, and a cone's nearest point formed at its own size. One more was planted and taken out as no defect: a cone's own apex is answered before the line it changed is reached.
