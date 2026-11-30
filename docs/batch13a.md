# Batch 13a: the answers to the review of the angle about an axis

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. Version 0.13.1.

[The review](review13.md) is kept as its reviewer wrote it. It found one defect in the
code, two in the contract, and made four notes; every other promise held on 1,135,129
calls against references of its own, at both compile policies, and the contract's formulas
against rotations built in 70 digits. Each finding is answered here with a fix or a
reason, in its order. None is disputed.

## The defect

**1. Beside a tie the farther candidate was written. Fixed, in the code.** The turns were
a quotient rounded: the angle held less the twist's angle, over the double nearest a whole
turn. Three roundings go into it, each about a rounding of the angle held, and an angle
held that near a tie had its turn decided by them. The answer was then a candidate of the
twist, to its bound, and the wrong one: more than a half turn from the angle held, at
`10^15` in one case in sixty.

The quotient still gives the count, and what is left then says whether it is one off:
the angle held, less the count times a whole turn, less the twist's angle, with the
product formed in two doubles with no rounding and what a whole turn is beyond its nearest
double taken too. That remainder is good to a few parts in `2^52` of a turn however many
the turns are, so the tie is as narrow as the twist's own angle is known and does not
widen with the angle held. The contract's "exactly a half turn" is now "within the angle's
own bound of a half turn", which is what can be promised of doubles.

The review's five cases are fixtures. Twenty ties `5 × 10^14` turns out, each with a
double within a twentieth of a radian on one side, are tried from each side and each way
round; and the family has 360 rotations of no special kind at angles held of `10^15` and
at every size from `2^43` to `2^52`. Every answer is held to be the nearest candidate
exactly: the angle written, less how far it is from a candidate of the twist, is no more
than a half turn and the angle's own bound from the angle held. The first tests asked
only that it be within a half turn and the whole bound, which at these sizes is most of a
radian and hid it.

## The contract

**2. `cos(σ / 2)` was written above one. Fixed, in the code.** It is a quotient of two
lengths, each rounded, and is one at most; it is written as one at most. The review's two
rotations are fixtures, and every answer of every test is held to it.

**3. `rotation-no-twist` withheld `cos(σ / 2)`, and `2^-26` was a fixed tolerance. Both
changed.** The share about the axis is now written wherever there is a rotation and an
axis. At `2^-26` and below the angle is written too, to the same promise, with the report
`rotation-ill-conditioned`, which batch 12 gives for the same reason: an answer written
and poor, in a proportion the call says. `rotation-no-twist` is given only where `w` and
`p` are both nothing as the arithmetic has them, where there is no line to take an angle
of. So no tolerance withholds an answer, and the conventions' rule that a tolerance is the
caller's is kept: `2^-26` names a report and no more.

## The notes

**4. The stated accuracy of `p`.** The sentence said each number of `(w, p)` is known to
`2^-51 |q|`, and the review measured `p` a little past that. It now says "about", and that
`p` is the less well known of the two. The promise, which held with room, is unchanged.

**5. "Divided by their largest number, which is exact."** It is not, and the docstring no
longer says so.

**6. `rotation-no-rotation` said "from `log!` and `normalize!`"**, in its docstring and in
batch 11's table. Both name `twist!` too. The same was true of `rotation-ill-conditioned`
after the answer to 3, and its docstring says both.

**7. True and not promised.** Now promised: a quaternion and its negative give the same
bits, and so do lengths that differ by a power of two; an answer cannot be written over
the angle held. Now said and not promised: a small twist is not held to its own size, and
why. Left unsaid: that an exact tie writes the half turn above zero, and that the angle is
never minus zero. Both are true of this code and neither is something a caller should
build on.

## What the review could not test

Other platforms' arctangent, arrays of other kinds and calls from several threads are
outside what the library promises anywhere, and [the platform assumption](rotation.md#the-assumption-about-the-platform)
says so for the first. Worst cases instead of samples: the margins the review measured,
1.6 to 1.75, are what there is.

## What was measured after

On the committed tree, at both policies: `ROTATION-TWIST-PASS family=651 answers=1134 ill-conditioned=60 no-twist=5 no-rotation=4 no-axis=5`; 80 answers beside ties; 392 rotations built as a swing and a twist; 969 steps of a hinge followed; the worst error 0.454 of its bound; 0 bytes a call; both entries of the scale sweep exact at every scale.

`tests/plants/batch13.py`: 52 planted, 52 caught, none invalid, and the restored source passes. Among the new ones: the share let past one; the count beside a tie left unmended, each way, mended the wrong way and mended at a quarter turn; the angle written from the count before it is mended; a whole turn taken for its nearest double, and with the wrong sign; and the product's rounding added, left out and formed from the wrong halves. Those of the first roster whose code is gone are gone with it. One written first for this roster left a name unused, which is no defect a reader could make and still compile, and was rewritten.
