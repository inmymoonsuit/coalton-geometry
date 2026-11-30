# Batch 12: the Jacobians of rotations

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It waits for its review, by a reader
given the commit, the contract and the reference texts and none of what follows.

## What was built

Three calls in `coalton-geometry/rotation`, to
[their contract](rotation.md#batch-12-the-jacobians): `jacobian!`, the right or the left
Jacobian of the exponential at a rotation vector; `jacobian-inverse!`, its inverse, which
is the derivative of the logarithm, with a report near a whole turn where there is none;
and `matrix!`, the matrix of a quaternion, which is also the Jacobian of composition and
of action. A new status, `RotationBadSide`, and a new report, `rotation-near-whole-turn`.

## Where the method was read

Solà, Deray and Atchuthan: the two Jacobians' definition, II-G, and their closed forms,
equations 143 to 147; the blocks of composition and action, 140 to 142, 150 and 151.
Todesco and Brüls, 5.1, for why the closed forms lose places at a small angle. The series'
coefficients are the factorials' and the Bernoulli numbers', formed exactly where the
source is read; the angle at which each hands over is the contract's own. No code was read.

## What the build changed in the contract

**The matrix of a quaternion is the matrix `rotate!` applies, for any quaternion.** The
draft gave the form with `w²` on the diagonal, which is that matrix only for a quaternion
of length one. The test that the matrix times a vector is the vector `rotate!` writes
refused it at `(3, 0, -4, 0)`, and the form is now `I + 2 w [u] + 2 [u]²`.

**The promise became relative to the angle**, as the exponential's did in batch 11 and for
the same reason. Under a bound that did not shrink with the angle, the written forms of
the coefficients are good enough at every angle and the series guard nothing. The part of
a Jacobian that is not the identity is what a small rotation's has to say, so the bound is
now `2^-52` and `2^-46 (1 + θ) min(1, θ)`, and a plant that keeps the written forms down to
`2^-20` is caught.

## What was measured

### Against exact arithmetic

| | |
| --- | --- |
| Rotation vectors | 207: nine directions at 23 lengths, from `2^-1070` through `10^-20`, `10^-5`, both sides of one where the series hand over, a half turn, toward a whole turn at 6, 6.5 and 12.5, to 31 radians |
| Matrices held | 880: each vector's four, right and left, the Jacobian and its inverse, and the quaternions' own, each of nine numbers within the bound the contract gives |
| Near a whole turn | 6 inverses reported, each still within its bound, which is wide there in proportion |
| Not held | 3: a vector too long for its length, and inverses at angles near the top of the format |
| The worst error | 0.500 of its bound |

Below `2^-20` the summed series of the sine and the cosine are too coarse beside the
differences the coefficients are, and the reference encloses each coefficient by the first
terms of its own series with the next as the width.

### The meaning

A formula evaluated exactly can be the wrong formula. Each Jacobian written is held to
what it is the derivative of, in exact arithmetic: for five vectors and three rational
increments of about `2^-40`, on each side, the exponential of the vector moved is the
exponential composed with the exponential of the Jacobian times the increment, to `10^-21`.
Each inverse times the matrix it inverts is the identity to `10^-13`. The matrix of a
quaternion times a vector is the vector `rotate!` writes, for 46 quaternions of any length.
And the two blocks the contract says the matrix gives are tried through the calls
themselves: a product with its first factor moved is the product moved by the transpose of
the second's matrix, and a vector turned by a rotation moved moves by the formula.
127 comparisons.

### Answers known in advance

At no rotation all four are the identity, exactly. At a half turn about z the right
Jacobian is `((0, 2/π, 0), (-2/π, 0, 0), (0, 0, 1))`, and the left is its transpose. A
quarter turn about z has a matrix whose first column is `(0, 1, 0)`.

### Refusals, a batch and its members, allocation

Every size of every array of the three; a number that is not finite; a side of 2 and of
99, said after a number that is not finite; nothing asked, which is a call with nothing to
do; a matrix too large to hold. A batch of four is its four, bit for bit, in each call and
on each side. Through loops compiled in another file and package, at both safety policies:
0 bytes a call, each of the three.

### The scale sweep

| Entry | Across the sweep |
| --- | --- |
| A Jacobian and its inverse carry their own vector to itself | at every scale from 2^-1020 to 2^1020, and among the smallest numbers. An angle has no scale, so this is what there is to ask |
| The matrix of a quaternion, off its diagonal | exact from 2^-520 to 2^510; below, its numbers are themselves too small to be normal; above, too large to hold, and refused |

### The aliasing roster

All three are members. A matrix is nine numbers, a vector three and a quaternion four, so
none has two arrays of one length.

## What the planted defects showed

`tests/plants/batch12.py`: 24 planted, 24 caught, none invalid, and the restored source passes. The first run caught 22. A plant that keeps the written forms of the coefficients down to 2^-20 was missed because the bound had a floor of 2^-52 on every number, under which those forms are good enough; the floor is now on the diagonal alone, and the plant is caught. A plant that looked at one number of an inverse for one too large was the same program, since every number of such an inverse is not finite, and was rewritten.

## Limits

- **No timing was taken.**
- **No bound is written beside a number.** The bounds are in the contract.
- **Near a whole turn the inverse is written and is poor**, in the proportion the contract
  gives, and says so. At angles near the top of the format it may not be held at all.
- **The Jacobians of composition and of action have no call.** They are `matrix!` and its
  transpose, and the contract's table says which.
