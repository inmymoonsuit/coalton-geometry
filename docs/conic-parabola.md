# A parabola by its focus and its vertex

**State: built in batch 9, 2026-11-29.** [Batch 9's record](batch9.md) has what was
measured. The three calls are what the first consumer asked for,
[at the end](#settled-with-the-first-consumer); the code waits for its review.

Package `coalton-geometry/conic/parabola`, in [`src/conic/parabola.ct`](../src/conic/parabola.ct).

## What it is for

Three questions about one parabola: how far a point is from being on it, with the
derivatives a solver needs to put it there; and, at a point of it, its radius of curvature
and its unit tangent, with theirs. None of the three searches for anything: each is a
formula, evaluated for a batch. The feet of a point on a parabola are not here.

## A parabola, a parameter

A parabola is four doubles in an array: its focus `F`, then its vertex `V`. The two must
differ. Write

    w  =  F - V        f  =  |w|        u  =  w / f        n  =  (-u_y, u_x)

so that `u` is the unit vector along the axis, from the vertex toward the focus, and `n` is
`u` a quarter turn on. The directrix is the line across the axis at `f` behind the vertex.

A point of the parabola is named by its **parameter** `U`, its place across the axis:

    P(U)  =  V  +  (U² / 4f) u  +  U n

`U` is a length, zero at the vertex, and every real `U` is a point.

## How far a point is from it

`residual!(parabola, points, out, reports) -> ParabolaStatus`

`out` is seven doubles a point: the **residual** of the point `X`, then its derivatives in
`X`'s two coordinates, in `F`'s two and in `V`'s two.

    r(X)  =  |X - F|  -  ( (X - V) · u  +  f )

the distance from the focus less the distance from the directrix. It is zero on the
parabola, above zero outside it and below zero inside, where the focus is. It is not the
distance from `X` to the parabola. With `d̂ = (X - F) / |X - F|` and
`e = (X - V) · n / f`, the point's place across the axis in units of `f`:

    ∂r/∂X  =  d̂ - u
    ∂r/∂F  =  -d̂ - u - e n
    ∂r/∂V  =  2 u + e n

The three sum to nothing, since moving all three points together moves nothing. `reports`
is one number a point:

| | | |
| --- | --- | --- |
| 0 | `residual-given` | The seven numbers are written |
| 1 | `residual-at-focus` | The point is the focus, bit for bit, where the distance to it has no derivative. The residual is written, `-2f`; the six derivatives are not numbers |
| 2 | `residual-not-held` | A difference of coordinates, the residual or a derivative is too large to hold. The seven places are written as not numbers |

## The shape at a parameter

Write `τ = U / 2f` and `h = √(1 + τ²)`. The velocity of `P` with `U` is `τ u + n`, of
length `h`.

### The radius of curvature

`curvature-radius!(parabola, parameters, out, reports) -> ParabolaStatus`

`out` is six doubles a parameter: the radius of curvature `ρ` at `P(U)`, then its
derivatives in `F`'s two coordinates, in `V`'s two and in `U`.

    ρ      =  2 f h³
    ∂ρ/∂F  =  2 h (1 - 2 τ²) u        ∂ρ/∂V  =  -∂ρ/∂F
    ∂ρ/∂U  =  3 τ h

The radius depends on the focus and the vertex only through `f`, so its derivative in each
is along the axis. It is a radius, above zero: the parabola curves toward its focus, the
right of [its tangent](#the-unit-tangent) in the sense `U` grows. `reports`: 0,
`curvature-given`; 1, `curvature-not-held`, a number too large to hold, and the six places
written as not numbers.

### The unit tangent

`tangent!(parabola, parameters, senses, out, reports) -> ParabolaStatus`

`senses` is one double a parameter, `1` or `-1`: the tangent in the sense in which `U`
grows, or the other. Anything else is `ParabolaBadSense`. `out` is twelve doubles a
parameter: the unit tangent `ŵ`, two numbers, then its derivative in `F_x`, `F_y`, `V_x`,
`V_y` and `U`, two numbers each.

    ŵ  =  sense × (τ u + n) / h

A unit vector can only turn, so each derivative is `(-ŵ_y, ŵ_x)` times the **rate** at
which `ŵ` turns with that number:

    with F:   ( n + (τ / h²) u ) / f,  its two numbers        with V:  the same, with the sign changed
    with U:  -1 / (2 f h²)

The first is the axis turning as the focus moves across it, `n / f`, and `τ` falling as
the focus moves away along it. `reports`: 0, `tangent-given`; 1, `tangent-not-held`, a
rate too large to hold, and the twelve places written as not numbers. A tangent needs
only the axis's direction and how large `1 / f` is, so it is given for a focus and a
vertex too far apart for `f` itself to be one number, and for a parameter too far out for
the radius of curvature to be.

## What is promised

Every number given is within its bound, and a number is refused only where it, or a
difference of two coordinates on the way to it, cannot be held:

| | Within |
| --- | --- |
| The residual | `2^-48 (|X - F| + |X - V| + f)` |
| Its derivatives in `X` | `2^-48` |
| Its derivatives in `F` and in `V` | `2^-48 (1 + |X - V| / f)` |
| `ρ`, and its derivative in `U` | `2^-47` of itself |
| The derivatives of `ρ` in `F` and in `V` | `2^-46 ρ / f` |
| Each number of `ŵ` | `2^-47` |
| Each number of a derivative of `ŵ` in `F` or in `V` | `2^-46 / f` |
| Each number of the derivative of `ŵ` in `U` | `2^-46` of the rate |

and `2^-1060` besides, for a number that small. There is no limit on the sizes of the
numbers but the format's own.

**Why.** No number is squared before it is scaled, and **no length is rounded before
something is divided by it**. A unit vector is made from its vector's two numbers brought
to a size near one, which is exact, and never by dividing by the vector's length; and the
length is kept as a fraction and a power of two, so `f`, `|X - F|` and `h` are never one
number on the way to another. That matters where one of them is too small to be a normal
number: such a length has only a few places, and *as built first* the unit vector along
an axis of `(3, 7)` of the smallest numbers there are was wrong by fifteen parts in a
hundred, which the first consumer's review found. The parameter is taken apart before it
is halved, for the same reason. A difference of two doubles is within `2^-53` of exact
relatively. The residual is a difference of two distances that are equal on the
parabola: its error is of the size of the distances, not of the residual, which is what the
first bound says. The derivatives are sums of unit vectors and of `e`, each term of fewer
than sixteen roundings; `1 - 2 τ²` is a difference of terms no larger than `2 h²`, which
is the bound on the derivatives of `ρ` in the focus.

No sine or cosine is taken, so nothing is assumed of the platform but its arithmetic and
its square root.

## Outcomes

| Status | When |
| --- | --- |
| `ParabolaSuccess` | Every point or parameter has its numbers or its report |
| `ParabolaBadSize` | The parabola is not four numbers, the points are not pairs, or an output or the senses are not of the length they need |
| `ParabolaNonFinite` | A number of the parabola, a coordinate or a parameter is not finite |
| `ParabolaNoAxis` | The focus is the vertex |
| `ParabolaBadSense` | A sense is neither `1` nor `-1` |

Every status but the first writes nothing. No output of any of the three can have the
length of one of its inputs, so no output can be an input, and there is no error for it.
Nothing is allocated.

## What it does not do

- **It does not find the feet of a point**, nor its distance from the parabola.
- **It does not take a parabola in any other form**: not a quadratic, and not a focus and a
  directrix.

## Cost

Not measured.

## Where the method is read

Nowhere. The focus and directrix property is the definition; the derivatives are taken
from it, and the radius of curvature from the parametric form above.

## Settled with the first consumer

1. **The residual is the difference of the two distances**, signed, with `f` and `u` from
   the focus and the vertex; the point at the focus is reported and the focus at the vertex
   refused.
2. **The tangent is `(U / 2f) u + n`, normalised**, and the radius `2 f (1 + (U / 2f)²)^(3/2)`.
3. **Added here**: the derivatives in the focus and the vertex as well as in the parameter,
   and a sense for the tangent, as for [the ellipse](conic-ellipse.md#the-shape-at-an-angle).
