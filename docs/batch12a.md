# Batch 12a: the answers to the review of the Jacobians

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. Version 0.12.1.

[The review](review12.md) is kept as its reviewer wrote it. It found three defects in the
code, one of them real and two small, six in the contract, and made five observations;
every other promise held on about 164,000 calls against references of its own, and the
meaning of each Jacobian against a derivative taken with no Jacobian's formula in it. Each
finding is answered here with a fix or a reason, in its order. None is disputed.

## The defects in the code

**1. `jacobian!` wrote not-a-number, and reported it given, for a vector whose length is
the smallest number there is. Fixed.** Half of that number rounds to nothing, and nothing
over nothing is no number. Where half the angle is nothing the coefficient is now nothing,
which it is to the one place it could have; the inverse's own quotient of the same kind,
which did no harm by an accident of a comparison, is one there. The eighteen vectors the
reviewer names are covered by fixtures of each shape, held to exact arithmetic, and a
plant that puts the test on the angle in place of its half is caught.

This is the mistake the fix batch was about, made again in a batch written after it: a
number formed on the way that the format cannot hold. The fixtures began at `2^-1070`,
four units above where it shows. They now begin at one.

**2. `jacobian-inverse!` refused an inverse whose every number can be held. Fixed.** Half
the angle is multiplied by the cotangent; it is no longer divided by the sine first. The
reviewer's vector, whose largest number is nine tenths of the largest double, is a fixture
and is given. A coefficient too large whose products with the axis are not is still
refused, at angles where, as the reviewer says, the angle as rounded is another angle.

**3. `jacobian!` refused every vector too long for its length to be one number, though
its Jacobian is a matrix of numbers no larger than one. Fixed.** There the first
coefficient is nothing and the second is one, each to far beyond a double's last place
whatever the angle, and the matrix is `n nᵀ`. `jacobian!` is now always held. The
inverse of such a vector rests on the angle itself and is still not held.

## The defects in the contract

**4. The `jacobian!` section did not say when it is not held.** It now says it always is.

**5. The inverse's sentence on not held was not the code's condition.** It is now: the
angle as rounded, or `C` as computed, with the plain statement that above about `2^52` an
angle is known to no better than a turn and the report, `m` and the numbers are of the
angle as rounded.

**6. `rotation-near-whole-turn` was given at every angle above about 2048 radians.
Renamed**, to `rotation-ill-conditioned`, and described as what it is: `m` above `2^20`,
which is near a whole turn or at any large angle, since `m` is never below `(θ / 2)²`.
The test is unchanged; it is the reviewer's first remedy, the honest name. The half turn
of 705 half turns that it found is a fixture.

**7. The matrices were written a row after a row, against the conventions page. The code
changed.** Every matrix of the three calls is now a column after a column, as the
conventions have it and as the sister library does, so that one of these can be handed to
that library as it is. The contract says where the number of a row and a column is.

**8. "Within `m` times the Jacobian's own bound" was ambiguous.** It now says that `m`
multiplies all three parts.

**9. The sentence explaining the promise overstated it.** It is rewritten to the
reviewer's reading: the matrix less the identity as a whole, and its skew part, are held
relative to the angle; the symmetric part and the diagonal are not, to their own size.
"Derived" is now "chosen" for the hand-over at one, with the angle from which the written
form would do.

## The observations

**10 and 11.** The unit of the smallest number is reached and not passed; elsewhere the
bound has room of sixty. Left as they are.

**12. The series.** "Under four places" is corrected to about three for the first
coefficient; the second's loss of nearly five at one is within what its contract sentence
gives. Each series carries a term or two more than its claim needs, and they stay.

**13. `J_l` is the transpose of `J_r` and is `J_r(-v)`, bit for bit.** The contract now
says so.

**14. Nothing asked with a side that is neither is `RotationBadSide`.** As the order
gives, and left.

## What was measured

| | |
| --- | --- |
| Matrices held to exact arithmetic | 912, a column after a column |
| The worst error | 1.000 of its bound, at vectors of the smallest numbers, where the unit allowed is reached |
| Ill-conditioned inverses reported | 6 among the vectors held to exact arithmetic, and the large angle of 705 half turns |
| The meaning | as before: each Jacobian against the exponential of a vector moved, in exact arithmetic, by columns |
| Allocation | 0 bytes a call, each of the three |

## What the planted defects showed

`tests/plants/batch12.py`, brought to the code as it now is, with a plant for each thing
the review changed: 28 planted, 28 caught, none invalid, and the restored source passes.

## Limits

- **The reviewer's own tests are not in the repository.** Its inputs for each finding are
  fixtures here.
- **A matrix written by 0.12.0 is the transpose of the one written now.** 0.12.0 was
  never reviewed or used.
