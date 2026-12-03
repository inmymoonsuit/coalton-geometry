# Changelog

Changes a caller can meet.

## 0.16.5 — 2026-12-02

Four fixes and two speed-ups contributed by Robert Smith, merged after a review.
[The third fix batch](docs/fixes3.md) has what was measured.

- **`end-shape!` writes the curvature where the first knot span is far smaller than the
  first two together.** 0.16.4 formed their quotient as one number, which underflowed, and
  wrote a curvature of nothing.
- **`held-foot!` does not answer the end of a stretch where a foot is at hand**, at an
  angle within half a last place of the foot or with the fold behind it. It answers the
  foot, or unresolved. Only angles of about `10^10` turns were found to change.
- **`held-foot!` finds a foot of an ellipse whose equation's third-derivative bound is
  above `2^1023`.** 0.16.4 doubled the bound before taking its root and answered an end.
- **`follow-foot!` accepts a cosine and sine pair too small or too large to square.**
  0.16.4 refused it with `EllipseBadRotation`.
- `nearest!`, `differentiate!`, the ellipse's calls and the parabola's are faster, with no
  answer changed.

## 0.16.4 — 2026-11-30

- **No answer changes.** The helpers the modules shared by copy are one internal package,
  `coalton-geometry/internal/vectors`: the look at an input array for numbers that are not
  finite, which six modules each had; the blank answer; and the size, the length and the
  product of three numbers, which the rotations, the measures and the surfaces each had.

## 0.16.3 — 2026-11-30

`surface`, after its review. [The review](docs/review16.md) is kept as written, and
[the answers](docs/batch16a.md) say what each finding changed.

- **`point-cone!` answers a point on the axis inside a cone whose cosine is nothing beside
  its sine**, once the pair is of length one: many nearest, with the distance to the side.
  0.16.2 reported it as at the apex, with a distance of the wrong sign.
- **`point-cylinder!` and `point-cone!` write a nearest point that is a number where a
  part of it is past the top of the format by itself.** 0.16.2 reported it as not held.
- The contract says what is written under `surface-on-curve`, in what order the reports
  are given, that the floating-point traps are to be off, and to what each of the
  direction's relations to its axis is held.

## 0.16.2 — 2026-11-30

- **`surface`, the third of its three passes: the module is built**, and waits for its
  review. Every number written has a bound, held from the smallest number there is to the
  top of the format; no call allocates. [The contract](docs/surface.md) has the promises.
- A point on an axis that no double holds is reported as on it where what the arithmetic
  leaves across the axis is a rounding along it. Under `surface-given` the direction is
  always of length one and stands to the axis as its surface says.
- A sphere's and a cylinder's distance, and a cylinder's nearest point, are written where
  a product or a sum on the way is past the top of the format and the answer is not.
  0.16.1 reported them as not held.

## 0.16.1 — 2026-11-30

- **`surface`, the second of its three passes.** Every report is tested at a place known
  by hand, the plane promise is held, and refusals and batches are tested. A circle of
  radius nothing is now its centre, nearest from everywhere; 0.16.0 reported its axis as
  having many nearest points. Extreme sizes, bounds and allocation are still to come.

## 0.16.0 — 2026-11-30

- **A new package, `coalton-geometry/surface`, in the first of its three passes.**
  `point-sphere!`, `point-cylinder!`, `point-cone!` and `point-circle!` write the signed
  distance from a surface to a point, the nearest point of the surface and the unit normal
  there. Every call is right in the general position at ordinary sizes. **Nothing else is
  promised yet**: the places with no single answer are the second pass, and extreme sizes,
  bounds and allocation the third. [The plan](docs/surface.md) says what each pass holds.

## 0.15.2 — 2026-11-30

- **`held-foot!` finds the fold a stretch ends at when it is walked to from a distance.**
  0.15.1 and every version from 0.6.0 answered `held-unresolved` there, whatever the work
  allowed: the walk closes on a fold by halves and its steps came to less than doubles
  are apart before the slope was within its error, and a step that could not be taken was
  unresolved with no fold asked for. The answer is now `held-locus-end` at the fold, with
  the bound of its enclosure. Answers that were feet, ends or refusals beside a cusp are as
  they were. [The second fix batch](docs/fixes2.md) has the rest.

## 0.15.1 — 2026-11-30

The angles, after their review. [The review](docs/review15.md) is kept as written, and
[the answers](docs/batch15a.md) say what each finding changed.

- **`angle-about!` never writes an angle that is no number under `measure-given`.** 0.15.0
  could, for a direction within about `2^-158` of its axis that was not the axis's own to
  the last place. Such a direction is now reported as along the axis.
- **`angle!` writes each gradient that is a number.** 0.15.0 withheld both where one was
  past the top of the format.
- The contracts of `twist!` and `angle-about!` say that the nearest candidate is to be had
  for an angle held below `2^50` turns, where they said `2^52`. No number written changed
  for that.

## 0.15.0 — 2026-11-30

New calls in `coalton-geometry/measure`: `angle!`, the angle between two directions, with
its gradient in each and the sine that says how well they are known; and `angle-about!`,
the signed angle from one direction to another about an axis, followed across whole turns
from an angle held before as `twist!` follows its own, with the lesser of the sines the
two directions make with the axis. New report `measure-along-axis`.
[The contract](docs/measure.md#batch-15-angles) and [batch 15's record](docs/batch15.md)
have the rest. Nothing that was there changed; the turns an angle is followed across are
now counted in one internal file for `twist!` and `angle-about!` both.

## 0.14.1 — 2026-11-30

The distances, after their review. [The review](docs/review14.md) is kept as written, and
[the answers](docs/batch14a.md) say what each finding changed.

- **`point-line!` and `line-line!` write a foot or a nearest point wherever it is a
  number.** 0.14.0 reported it as not held where it lay across nothing from the line's own
  point and what was between them was past the top of the format.
- **`line-line!` writes the second line's own point bit for bit** where both lines are
  given by one point, a zero's sign included.
- The contract's bounds on feet and nearest points are in a rounding of the number
  itself, and those of `line-line!` in the sine as written. No number written changed for
  that.

## 0.14.0 — 2026-11-30

A new package, `coalton-geometry/measure`, with the distances of space: `distance!`
between two points, `point-line!` and `point-plane!` from a point to a line and to a
plane, each with the foot, and `line-line!` between two lines, with the point of each
nearest the other and a tolerance for lines taken as parallel. Each writes the gradient
where there is one and reports where there is none. A caller in a plane gives third
numbers of zero and gets third numbers of zero. [The contract](docs/measure.md#batch-14-distances)
and [batch 14's record](docs/batch14.md) have the rest. Nothing that was there changed.

## 0.13.1 — 2026-11-30

`twist!`, after its review. [The review](docs/review13.md) is kept as written, and
[the answers](docs/batch13a.md) say what each finding changed.

- **Beside a tie the candidate nearest the angle held is written.** 0.13.0 counted the
  turns by a quotient rounded, and within a rounding of the angle held from a tie wrote
  the farther one, a whole turn off: one case in sixty at an angle held of `10^15`.
- **`cos(σ / 2)` is never written above one.** 0.13.0 wrote `1 + 2^-51` for about one
  rotation in nine that has no swing.
- **At `2^-26` and below, both numbers are written**, with the report
  `rotation-ill-conditioned`. 0.13.0 wrote neither and reported `rotation-no-twist`, which
  is now given only where there is nothing of the rotation about the axis at all, and then
  `cos(σ / 2)` is written as nothing.

## 0.13.0 — 2026-11-30

New call in `coalton-geometry/rotation`: `twist!`, the angle of the part of a rotation
that is about a given axis, followed across whole turns from an angle held before, with
the cosine of half the angle by which the rest of the rotation turns the axis. New reports
`rotation-no-twist` and `rotation-no-axis`. [The contract](docs/rotation.md#batch-13-an-angle-followed-about-an-axis)
and [batch 13's record](docs/batch13.md) have the rest. Nothing that was there changed.

## 0.12.1 — 2026-11-30

The Jacobians, after their review. [The review](docs/review12.md) is kept as written, and
[the answers](docs/batch12a.md) say what each finding changed.

- **`jacobian!`, `jacobian-inverse!` and `matrix!` write a matrix a column after a column**,
  as the conventions say and the sister library does. 0.12.0 wrote a row after a row.
- **`rotation-near-whole-turn` is renamed `rotation-ill-conditioned`**, since it is given at
  every large angle and not only near a whole turn.
- `jacobian!` no longer writes not-a-number for a vector whose length is the smallest
  number there is, and is given for a vector too long for its length to be one number.
  `jacobian-inverse!` is given where its numbers can be held and half the angle over its
  sine cannot.

## 0.12.0 — 2026-11-30

New calls in `coalton-geometry/rotation`: `jacobian!`, the right or the left Jacobian of
the exponential at a rotation vector; `jacobian-inverse!`, its inverse, the derivative of
the logarithm, with the report `rotation-near-whole-turn` where there is none; and
`matrix!`, the matrix of a quaternion, which is the matrix `rotate!` applies and the
Jacobian of composition and of action. New status `RotationBadSide`.
[The contract](docs/rotation.md#batch-12-the-jacobians) and
[batch 12's record](docs/batch12.md) have the rest. Nothing that was there changed.

## 0.11.2 — 2026-11-30

Rotations, after their review. [The review](docs/review11.md) is kept as written, and
[the answers](docs/batch11a.md) say what each finding changed.

- `exp!`, `compose!` and `normalize!` report `rotation-half-turn`, as `log!` did, where the
  scalar part is within the arithmetic's reach of nothing; there the quaternion written may
  be either of the two that are the rotation. **A caller that took report 0 to be the only
  success must now take 2 as well.**
- `normalize!` takes its sign from the scalar part as given. `log!` no longer writes zero
  for a rotation below `3 × 10^-162` radians. `rotate!` turns a vector at the top of the
  format. A scalar part is never written as minus zero.
- The bound of `compose!` is `2^-50 |a| |b|`, twice what was stated, and three bounds have
  a term for numbers too small to be normal.

## 0.11.1 — 2026-11-30

Fixes, after the first consumer's reviews of 0.6.0 to 0.10.0. [The record](docs/fixes1.md)
has each.

- `held-foot!` no longer writes an enclosure that can miss its foot beside a cusp of the
  evolute: where the equation is within its error of zero, a foot is written only where the
  slope is shown over the whole enclosure, and its bound is twice what it was. More points
  there are now unresolved.
- `held-foot!` and `follow-foot!` ask the kinds after the ellipse's own numbers.
- `curvature-radius!` and `tangent!` of the ellipse, the three calls of the parabola, and
  `end-shape!` are right where a number on the way is too small to be normal: an angle whose
  sine is, an axis or a step from the focus that short, a parameter that small, a second
  leg far shorter than the first.
- The tangent of an ellipse is given for a pair too long for its length to be one number,
  and the tangent of a parabola for a focus that far from the vertex or a parameter that far
  out. Each was reported not held, and is a number the format holds.
- Every contract now says what the code did: an answer that gives no numbers has its places
  written as not-a-number.

## 0.11.0 — 2026-11-30

New package `coalton-geometry/rotation`, rotations of space as unit quaternions with the
scalar part first: `exp!` from rotation vectors, `log!` back to them with a half turn
reported, `compose!`, `normalize!`, and `rotate!`, a rotation applied to a vector.
[The contract](docs/rotation.md) and [batch 11's record](docs/batch11.md) have the rest.
Nothing that was there changed.

## 0.10.0 — 2026-11-29

New call `end-shape!` in `coalton-geometry/spline/curve`: for a plane curve clamped at an
end, the direction in which it leaves that end and its signed curvature there, with their
derivatives in the three control points at the end. New type `EndStatus`.
[The contract](docs/spline-curve.md#the-shape-at-a-clamped-end) and
[batch 10's record](docs/batch10.md) have the rest. Nothing that was there changed.

## 0.9.0 — 2026-11-29

New package `coalton-geometry/conic/parabola`, a parabola by its focus and its vertex:
`residual!`, a point's distance from the focus less its distance from the directrix with
its derivatives in the point, the focus and the vertex; and `curvature-radius!` and
`tangent!`, the radius of curvature and the unit tangent at a point of it, each with its
derivatives in the focus, the vertex and the point's parameter.
[The contract](docs/conic-parabola.md) and [batch 9's record](docs/batch9.md) have the
rest. Nothing that was there changed.

## 0.8.0 — 2026-11-29

New calls `curvature-radius!` and `tangent!` in `coalton-geometry/conic/ellipse`: the radius
of curvature of an ellipse at an angle, and its unit tangent there in either sense, each
with its derivatives in the two radii, the angle, the cosine and the sine. New status
`EllipseBadSense`, which only `tangent!` returns.
[The contract](docs/conic-ellipse.md#the-shape-at-an-angle) and
[batch 8's record](docs/batch8.md) have the rest. Nothing that was there changed.

## 0.7.0 — 2026-11-29

New call `foot-derivatives!` in `coalton-geometry/conic/ellipse`: the derivatives of a
foot's angle in the point, the centre, the two radii, the cosine and the sine, eight
numbers with a bound on the error of each, and a report where the point is on the evolute
and the angle has none. [The contract](docs/conic-ellipse.md#the-derivatives-of-a-foots-angle)
and [batch 7's record](docs/batch7.md) have the rest. Nothing that was there changed.

For those who build it: `COALTON_GEOMETRY_TESTS` runs some of the suite's tests alone, and a
roster of planted defects may name the tests that guard it. The complete check is unchanged.

## 0.6.0 — 2026-11-29

Two calls in `coalton-geometry/conic/ellipse` that follow one foot instead of finding all:
`held-foot!`, from an angle, the foot of a given kind on that angle's stretch, or the fold
where the stretch ends; and `follow-foot!`, along a straight segment from one ellipse and
point to another, the same foot at the end where it is shown to persist at every state on
the way. Angles are not brought into one turn. New status `EllipseBadKind`.
[The contract](docs/conic-ellipse.md#a-foot-followed-from-where-it-was) and
[batch 6's record](docs/batch6.md) have the rest. `feet!` is unchanged.

## 0.5.0 — 2026-11-29

New package `coalton-geometry/conic/ellipse`: `make-feet-search`, with a depth and a budget,
and `feet!` give, for a
batch of points, every foot of each on an ellipse, each with its angle, a bound on the
angle's error, its position and its distance, the nearest and the farthest marked, and a
report where two are tied or where, near the ellipse's evolute, the feet cannot be counted.
[Its contract](docs/conic-ellipse.md) has what is promised and the derivation, and
[batch 5's record](docs/batch5.md) the measurements.

## 0.4.0 — 2026-11-29

New call `differentiate!` in `coalton-geometry/spline/nearest`: for the parameter of a
point's foot, its derivatives with respect to the point and to the control points of its
span, a bound on the error of each, and a report where there is none (an end of the domain,
a knot where the curve's second derivative has two values, a point at or beyond the centre
of curvature). [Its contract](docs/spline-nearest.md#derivatives-of-the-foot-asked-for-apart)
has the derivation and [batch 4's record](docs/batch4.md) the measurements. Nothing that
was there changed.

`public-packages.sexp` lists the library's public packages as data, and a check holds it to
the sources.

## 0.3.1 — 2026-11-23

`nearest!` no longer certifies a wrong endpoint or hides an exact tie when a residual
or squared distance overflows. A clamped endpoint also has a tighter sign test. An end
whose residual is zero to within its bound is still reported `start` or `end`, as before;
the contract now says what such a report means and how the residual and its bound tell it
from an end the distance strictly rises from. Poor hints no longer displace the unhinted
search's starting bounds. Span bounds are not built for empty or zero-budget batches.
The basis and curve evaluators retry overflowing derivative intermediates with a
separate exponent instead of refusing merely because an intermediate did not fit.
The public signatures and the refusal/write guarantees are unchanged.
[Batch 3a's record](docs/batch3a.md) has each finding and what was measured.

## 0.3.0 — 2026-11-23

New package `coalton-geometry/spline/nearest`: `make-search` and `nearest!` give, for a
batch of points, the parameter of a B-spline curve nearest to each, shown to be the nearest
of the whole curve, with a report of an end of the domain, of a second answer within a
tolerance, or of an answer that could not be shown; and the distance, the residual with a
bound, and the speed. [Its contract](docs/spline-nearest.md) has what is promised and the
derivation of every bound. The basis and curve modules are unchanged.
[Batch 3's record](docs/batch3.md) has the measurements.

## 0.2.0 — 2026-11-23

New package `coalton-geometry/spline/curve`: `evaluate!` and `evaluate-batch!` give a point
of a B-spline curve in any dimension and its derivatives with respect to the parameter,
and the basis rows that are its derivatives with respect to the control points, with the
refusals and the error bound of [its contract](docs/spline-curve.md). The basis module is
unchanged. [Batch 2's record](docs/batch2.md) has the measurements.

## 0.1.0 — 2026-11-23

The first module. New package `coalton-geometry/spline/basis`: `make-basis`, `evaluate!`
and `evaluate-batch!` give the B-spline basis functions that are not zero at a parameter
and their derivatives, into caller-owned arrays, with the refusals and the error bound of
[its contract](docs/spline-basis.md). [Batch 1's record](docs/batch1.md) has the
measurements.

## 0.0.1 — 2026-11-22

The repository is reserved and its groundwork laid: the system definition with no
component, the pinned toolchain and its check runner, the aliasing and scale-sweep rosters
with no member, a measurement of how a point can be stored, and the decisions open before
a first module. Nothing can be called.
