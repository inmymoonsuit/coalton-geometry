# coalton-geometry

An independent geometry library written in
[Coalton](https://github.com/coalton-lang/coalton), for 64-bit SBCL, in double precision.
It offers B-spline basis functions and their derivatives to any order; the curves that are
their combinations, in any dimension, with their derivatives; and the parameter of a curve
nearest to a point, shown to be the nearest of the whole curve and reported as a tie where
the curve offers two. Each answer comes with an error bound derived before the code was
written, and every answer is tested against that bound in exact arithmetic.

The library takes knots, control points and points in arrays the caller owns, and writes
values, parameters and reports into arrays the caller owns. Tolerances, units and
conventions belong to the caller: nothing here chooses one. No application code is loaded
or required.

**Status: eight modules built**: three on splines, the last with the derivatives of its
answer, the feet of a point on an ellipse and the ellipse's shape at an angle, a parabola
by its focus and its vertex, rotations of space, measures of space, and nearest points on
a sphere, a cylinder, a cone and a circle. [The batch plan](docs/plan.md) has what is
built and [the roadmap](ROADMAP.md) what follows.

| Package | What it gives | Contract |
| --- | --- | --- |
| `coalton-geometry/spline/basis` | The basis functions of a knot vector that are not zero at a parameter, and their derivatives to any order, into caller-owned arrays | [docs/spline-basis.md](docs/spline-basis.md) |
| `coalton-geometry/spline/curve` | A point of a curve in any dimension and its derivatives with respect to the parameter, with the basis rows that are its derivatives with respect to the control points; and, for a plane curve clamped at an end, the direction in which it leaves that end and its signed curvature there, with their derivatives | [docs/spline-curve.md](docs/spline-curve.md) |
| `coalton-geometry/spline/nearest` | For a batch of points, the parameter of the curve nearest to each, shown to be the nearest of the whole curve, with a report of an end, a tie or an answer that could not be shown | [docs/spline-nearest.md](docs/spline-nearest.md) |
| `coalton-geometry/conic/ellipse` | For a batch of points, every foot of each on an ellipse: its angle with a bound on its error, its position and its distance, the nearest and the farthest marked, and a report of a tie or of feet that cannot be counted; and one foot followed from where it was, from an angle or along a segment of states; the derivatives of a foot's angle; and the radius of curvature and the unit tangent at an angle, with their derivatives | [docs/conic-ellipse.md](docs/conic-ellipse.md) |
| `coalton-geometry/conic/parabola` | For a parabola given by its focus and its vertex: a point's distance from the focus less its distance from the directrix, with its derivatives in the point, the focus and the vertex; and the radius of curvature and the unit tangent at a point of it, with their derivatives | [docs/conic-parabola.md](docs/conic-parabola.md) |
| `coalton-geometry/rotation` | Rotations of space as unit quaternions: the exponential from a rotation vector and the logarithm back, composition, a quaternion brought to length one, a rotation applied to a vector, the right and left Jacobians of the exponential and of the logarithm, the matrix of a rotation, and the angle of a rotation about an axis followed across whole turns, each for a batch with a report for each | [docs/rotation.md](docs/rotation.md) |
| `coalton-geometry/measure` | The distances of space: between two points, from a point to a line and to a plane with the foot, and between two lines with the point of each nearest the other; and the angles between two directions and from one to another about an axis, signed and followed across whole turns; each for a batch, with the gradient where there is one and a report where there is none | [docs/measure.md](docs/measure.md) |
| `coalton-geometry/surface` | The nearest point of a sphere, a cylinder, a cone and a circle of space to a point, with the signed distance and the unit normal there, and a report where there is no single answer: a centre, an axis, an apex | [docs/surface.md](docs/surface.md) |

It is the sister of [coalton-linalg](https://github.com/inmymoonsuit/coalton-linalg),
numerical linear algebra in Coalton, and is built to the same rules: contracts written
with each interface, refusals by name, storage owned by handles, nothing allocated in a
warmed call unless it is measured and said, and every claim tested against an independent
reference.

## What it is, and is not

- **It is** the geometry a numerical solver written in Coalton needs beside its linear
  algebra: points, directions and curves of the plane and of space, the quantities
  measured on them, and the predicates that decide which side, which order, how far.
- **It is not a modelling kernel.** No solids, no boolean operations, no topology.
- **It holds no application's policy.** No tolerance is chosen here, no unit, no constraint
  and no convention of a drawing. A caller that needs a tolerance passes it,
  and a call that cannot answer without one says so.
- **It may depend on coalton-linalg, never the reverse.**

## What is here

| Path | Purpose |
| --- | --- |
| `coalton-geometry.asd` | The library system and its test system |
| `src/` | The modules, one package a file |
| `tests/spline-basis.lisp`, `tests/spline-basis-callers.ct` | The basis module against its contract: an exact reference, every refusal, batches, allocation |
| `tests/spline-curve.lisp`, `tests/spline-curve-callers.ct` | The curve module against its contract, the same way |
| `tests/spline-curve-end.lisp` | The shape at a clamped end, held to rational intervals and to the curve's own derivatives there |
| `tests/spline-nearest.lisp`, `tests/spline-nearest-callers.ct`, `tests/spline-nearest-reference.lisp` | The search against its promises, with an exact reference that isolates the roots of a polynomial in rationals |
| `tests/representation-subject.ct`, `tests/representation-callers.ct`, `tests/representation.lisp` | How a point can be stored, measured on the pinned compiler; [the design notes](docs/design.md) rest on it |
| `tests/spline-foot-derivatives.lisp` | The derivatives of a foot against exact arithmetic and against the feet of nearby points |
| `tests/conic-ellipse-derivatives.lisp` | The derivatives of a foot's angle, held to rational intervals and to the feet of moved ellipses and points |
| `tests/conic-ellipse-shape.lisp` | The radius of curvature and the unit tangent, held to rational intervals, and their derivatives to exact differences |
| `tests/conic-ellipse-held.lisp` | A foot followed, held to the equation in rational intervals and to the feet the first call finds |
| `tests/conic-ellipse.lisp`, `tests/conic-ellipse-callers.ct` | The feet on an ellipse against an exact count of them and against the foot equation in rational intervals |
| `tests/conic-parabola.lisp`, `tests/conic-parabola-callers.ct` | The parabola against its contract: each number held to rational intervals, the derivatives to exact differences |
| `tests/rotation.lisp`, `tests/rotation-callers.ct` | Rotations against their contract: the exponential held to rational intervals, the logarithm to the exponential, the rest to rational arithmetic |
| `tests/rotation-jacobians.lisp` | The Jacobians held to rational intervals, and to the exponential of a vector moved a little, in exact arithmetic |
| `tests/measure-callers.ct`, `tests/measure.lisp`, `tests/measure-angles.lisp` | The distances and the angles held to exact arithmetic, each gradient to what its measure moves by, a family in the plane, and an angle followed through ten turns each way |
| `tests/surface-callers.ct`, `tests/surface.lisp`, `tests/surface-sizes.lisp` | The nearest points held to exact arithmetic: the general position and the plane, every report at a place known by hand, and every number to its bound from the smallest number there is to the top of the format |
| `tests/rotation-twist.lisp` | The angle about an axis held to rational intervals and an interval of pi, to a swing after a twist of a known angle, and to a hinge followed through ten turns each way |
| `tests/aliasing.lisp`, `tests/scale-sweep.lisp` | The two [rosters](docs/rosters.md), which every exported call answers |
| `public-packages.sexp`, `tests/packages.lisp` | The library's public packages as data, for a consumer's own checks to read, and the check that holds the list to the sources |
| `scripts/`, `tools/`, `toolchain.lock.json` | The check runner, the pinned toolchain it verifies, and the runner for planted defects |
| `tests/plants/` | Rosters of planted defects, one for each batch |
| `CONTEXT.md` | [The library's mathematical conventions and terms](CONTEXT.md) |
| `docs/` | [Design decisions](docs/design.md), [batch plan](docs/plan.md), [developing a module](docs/development.md), [provenance](docs/provenance.md), [reference texts](docs/references.md), [rosters](docs/rosters.md), the records of [the groundwork](docs/batch0.md), [batch 1](docs/batch1.md), [batch 2](docs/batch2.md) and [batch 3](docs/batch3.md), [toolchain](docs/toolchain.md), [setup](docs/setup.md) |

## Checking it

With the pinned dependencies installed and `config.local.psd1` pointing at them
([setup](docs/setup.md)):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\check.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\check.ps1 -Safety 0
```

Run them one after the other. Each verifies the installed toolchain against the lock,
builds the library and its tests afresh, fails on any compiler warning, runs the tests
with the finalizer paused so that allocation can be counted, and verifies the systems that
were actually loaded.

## Licence

[MIT](LICENSE). The algorithms are written from published descriptions and never from
another implementation's code; [provenance](docs/provenance.md) has the rule and the
register.
