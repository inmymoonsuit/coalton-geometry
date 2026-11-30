# Rotations of space

**State: batch 11 is built, 2026-11-30**, and [its record](batch11.md) has what was
measured; batches 12 and 13 are scope only. The module is general-purpose:
it is written to the mathematics, not to one consumer's needs, and it is reviewed batch by
batch by a reader who is given the contract and the commit and writes tests of their own.

Package `coalton-geometry/rotation`, in [`src/rotation.ct`](../src/rotation.ct).

## What it is for

A rigid body's attitude is a rotation, and a solver that moves the body needs four things
of it: a rotation from three free numbers and back, two rotations composed, how the result
moves when the three numbers move, and an angle about an axis that does not jump when the
body turns past a half turn. This module is those, on unit quaternions.

## Scope, in three batches

| Batch | What | State |
| --- | --- | --- |
| 11 | The exponential, from a rotation vector to a unit quaternion; the logarithm, back; the composition of two; a rotation applied to a vector | Built. [The contract below](#batch-11-the-exponential-the-logarithm-composition-and-action) |
| 12 | The right and left Jacobians of the exponential, and their inverses, which are the Jacobians of the logarithm | Scope only: [what it will hold](#batch-12-the-jacobians) |
| 13 | The angle of a rotation about a given axis, followed continuously across whole turns | Scope only: [what it will hold](#batch-13-an-angle-followed-about-an-axis) |

**Not in scope:** rotation matrices as a stored form, Euler angles, rigid motions (a
rotation with a translation), interpolation between rotations, and rotations of the
plane, which are an angle and need no module.

## Conventions

These fix what [the conventions page](../CONTEXT.md#rotations) left provisional.

- **Axes are right-handed, and a positive angle about an axis is counter-clockwise seen
  from the axis's tip.**
- **A quaternion is four doubles, the scalar part first**: `w, x, y, z`, for
  `w + x i + y j + z k` with `i² = j² = k² = i j k = -1`. Its vector part is `(x, y, z)`.
- **A rotation vector is three doubles**: a unit axis times an angle in radians. Any
  finite vector is one; its length is the angle, and it need not be below a half turn.
- **A rotation acts on a column vector from the left**, and the composition `a ∘ b`
  applies `b` first: it is the quaternion product `a b`.
- **A quaternion and its negative are one rotation.** Every call here that writes a
  quaternion writes the one whose scalar part is not below zero. Where the scalar part is
  exactly zero, a half turn, it writes the one it computed, and says which that is.
- **A batch is one array**, a rotation after a rotation: `4 n` doubles for `n` quaternions,
  `3 n` for `n` vectors.

## Batch 11: the exponential, the logarithm, composition and action

Five calls. Each returns a `RotationStatus`, which is about its inputs and is one of
`RotationSuccess`, `RotationBadSize` and `RotationNonFinite`; every status but the first
writes nothing. Each takes `reports`, one number for each rotation it is asked for, with
one meaning in every call:

| | | |
| --- | --- | --- |
| 0 | `rotation-given` | The answer is written |
| 1 | `rotation-not-held` | A number on the way to the answer is too large to hold. The answer's numbers are written as not numbers. No quaternion of length one, and no vector a caller could mean as an angle, ever meets it |
| 2 | `rotation-half-turn` | From `log!` only. The answer is written |
| 3 | `rotation-no-rotation` | From `log!` and `normalize!`: every number of the quaternion is zero. The answer's numbers are written as not numbers |
 An output that is one of the call's inputs is
the error `RotationOutputAliased`, where the two can have one length. Nothing is
allocated.

### The exponential

`exp!(vectors, out, reports) -> RotationStatus`

For each rotation vector `v`, with `θ = |v|`, the unit quaternion of the rotation by `θ`
about `v / θ`:

    q  =  ± ( cos(θ / 2),  (sin(θ / 2) / θ) v )

with the sign that makes the scalar part not below zero. At `v = 0` it is `(1, 0, 0, 0)`.
It is not held only for a vector whose length is above the largest double.

The factor `sin(θ / 2) / θ` is `1/2` at zero and has no singularity, and **it is taken
as that quotient at every angle, with no series**: at a small angle the sine is its
argument to the last place, and nothing is subtracted. *As built:* the draft took a series
below `2^-10`; planted defects in it went unnoticed because it guarded nothing, and it was
removed.

**Promised:** the scalar part is within `2^-50 (1 + θ)` of exact, and each number of the
vector part within `2^-50 (1 + θ) min(1, θ)`, and one unit of the smallest number the
format has besides. The second is a promise relative to the angle: a rotation of `10^-9`
is held to as many places as a rotation of one. The `1 + θ` is there because an angle of
many turns is known only to its own rounding, `2^-52 θ`, and half of that is what the sine
and the cosine of `θ / 2` move by.

### The logarithm

`log!(quaternions, out, reports) -> RotationStatus`

For each quaternion `q = (w, u)`, the rotation vector of the rotation it stands for, of
length at most a half turn. With `(w, u)` replaced by its negative where `w` is below zero:

    v  =  ( 2 atan2(|u|, w) / |u| ) u

and `v = 0` where `u = 0`. **The quaternion need not be of length one**: the formula
depends only on its direction, and a quaternion that has drifted from unit length by
rounding gives the rotation vector of the unit quaternion along it. It is divided by its
largest number before anything else, so no quaternion of finite numbers is too large or
too small for it, and `rotation-not-held` does not arise.

**A half turn.** Where `|w|` is no more than `2^-50` of the quaternion's largest number,
the rotation is a half turn or within the arithmetic's reach of one, where `v` and `-v`
are the same rotation and which is written depends on the sign of a number that is noise.
The report is `rotation-half-turn`, and **the vector is written**: the one the sign of the
quaternion's own `w` gives, and for `w = 0` the one along its vector part. A caller that
needs continuity through a half turn keeps the quaternion.

The angle is twice the arctangent of whichever of `|u| / w` and `w / |u|` is at most one,
the second taken from a quarter turn, so that no quotient overflows and the arctangent is
never asked for an argument above one.

**Promised:** each number of a vector given is within `2^-49` of exact, in radians.

### Composition

`compose!(a, b, out, reports) -> RotationStatus`

For each pair, the product `a b`, the rotation `b` and then `a`, with the sign that makes
its scalar part not below zero:

    (a b)_w  =  a_w b_w - a_u · b_u        (a b)_u  =  a_w b_u + b_w a_u + a_u × b_u

**It is not brought to length one.** The product of two quaternions has the product of
their lengths, exactly; of two unit quaternions to the rounding of each, it has length one
to a few roundings more, and a long chain of products drifts. `normalize!`, below, is the
caller's to call when it wants.

**Promised:** each number is within `2^-51 |a| |b|` of exact.

`normalize!(quaternions, out, reports) -> RotationStatus` divides each quaternion by its
length, with the sign that makes its scalar part not below zero. No quaternion of finite
numbers is too large or too small for it; one of nothing is `rotation-no-rotation`. `out` may be `quaternions` itself: it is the one call here that works in place.
**Promised:** each number is within `2^-51` of exact.

### A rotation applied to a vector

`rotate!(quaternions, vectors, out, reports) -> RotationStatus`

For each quaternion `q = (w, u)` and vector `x`:

    x'  =  x  +  2 w (u × x)  +  2 u × (u × x)

which is `R(q) x` for a unit quaternion. **The quaternion is taken as it is given**: for
one of length `λ` the formula is the rotation of the unit quaternion along it only where
`λ = 1`, and it is not divided by `λ²` here. A caller with a quaternion of unknown length
calls `normalize!` first.

**Promised:** each number is within `2^-49 |x| (1 + |q|²)` of the formula's exact value.

### How it will be checked

- **Exact references.** The exponential against the series of the sine and the cosine
  summed in rational intervals, as [the ellipse's tests](conic-ellipse.md) do; composition
  and action against rational arithmetic, which has no error at all; the logarithm against
  the exponential, since an interval that holds `v` is one whose exponential holds `q`.
- **Laws.** `exp(log q)` is `q` along its direction; `log(exp v)` is `v` for `|v|` below a
  half turn and `v` less whole turns above it; `rotate` by `a b` is `rotate` by `b` and
  then by `a`; lengths and angles are kept; a quaternion and its negative give one answer.
- **The edges.** Angles from zero through `2^-600` and `2^-10`, on both sides of the
  series's start; a half turn to the last bit, on both sides; many turns; vectors and
  quaternions at both ends of the format.
- **The two rosters, planted defects, allocation**, as for every batch.

### The assumption about the platform

The sine and the cosine within one unit in the last place, as [the ellipse module
assumes](conic-ellipse.md#the-one-assumption-about-the-platform) and measures; and, new
here, the arctangent of a number at most one within two. The logarithm's promise is tested
through the exponential, so an arctangent worse than that would fail it.

## Batch 12: the Jacobians

*Scope only; its contract is written before it is built.*

With `Exp` the exponential above and `⊕` the composition on the right, `q ⊕ δ = q Exp(δ)`:

- **The right Jacobian** `J_r(v)`, three by three: `Exp(v + δ) ≈ Exp(v) Exp(J_r(v) δ)`.
- **The left Jacobian** `J_l(v) = J_r(v)ᵀ = J_r(-v)`: `Exp(v + δ) ≈ Exp(J_l(v) δ) Exp(v)`.
- **Their inverses**, which are the Jacobians of the logarithm, and do not exist at a
  whole turn, which is reported.
- **The Jacobians of composition and of action** in each argument, which are rotations
  and skew matrices and need no series.

Their closed forms have coefficients `(1 - cos θ) / θ²` and `(θ - sin θ) / θ³`, which lose
their last places to cancellation at a small angle. The first is `2 sin²(θ / 2) / θ²` and
needs no series. The second, and the inverse's, are taken from their series below an
angle that the contract will derive, with the error of both forms on each side of it.

## Batch 13: an angle followed about an axis

*Scope only.*

A hinge turns about an axis, and the angle a solver wants is one that reaches `3π` after a
turn and a half, not `-π`. Given a rotation, a unit axis and the angle held before, the
call returns the angle of the rotation's part about that axis nearest the one held, and
reports where the rotation has no part about that axis to speak of: where it turns the
axis itself over, by a half turn about a line across it.

## Where the method is read

Solà, Deray and Atchuthan, appendix B: the exponential and the logarithm of unit
quaternions, the action, and the closed forms of the Jacobians. Todesco and Brüls, 5.1:
that the closed forms lose accuracy at a small angle, and how. Neither's code is read;
[the provenance page](provenance.md) has the rule, and [the references](references.md) the
editions.

## Open, for the reviewer to weigh

1. **The logarithm writes a vector at a half turn**, with a report, where it could have
   refused. A half turn is an ordinary rotation and its vector is a correct one; what is
   not determined is which of two, and the report says so.
2. **`rotate!` does not divide by the square of the quaternion's length.** It keeps the
   call a formula with a bound, and leaves drift to `normalize!`.
3. **No call takes or returns a rotation matrix.** One is nine numbers a caller forms from
   `rotate!` on the three axes, if it wants it.
