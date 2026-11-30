# Batch 11a: the answers to the review of the rotation module's first batch

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. Version 0.11.2.

[The review](review11.md) is kept as its reviewer wrote it. It found one defect in the
code, six in the contract, and made six observations; everything else promised held on
about 850,000 cases against references of its own. Each finding is answered here with a
fix or a reason, in its order. No finding is disputed.

## The findings

**1. Within rounding of a half turn, `exp!` and `compose!` write the negative of the
quaternion promised. The contract corrected, and a report added.** The reviewer is right
that no arithmetic in doubles can meet the promise as it was written: the sign of the
whole quaternion there is the sign of a number that is noise. Both of its recommendations
are taken. The promises are now up to the sign of the whole quaternion at a half turn
reported, and `exp!`, `compose!` and `normalize!` report `rotation-half-turn` as `log!`
did: `exp!` where the scalar part is within its own bound, `2^-50 (1 + θ)`, of nothing,
and the others where it is within `2^-50` of the largest other number. The conventions say
so in place of "exactly zero". A quarter turn about `(0.6, 0.8, 0)` composed with itself,
the review's vectors a rounding either side of a half turn, and its vector of many turns
are fixtures, each asserted to carry the report.

**2. `normalize!` took its sign after dividing, and a scalar part too small beside the
rest lost it. Fixed in the code**, as recommended: the sign is the given scalar part's
own. `(-5e-324, 4, 0, 0)` and `(-1e-200, 1e150, 2e150, -3e150)` are fixtures, and the
tests now hold `normalize!` to the sign of its input, not to the sign of what it writes.

**3. `log!` wrote no rotation for one below about `3 × 10^-162` radians. Fixed in the
code**, by the second of the two remedies: the vector part's length is taken from its own
largest number, as the exponential takes its angle. The promise is now relative as well
as absolute, and the law `log(exp v) = v` is tested to a part in 10^14 of the angle down
to the smallest numbers there are. The review's three inputs are fixtures.

**4. The bounds of `compose!` and `rotate!` had no term for underflow. The contract
corrected**: two units of the smallest number for a product, four for a vector turned, one
for `normalize!`. The tests hold both calls to those at the review's inputs. The minus
zero that an underflowed scalar part left is gone with observation 9.

**5. `rotate!` refused a vector near the top of the format under a quaternion of length
one, and the table said it could not. Both fixed.** The sentence in the table is replaced
by one that is true of every call, with each call saying when it is not held. And the
overflow is removed, at the cost the reviewer named and the contract can bear: a vector
with a number above `2^1000` is turned at a sixteenth of its size and brought back, which
is exact both ways. A half turn of `(10^308, 0, 0)` and of the largest double are
fixtures. What is left is a vector whose turned image is within a rounding of the top,
which the contract now says.

**6. "Not held only for a vector whose length is above the largest double" was off by a
rounding. The contract corrected** to the length as the arithmetic rounds it.

**7. The convention's sentence on a zero scalar part had nothing to say it with in three
calls. Corrected with finding 1**: all four calls that write a quaternion or its logarithm
now have the report.

## The observations

**8. `log!` can write a vector longer than a half turn by a rounding.** The contract says
so. The numbers are each within their bound; a caller that tests the length against a half
turn in doubles should allow a rounding.

**9. A scalar part could be written as minus zero. Fixed**: it is written as its
magnitude, and the tests assert the sign bit.

**10. The order of refusals, and arrays of no numbers.** The contract now gives the order
as measured: the aliasing error first, then sizes, then numbers; and says that two arrays
of no numbers are not looked at by the calls whose output shares no other length with an
input. The code is unchanged.

**11. The bounds had little margin in two places.** `compose!`'s bound is now
`2^-50 |a| |b|`, twice what it was: the review's hill climb reached 0.97 of the old one,
and a promise with nothing to spare is one a different rounding breaks. `exp!`'s one unit
among the smallest numbers is the most the code can make, as the reviewer read, and is
left.

**12. `exp!`'s bound says nothing above `2^50` radians.** The contract says so in as many
words, and every such angle is reported as within reach of a half turn.

**13. Stale text.** The series's start is gone from "How it will be checked".

## What was measured

| | |
| --- | --- |
| Answers held to exact arithmetic | 1,613, of 198 rotation vectors and the review's inputs |
| Half turns reported | 11, each with a scalar part within its reach of nothing |
| The worst error | 0.537 of its bound |
| Allocation | 0 bytes a call, each of the five |
| The scale sweep | as before, and exact where it reaches among the smallest numbers |

## What the planted defects showed

`tests/plants/batch11.py`, brought to the code as it now is, with a plant for each thing
the review changed: 34 planted, 34 caught, none invalid, and the restored source passes.

## Limits

- **The reviewer's own tests are not in the repository.** They are kept with its report's
  folder, outside it; its inputs for each finding are fixtures here.
- **The bounds are still measured and argued, not proved**, as the review says: about
  850,000 cases of its own and these.
- **Another platform's sine, cosine and arctangent** would need the measurements again.
