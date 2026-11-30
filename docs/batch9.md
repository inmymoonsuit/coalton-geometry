# Batch 9: a parabola by its focus and its vertex

State: completed 2026-11-29; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It waits for the first consumer's
review.

The sixth of the seven things the consumer asked for, which it numbers G6.

## What was built

A new package, `coalton-geometry/conic/parabola`, to [its contract](conic-parabola.md),
with three calls: `residual!`, a point's distance from the focus less its distance from
the directrix, with its derivatives in the point, the focus and the vertex;
`curvature-radius!` and `tangent!`, the radius of curvature and the unit tangent at a point
of the parabola named by its place across the axis, each with its derivatives in the
focus, the vertex and that parameter.

The length of a pair of numbers that neither overflows nor underflows, written for the
ellipse in batch 8, is the one this module uses.

## Where the method was read

Nowhere. The focus and directrix property is the definition; the rest is derived in the
contract.

## What was measured

### Against exact arithmetic

Each number given is compared with its formula in rational intervals, each square root
enclosed to a part in 2^200.

| | |
| --- | --- |
| Parabolas | 8: the one of `y = x² / 4`; axes in four directions; a focus a millionth of its coordinates from the vertex; `f` of 10^-40 and of 10^60; a parabola 10^6 from the origin |
| Points of each | 16: eight of the parabola itself to the rounding of their coordinates, the focus, the vertex, and six about them |
| Parameters of each | 8, from none to a million times `f` |
| Numbers given | 257 sets, seven of a residual, six of a radius or twelve of a tangent, each number within the bound the contract gives for it |
| At the focus | 9, the residual within its bound and no derivative |
| Not held | 5, all among the known cases below |
| The worst error | 0.084 of its bound |

### The formulas themselves

Each formula of a derivative is held to what it is the derivative of, in the same exact
arithmetic: for four parabolas, at four points and four parameters, each number is moved by
2^-40 each way, and the residual, the radius and each number of the tangent move by their
derivatives times that, to a part in 10^9. 336 differences.

### Answers known in advance

`y = x² / 4`, with its focus at (0, 1): (2, 1) is on it, with the derivative (1, -1) in
the point; (0, 5) is two inside; (0, -1/2) is one outside; the vertex is on it. At the
focus the residual is `-2f` and no derivative is written. At the vertex the radius of
curvature is `2f`, and where the parameter is `2f` it is `2^(3/2)` times that; the tangent
at the vertex is across the axis and turns with the parameter at `-1 / 2f`. A point and a
parabola at opposite ends of the format, a parameter 10^400 times `f`, and a focus too far
from the vertex for the distance to be held, where every number of a tangent would be
finite and none right: none is given.

### Refusals, a batch and its places, allocation

Every size; a number of the parabola, a coordinate or a parameter that is not finite; a
focus that is the vertex, also with zeros of two signs; a sense of 0, 2, 1/2, the double
below -1, and one that is not finite; nothing asked, which is a call with nothing to do.
A batch of four is its four, bit for bit, the focus among the points; the other sense is
every number of the tangent with its sign changed. Through loops compiled in another file
and package, at both safety policies: 0 bytes a call, each of the three.

### The scale sweep

| Entry | Across the sweep |
| --- | --- |
| The residual, every coordinate scaled | exact from 2^-1020 to 2^1020 |
| The radius of curvature, every coordinate scaled | exact from 2^-1020 to 2^1020 |
| The unit tangent, every coordinate scaled | exact from 2^-1020 to 2^1000; at 2^1020 a derivative is itself too small to be a normal number |

### The aliasing roster

All three are members. Two points are four numbers, as a parabola is, and so are four
parameters; a parameter and its sense may be one array. None of these is written: the
same. No output can have the length of an input.

## What the planted defects showed

`tests/plants/batch9.py`: 26 planted, 26 caught on the first run, none invalid, and the
restored source passes. Each ran against this batch's tests and the two rosters alone, 13
seconds a run.

## Limits

- **No timing was taken.**
- **The residual is not a distance to the parabola.** It is the difference the definition
  names, which is zero on the parabola and whose derivatives a solver can use.
- **No bound is written beside a number.** The bounds are in the contract, in terms a
  caller has.
- **A point that is the focus to the last bit is the only one reported there.** A point a
  rounding away has derivatives, which turn about quickly as it moves.
