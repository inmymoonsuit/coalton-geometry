# Batch 11: rotations, their exponential, logarithm, composition and action

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It waits for its review, by a reader
given the commit, the contract and the reference texts and none of what follows.

The first of the general modules, written to the mathematics and to no consumer.

## What was built

A new package, `coalton-geometry/rotation`, to
[its contract](rotation.md#batch-11-the-exponential-the-logarithm-composition-and-action),
with five calls on unit quaternions, the scalar part first: `exp!`, from rotation vectors;
`log!`, back to them; `compose!`, the product of two; `normalize!`, to length one; and
`rotate!`, a rotation applied to a vector. Every one takes a batch and writes a report for
each rotation.

## Where the method was read

Solà, Deray and Atchuthan, appendix B: the exponential and the logarithm of unit
quaternions, equations 132 and 133, and the action, 136 to 138. Todesco and Brüls, 5.1,
for where closed forms of this kind lose accuracy at a small angle; the exponential's own
factor turned out to lose none, below. No code was read.

## What the build changed in the contract

**The exponential has no series.** The draft took `sin(θ / 2) / θ` from its series below
`2^-10`, and then, when that was seen to guard nothing, took it to be one half below
`2^-500`. Planted defects in both went unnoticed, and each was right to: the quotient is
good to the last place at every angle, since the sine of a small number is that number
and nothing is subtracted, and where half the angle is too small to be a normal number
the vector part is too, and is right to the one place it has. The code is the quotient.

**The promise of the vector part became relative to the angle**, which is what showed the
first of those. Under a bound that did not shrink with the angle, a wrong term of the
series was within the bound.

## What was measured

### Against exact arithmetic

| | |
| --- | --- |
| Rotation vectors | 198: nine directions, at 22 lengths from `2^-1070`, where the numbers are not normal, through `10^-20`, `10^-5`, one, a half turn to seven places and to fourteen, a whole turn, and 31 radians |
| The exponential | each against the sine and the cosine summed in rational intervals, and below `2^-60`, where that sum is too coarse, against `h (1 - h²/6) ≤ sin h ≤ h` |
| The logarithm | of each quaternion so made, and of each at another length from `10^-20` to `10^20` and with the other sign: the vector written is at most a half turn long, and its exact exponential is the quaternion over its length, to `2^-49 / π`, which holds the vector within `2^-49` |
| Composition, normalisation, action | each number against rational arithmetic, within the bound the contract gives |
| Answers held | 1596 |
| The worst error | 0.537 of its bound |

### Laws

The logarithm of the exponential of a vector shorter than a half turn is the vector. A
quaternion of another length, or its negative, has the same logarithm. A vector turned by
`b` and then by `a` is the vector turned by `a b`, and a turn keeps its length. A
quaternion and its negative turn a vector to the same numbers, and have the same
logarithm, bit for bit.

### Answers known in advance

A quarter turn about z is `(√½, 0, 0, √½)` and takes x to y; a quarter turn about x and
then one about z takes y to z. Three quarters of a turn is written as a quarter turn the
other way, with a scalar part above zero. The logarithm of `(0, 0, 0, 1)` is a half turn
about z, reported as one; with a scalar part of `2^-60` either way it is that vector and
its negative, both reported. `(3, 0, 4, 0)` has the logarithm of `(3/5, 0, 4/5, 0)`.

### Not held, and no rotation

A vector whose length is above the largest double. Products of quaternions of `10^200`,
one for each of the four numbers of the product alone being too large. Vectors of
`10^200` turned by quaternions of `10^100`, one for each of the three numbers. A
quaternion of four zeros, to `log!` and to `normalize!`.

### Refusals, a batch and its members, allocation

Every size of every array of the five; a number that is not finite in each input of each;
nothing asked, which is a call with nothing to do; a product written over either factor,
and a vector over the one it is turned from. A quaternion may be both factors of its own
square, and may be brought to length one where it stands. A batch of four is its four,
bit for bit, in each of the five. Through loops compiled in another file and package, at
both safety policies: 0 bytes a call, each of the five.

### The scale sweep

| Entry | Across the sweep |
| --- | --- |
| The exponential of a vector of any size is of length one, with a scalar part not below zero | at every scale from 2^-1020 to 2^1020. An angle has no scale, so this is what there is to ask |
| The logarithm and the unit quaternion, the quaternion scaled | exact at every scale |
| A product, one factor scaled; a vector turned, the vector scaled | exact at every scale |

### The aliasing roster

All five are members. A vector is three numbers and a quaternion four, so the exponential
and the logarithm have no two arrays of one length. For the others: see the refusals
above.

## What the planted defects showed

`tests/plants/batch11.py`: 26 planted, 26 caught, none invalid, and the restored source
passes.

**The first run caught 25 of 28, and all three it missed were findings**: the two in the
series, which ended in the series being removed, above; and a product too large to hold
being written, where the only fixture overflowed in its scalar part, which the planted
test still looked at. Fixtures were added in which each number of a product, and of a
vector turned, is alone the one too large.

## Limits

- **No timing was taken.**
- **No bound is written beside a number.** The bounds are in the contract.
- **`rotate!` is the formula for a quaternion of length one, applied to whatever it is
  given.** `normalize!` is the caller's to call.
- **At a half turn the logarithm is one of two vectors**, and says so.
