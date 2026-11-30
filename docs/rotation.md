# Rotations of space

**State: batch 11 is built, 2026-11-30**, and [its record](batch11.md) has what was
measured. It has been reviewed: [the review](review11.md) is kept as its reviewer wrote it,
and [the answers](batch11a.md) say what each finding changed, here and in the code. Batch 12 is built too, and [its record](batch12.md) has what was measured; batch 13 is built, and [its record](batch13.md) has what was measured; it has been reviewed too, with [the review](review13.md) kept as written and [the answers](batch13a.md) beside it. The module is general-purpose:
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
| 12 | The right and left Jacobians of the exponential, their inverses, which are the Jacobians of the logarithm, and the matrix of a rotation | Built. [Its contract](#batch-12-the-jacobians) |
| 13 | The angle of a rotation about a given axis, followed continuously across whole turns | [Its contract](#batch-13-an-angle-followed-about-an-axis); [built](batch13.md) |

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
  quaternion writes the one whose scalar part is not below zero, and never as minus zero.
  **At a half turn the scalar part is nothing, and within the arithmetic's reach of a half
  turn its sign is noise**: which of the two quaternions is written there rests on a
  rounding, no arithmetic in doubles can do otherwise, and the call says so, with the report
  `rotation-half-turn`. There every promise about the numbers is up to the sign of the whole
  quaternion.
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
| 1 | `rotation-not-held` | A number of the answer, as the arithmetic rounds it, is too large to hold. The answer's numbers are written as not numbers. Each call says when |
| 2 | `rotation-half-turn` | The rotation is a half turn or within the arithmetic's reach of one. **The answer is written**, and is one of two that are the same rotation. Each call says where its reach is |
| 3 | `rotation-no-rotation` | From `log!`, `normalize!` and `twist!`: every number of the quaternion is zero. The answer's numbers are written as not numbers |

**The order of refusals.** An output that is one of the call's inputs is the error
`RotationOutputAliased`, raised before anything else is looked at, sizes included; it is
raised only for the pairs each call names, and two arrays of no numbers are not looked at
by the calls whose output can share no other length with an input. Then the sizes:
`RotationBadSize`. Then every number of every input: `RotationNonFinite`. Nothing is
allocated.

### The exponential

`exp!(vectors, out, reports) -> RotationStatus`

For each rotation vector `v`, with `θ = |v|`, the unit quaternion of the rotation by `θ`
about `v / θ`:

    q  =  ± ( cos(θ / 2),  (sin(θ / 2) / θ) v )

with the sign that makes the scalar part not below zero. At `v = 0` it is `(1, 0, 0, 0)`.
It is not held only for a vector whose length, as the arithmetic rounds it, is above the
largest double: that is a vector longer than that, or within a rounding of it.

**A half turn.** Where the scalar part computed is no more than `2^-50 (1 + θ)`, which is
its own bound, the report is `rotation-half-turn`: the angle is within its rounding of an
odd number of half turns, and the quaternion written may be the negative of the one a
longer arithmetic would write. For an angle above `2^50` that is every angle: such an
angle is known to no better than a turn, the bound below says nothing of it, and what is
written is a quaternion of length one.

The factor `sin(θ / 2) / θ` is `1/2` at zero and has no singularity, and **it is taken
as that quotient at every angle, with no series**: at a small angle the sine is its
argument to the last place, and nothing is subtracted. *As built:* the draft took a series
below `2^-10`; planted defects in it went unnoticed because it guarded nothing, and it was
removed.

**Promised:** the scalar part is within `2^-50 (1 + θ)` of exact, and each number of the
vector part within `2^-50 (1 + θ) min(1, θ)`, and one unit of the smallest number the
format has besides; at a half turn reported, up to the sign of the whole quaternion. The second is a promise relative to the angle: a rotation of `10^-9`
is held to as many places as a rotation of one. The `1 + θ` is there because an angle of
many turns is known only to its own rounding, `2^-52 θ`, and half of that is what the sine
and the cosine of `θ / 2` move by.

### The logarithm

`log!(quaternions, out, reports) -> RotationStatus`

For each quaternion `q = (w, u)`, the rotation vector of the rotation it stands for, of
length at most a half turn; the numbers written are each within their bound of that
vector's, so their own length can pass a half turn by a rounding. With `(w, u)` replaced by its negative where `w` is below zero:

    v  =  ( 2 atan2(|u|, w) / |u| ) u

and `v = 0` where `u = 0`. **The quaternion need not be of length one**: the formula
depends only on its direction, and a quaternion that has drifted from unit length by
rounding gives the rotation vector of the unit quaternion along it. It is divided by its
largest number before anything else, and the vector part's length is then taken from the
vector part's own largest number, so no quaternion of finite numbers is too large or too
small for it, a vector part far smaller than the scalar part is not squared away, and
`rotation-not-held` does not arise. *As built first*, the vector part was squared as it
stood and a rotation below `3 × 10^-162` radians had the logarithm zero; the review found
that.

**A half turn.** Where `|w|` is no more than `2^-50` of the quaternion's largest number,
the rotation is a half turn or within the arithmetic's reach of one, where `v` and `-v`
are the same rotation and which is written depends on the sign of a number that is noise.
The report is `rotation-half-turn`, and **the vector is written**: the one the sign of the
quaternion's own `w` gives, and for `w = 0` the one along its vector part. A caller that
needs continuity through a half turn keeps the quaternion.

The angle is twice the arctangent of whichever of `|u| / w` and `w / |u|` is at most one,
the second taken from a quarter turn, so that no quotient overflows and the arctangent is
never asked for an argument above one.

**Promised:** each number of a vector given is within `2^-49` of exact, in radians, and
within `2^-46` of the vector's own length besides where that is smaller, and two units of
the smallest number the format has: a small rotation's logarithm is held to as many places
as a large one's, and `log(exp v)` is `v` to that for every `v` shorter than a half turn.
At a half turn reported, up to the sign of the whole vector.

### Composition

`compose!(a, b, out, reports) -> RotationStatus`

For each pair, the product `a b`, the rotation `b` and then `a`, with the sign that makes
its scalar part not below zero:

    (a b)_w  =  a_w b_w - a_u · b_u        (a b)_u  =  a_w b_u + b_w a_u + a_u × b_u

**It is not brought to length one.** The product of two quaternions has the product of
their lengths, exactly; of two unit quaternions to the rounding of each, it has length one
to a few roundings more, and a long chain of products drifts. `normalize!`, below, is the
caller's to call when it wants.

**A half turn.** Where the scalar part computed is no more than `2^-50` of the largest
number of the vector part, the report is `rotation-half-turn`, and the product written may
be the negative of the exact one. A quarter turn composed with itself is the ordinary case.

It is not held where a number of the product is too large to hold.

**Promised:** each number is within `2^-50 |a| |b|` of exact, and two units of the smallest
number the format has; at a half turn reported, up to the sign of the whole quaternion.
*Corrected after the review*, which reached 0.97 of a bound half as wide and found no term
for a product too small to be normal.

`normalize!(quaternions, out, reports) -> RotationStatus` divides each quaternion by its
length, with the sign that makes its scalar part not below zero: **the sign of the scalar
part as it is given**, however small it is beside the rest, so that a quaternion and its
unit quaternion always have one logarithm. Its report is `rotation-half-turn` where the
scalar part written is no more than `2^-50` of the largest other, for a caller's
information; nothing here rests on a rounding. No quaternion of finite numbers is too
large or too small for it; one of nothing is `rotation-no-rotation`. `out` may be `quaternions` itself: it is the one call here that works in place.
**Promised:** each number is within `2^-51` of exact, and one unit of the smallest number
the format has.

### A rotation applied to a vector

`rotate!(quaternions, vectors, out, reports) -> RotationStatus`

For each quaternion `q = (w, u)` and vector `x`:

    x'  =  x  +  2 w (u × x)  +  2 u × (u × x)

which is `R(q) x` for a unit quaternion. **The quaternion is taken as it is given**: for
one of length `λ` the formula is the rotation of the unit quaternion along it only where
`λ = 1`, and it is not divided by `λ²` here. A caller with a quaternion of unknown length
calls `normalize!` first.

It is not held where a number of the vector turned, as the arithmetic rounds it, is too
large to hold: a vector within a rounding of the top of the format, or a quaternion that
makes it longer. A vector with a number above `2^1000` is turned at a sixteenth of its
size and brought back, both exactly, so that the doubling in the formula does not pass
the top where the answer does not. *As built first* it did, and a half turn of a vector of
`10^308` was refused; the review found that.

**Promised:** each number is within `2^-49 |x| (1 + |q|²)` of the formula's exact value,
and four units of the smallest number the format has.

### How it will be checked

- **Exact references.** The exponential against the series of the sine and the cosine
  summed in rational intervals, as [the ellipse's tests](conic-ellipse.md) do; composition
  and action against rational arithmetic, which has no error at all; the logarithm against
  the exponential, since an interval that holds `v` is one whose exponential holds `q`.
- **Laws.** `exp(log q)` is `q` along its direction; `log(exp v)` is `v` for `|v|` below a
  half turn and `v` less whole turns above it; `rotate` by `a b` is `rotate` by `b` and
  then by `a`; lengths and angles are kept; a quaternion and its negative give one answer.
- **The edges.** Angles from zero through the smallest numbers there are; a half turn to the last bit, on both sides; many turns; vectors and
  quaternions at both ends of the format.
- **The two rosters, planted defects, allocation**, as for every batch.

### The assumption about the platform

The sine and the cosine within one unit in the last place, as [the ellipse module
assumes](conic-ellipse.md#the-one-assumption-about-the-platform) and measures; and, new
here, the arctangent of a number at most one within two. The logarithm's promise is tested
through the exponential, so an arctangent worse than that would fail it.

## Batch 12: the Jacobians

*Built 2026-11-30;* [its record](batch12.md) *has what was measured. It has been reviewed:* [the review](review12.md) *is kept as its reviewer wrote it, and* [the answers](batch12a.md) *say what each finding changed.* Three calls, with the statuses, the reports and the
rules of [batch 11](#batch-11-the-exponential-the-logarithm-composition-and-action).

A rotation is moved a little in one of two ways: by a small rotation applied after it in
its own frame, `q Exp(δ)`, or before it in the fixed frame, `Exp(δ) q`. The first is the
**right** side and the second the **left**. A matrix is nine doubles, **a column after a
column**, as [the conventions](../CONTEXT.md) have every matrix and as the sister library
does: the number in row `r` and column `c`, counted from nothing, is at place `3 c + r`.
*As built first* the three calls wrote a row after a row; the review found the two pages
disagreeing.

### The Jacobians of the exponential

`jacobian!(vectors, side, out, reports) -> RotationStatus`

`side` is `side-right` (0) or `side-left` (1); anything else is the status
`RotationBadSide`, asked after the sizes and after every number is found finite. For each rotation vector `v`, with `θ = |v|` and `[v]` the matrix of
`x ↦ v × x`, `out` is the three by three matrix

    J_r(v)  =  I  -  a [v]  +  b [v]²        J_l(v)  =  I  +  a [v]  +  b [v]²

    a  =  (1 - cos θ) / θ²        b  =  (θ - sin θ) / θ³

for which, to the first order in a small `δ`,

    Exp(v + δ)  =  Exp(v) Exp(J_r(v) δ)  =  Exp(J_l(v) δ) Exp(v)

`J_l` is the transpose of `J_r`, and is `J_r(-v)`, both bit for bit. At `v = 0` both are
the identity.

**It is always held.** For a vector whose length is too large to be one number the
matrix is still one of numbers no larger than one: `A` is nothing there and `B` is one,
each to far beyond a double's last place, and the matrix written is `n nᵀ`.

**How it is computed.** The vector is divided by its length first, `n = v / θ`, and the
matrix is `I ∓ A [n] + B [n]²` with `A = a θ` and `B = b θ²`, so that no product of the
vector's own numbers is formed and none can overflow or underflow. `a` is
`2 sin²(θ / 2) / θ²`, in which nothing is subtracted: it is good to a few last places at every angle. `b` has no such form. As
written, its numerator is the difference of two numbers that agree to `θ² / 6` of
themselves, so it loses `12 / θ²` roundings, and below `θ = 1` it is taken instead from
its series,

    b  =  1/6 - θ²/120 + θ⁴/5040 - ...  =  Σ (-1)^n θ^(2n) / (2n + 3)!

summed to the term in `θ^16`, the first left out being below `2^-54` of the sum there. At
`θ = 1` the written form has lost about three places of fifty-three, and it loses fewer
above. The hand-over at one is a comfortable choice and not a derived one: under the
promise below the written form would do from about `2^-6`.

**Promised:** each of the nine numbers is within `2^-46 (1 + θ) min(1, θ)` of exact, and a
number of the diagonal within `2^-52` besides, and one unit of the smallest number the
format has. The `2^-52` is the rounding of a number near one; the rest is relative to the
angle, so that the matrix less the identity, taken as a whole, is held to as many places at
`10^-9` as at one. That is a statement of the whole and of its larger part, the skew one,
of the angle's own size; the symmetric part, of the size of the angle's square, is held
against the same bound and so to fewer places of its own, and the diagonal's departure from
one is under its `2^-52`. It is this that the series are for: under a bound that did not shrink with the angle the written forms would
do at every angle, as the first batch's review of the exponential's own series showed.

### The Jacobians of the logarithm

`jacobian-inverse!(vectors, side, out, reports) -> RotationStatus`

The inverse of the matrix above, which is the derivative of the logarithm: for
`v = Log(q)`, `Log(q Exp(δ)) = v + J_r⁻¹(v) δ` to the first order, and
`Log(Exp(δ) q) = v + J_l⁻¹(v) δ`.

    J_r⁻¹(v)  =  I  +  ½ [v]  +  c [v]²        J_l⁻¹(v)  =  I  -  ½ [v]  +  c [v]²

    c  =  ( 1 - (θ / 2) cot(θ / 2) ) / θ²

`c` loses `24 / θ²` roundings to its subtraction, and below `θ = 1` it is taken from its
series, whose coefficients are the Bernoulli numbers',

    c  =  1/12 + θ²/720 + θ⁴/30240 + ...  =  Σ |B_2n| θ^(2n - 2) / (2n)!

summed to the term in `θ^22`, the first left out being below `2^-54` of the sum there.

**The inverse does not exist at a whole turn**, `θ = 2π` and its multiples, where the
exponential folds every axis onto no rotation at all; there `cot(θ / 2)` has a pole. No
double is such a `θ`, and near one the matrix is large and its last places are lost in
proportion. With `m = (θ / 2)² / sin²(θ / 2)`, which is one at a small angle, grows without
limit toward a whole turn, **and is never below `(θ / 2)²`**:

| | | |
| --- | --- | --- |
| 0 | `rotation-given` | The matrix is written |
| 4 | `rotation-ill-conditioned` | `m` is above `2^20`: the angle is near a whole turn, or it is above about `2^11` radians, where `m` is that large whatever the angle. **The matrix is written**, and is good to fewer places than the promise below would leave it at `m = 2^20`, which is twenty-six |
| 1 | `rotation-not-held` | The angle as the arithmetic rounds it, or `C` as computed from it, is too large to hold |

*Renamed after the review*, which found the report at every large angle, a half turn
among them, under a name that said a whole turn. A rotation vector from `log!` is at most
a half turn long, where `m` is at most `π² / 4`.

**When it is not held.** For a vector whose length, as rounded, is above the largest
double; and for an angle near the top of the format whose `C`, as computed, is: half the
angle is multiplied by the cotangent, not divided by the sine first, so this is not met
where `(θ / 2) cot(θ / 2)` can be held. **Above about `2^52` an angle is known to no
better than a turn**, as the exponential's contract says of its own: there `m`, the
report and the numbers are those of the angle as rounded, which is many turns from the
vector's own length, and may be not held where the exact matrix could be. The promise
below says nothing there in any case.

**Promised:** each of the nine numbers is within `m` times the whole of the Jacobian's
own bound for its place: the part relative to the angle, the diagonal's `2^-52`, and the
unit of the smallest number, all three.

### The matrix of a rotation

`matrix!(quaternions, out, reports) -> RotationStatus`

For each quaternion `q = (w, u)`, with `u = (x, y, z)`, the three by three matrix `R(q)`
that `rotate!` applies, `x' = R(q) x`, which is `I + 2 w [u] + 2 [u]²`:

    | 1 - 2 (y² + z²)    2 (x y - w z)      2 (x z + w y)   |
    | 2 (x y + w z)      1 - 2 (x² + z²)    2 (y z - w x)   |
    | 2 (x z - w y)      2 (y z + w x)      1 - 2 (x² + y²) |

written a column after a column: the first three numbers are its first column.

It is a rotation matrix where the quaternion is of length one. As `rotate!` does, it
takes the quaternion as given, and for any quaternion the two agree: the matrix times a
vector is the vector `rotate!` writes. *As built:* the draft gave the form with `w²` on the
diagonal, which is the same matrix for a quaternion of length one and not otherwise, and
the test of that agreement refused it. It is not held where a number of it is too large
to hold. **Promised:** each number within `2^-50 (1 + |q|²)` of exact, and six units of
the smallest number the format has.

It is here because **the Jacobians of composition and of action are it and its
transpose**, and need no call of their own. With increments on the right:

| Of | In | Is |
| --- | --- | --- |
| `a b` | `a` | `R(b)ᵀ` |
| `a b` | `b` | `I` |
| `R(q) x` | `q` | `-R(q) [x]` |
| `R(q) x` | `x` | `R(q)` |
| the inverse of `q` | `q` | `-R(q)` |

### How it will be checked

- **Exact references.** Each matrix against its formula in rational intervals, the sine
  and the cosine from their summed series, and below the angle where that sum is too
  coarse from the first terms of the series of `a`, `b` and `c` with the next as the
  bound.
- **The meaning.** A formula evaluated exactly can still be the wrong formula. So each
  Jacobian is held to the thing it is the derivative of, in the same exact arithmetic:
  `Exp(v + δ)` against `Exp(v) Exp(J_r δ)` for a rational `δ` of `2^-40`, to the second
  order; and the inverse against the matrix it inverts, the product being the identity.
- **The edges.** Both sides of `θ = 1`, where the series hand over; zero and angles not
  normal; a half turn; angles approaching a whole turn until the report is given, and the
  first double on each side of one.
- **The two rosters, planted defects, allocation**, as for every batch.

### Where it is read

Solà, Deray and Atchuthan: the definition of the two Jacobians, II-G; their closed forms
for rotations of space, equations 143 to 147; the blocks of composition and action, 140
to 142, 150 and 151. Todesco and Brüls, 5.1, for why the closed forms fail at a small
angle. The series' coefficients are the factorials' and the Bernoulli numbers', and the
angle at which each hands over is chosen above, not taken from either paper.

## Batch 13: an angle followed about an axis

*Contract, 2026-11-30; built, with [the record](batch13.md).* One call, with the statuses and the rules of
[batch 11](#batch-11-the-exponential-the-logarithm-composition-and-action).

A hinge turns about an axis, and the angle a solver wants of it is one that reaches `3π`
after a turn and a half, not `-π`. A rotation's logarithm cannot give that: it is at most a
half turn, and it is about the rotation's own axis, not the hinge's.

### The part of a rotation about an axis

Every rotation `q` is, in one way, a rotation about a given unit axis `â` followed by a
rotation about an axis across `â`: `q = s t`, with `t` the **twist**, about `â`, and `s`
the **swing**. With `q = (w, u)` and `p = u · â`:

    t  =  (w, p â) / √(w² + p²)        the twist's angle  φ  =  2 atan2(p, w)

The swing turns `â` itself, through an angle `σ` with `cos(σ / 2) = √(w² + p²) / |q|`.
Where the rotation is about `â` alone there is no swing and `cos(σ / 2)` is one. **Where
it turns `â` right over**, by a half turn about a line across it, `w` and `p` are both
nothing: every angle about `â` is as good as any other, and the rotation has no twist to
speak of.

### The call

`twist!(quaternions, axes, held, out, reports) -> RotationStatus`

For each quaternion, an axis of three doubles and an angle held before: `out` is two
doubles, **the angle of the twist that is nearest the angle held**, which is `φ` and a
whole number of turns, and `cos(σ / 2)`, which says how much of the rotation is about the
axis. **It is never written above one**, though a rounding of its two lengths would have
it so for one rotation in nine that has no swing: a caller may take an arccosine of it.

- **The quaternion need not be of length one, nor the axis.** Both are taken as
  directions: each is divided by its largest number before anything else, and the axis by
  its length.
- **A quaternion and its negative give one answer, bit for bit.** Negating both `w` and
  `p` moves `atan2(p, w)` by a half turn and `φ` by a whole one, and the angle nearest the
  one held is the same. A quaternion or an axis of another length gives the same answer to
  the promise below, and bit for bit where the lengths differ by a power of two.
- **Followed, not wrapped.** The angle written is within a half turn of the angle held,
  for an angle held below `2^50` turns. A caller that gives back each answer as the next call's `held` gets an
  angle that is continuous as the hinge turns, through any number of turns. **The
  candidate written is the one nearest the angle held, but where the angle held is within
  the angle's own bound of a half turn from two candidates**, the first part of the
  promise below, about `2^-49 / c`; there either may be written. That is as narrow as the
  twist's own angle is known, and it does not widen with the angle held: the turns are
  counted against what is left of the angle held with a whole turn taken as two doubles
  and their product formed with no rounding. *As built first*, the turns were a quotient
  rounded, and within a rounding of the angle held from a tie the farther candidate was
  written: one case in sixty at `10^15`. [The review](review13.md) found it.
- **An answer cannot be written over the angle held**: it is two doubles a rotation and
  the angle held is one. A caller that follows a batch copies every second number.

- **From `2^50` turns an angle held is not an angle.** Doubles are then a half turn apart
  and more: the answer is within `2^-51` of itself of the nearest candidate, and from
  `2^52` turns it is the angle held to its last place or two. Which candidate is nearest
  is not to be had there, and the count of turns is mended only below `2^52` of them. The
  promise below says so in its second part. *As written first*, this said "past `2^52`
  turns" and "whatever that is" of the angle held; the review of `angle-about!`, which
  follows its angle by this code, measured an answer four radians from the angle held at
  `2^52` turns less one, inside the bound and outside the words.

`reports` is one number a rotation:

| | | |
| --- | --- | --- |
| 0 | `rotation-given` | The two numbers are written |
| 4 | `rotation-ill-conditioned` | `cos(σ / 2)` as written is no more than `2^-26`: the rotation turns the axis nearly over, and the twist's angle has fewer than half its places. **Both numbers are written**, the angle to the promise below, which says how few |
| 5 | `rotation-no-twist` | `w` and `p` are both nothing, as the arithmetic has them: the rotation turns the axis right over. The angle is written as not a number, and `cos(σ / 2)` as nothing |
| 3 | `rotation-no-rotation` | Every number of the quaternion is zero. The two places are written as not numbers |
| 6 | `rotation-no-axis` | Every number of the axis is zero. The two places are written as not numbers |

**`cos(σ / 2)` is written wherever there is a rotation and an axis**, whatever the report:
it is the number that says how near the axis is to being turned over. **No tolerance
withholds an angle.** `2^-26` only names a report, as `2^20` does for the inverse
Jacobian's, and a caller with another tolerance compares `cos(σ / 2)` with its own. *As
built first*, at `2^-26` and below neither number was written; that was a fixed tolerance
where [the conventions](../CONTEXT.md) ask for a tolerance to be the caller's.

A quaternion of nothing is said before an axis of nothing. **`rotation-not-held` does not
arise**: the angle written is the twist's own and whole turns of the angle held less it,
which is within a part in `2^52` of the angle held and no more than the largest number
there is. *As drafted*, the table had a row for it; no finite angle held reaches it, the
largest number there is included, and a report that cannot be given is not promised.

**Promised.** With `c = cos(σ / 2)` as written: `c` is within `2^-50` of exact and no
more than one, and the angle is within `2^-49 / c`, and `2^-51` of itself besides, of the
candidate it is written for. The first is the twist's own conditioning, the angle of a
vector `(w, p)` of length `c |q|` each of whose numbers is known to about `2^-51 |q|`,
`p` a little less well than `w` since it is a product summed and divided; the second is
the whole turns added, each the double nearest `2π`, and the rounding of the sum. Where
`c` is below `2^-49` the first is more than a half turn and promises nothing.

**The bound is not relative to the twist.** A twist of a small angle is written to
`2^-49 / c` like any other, not to that many of its own places: `p` is a sum of products,
and a small sum of large products has few places. With no swing it does keep them, and a
twist of the smallest size there is, is written exactly.

**How the angle is formed.** `(w, p)` and its negative are one line, and a half turn of
the line's angle is a whole turn of the twist's, which the angle held decides anyway. So
the angle is twice the arctangent of whichever of `p / w` and `w / p` is at most one, with
a quarter turn where it is the second, and no quadrant is looked at.

### How it is checked

- **Exact references.** `p`, `c` and the twist's quaternion in rational intervals; the
  angle by the exponential, as the logarithm is: an angle is the twist's where its exact
  half-angle's cosine and sine are along `(w, p)`.
- **The meaning.** A rotation built as a swing after a twist of a known angle, in exact
  arithmetic, gives that angle back, for swings from none to almost a half turn.
- **Followed.** A hinge turned through ten turns each way in steps below a half turn, each
  answer given back as the next `held`, arrives at the angle it was turned through. From
  an angle held many turns off, the answer is within a half turn of it.
- **The edges.** No swing, and the share about the axis no more than one where a rounding
  passes it; a swing a hair short of a half turn, on both sides of `2^-26`; the axis among
  the smallest numbers and the largest; a quaternion and its negative; a twist of exactly
  a half turn; an angle held of `10^15`.
- **Beside a tie.** Angles held a twentieth of a radian either side of a tie, `5 × 10^14`
  turns out, and at every size from `2^43` to `2^52`: the candidate written is the nearer,
  held exactly.
- **The two rosters, planted defects, allocation**, as for every batch.

### What it does not do

- **The derivative of the twist's angle** in the rotation, which a solver's Jacobian
  wants. It is a row of three numbers and a later batch's.
- **The swing itself**, as a quaternion. It is `q` composed with the twist's conjugate,
  which `compose!` gives once the twist is made by `exp!` from `φ â`.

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
3. **No call takes a rotation matrix**, and batch 11 returns none. Batch 12 returns one,
   because the Jacobians of composition and of action are it.
