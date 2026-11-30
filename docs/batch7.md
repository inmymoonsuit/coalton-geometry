# Batch 7: the derivatives of a foot's angle on an ellipse

State: completed 2026-11-29; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It waits for the first consumer's
review.

The fourth of the seven things the consumer asked for, which it numbers G4.

## What was built

`foot-derivatives!`, in package `coalton-geometry/conic/ellipse`, to
[its section of the contract](conic-ellipse.md#the-derivatives-of-a-foots-angle): for a
batch of points and the angle of a foot of each, the derivative of that angle in the
point's two coordinates, the centre's two, the two radii, the cosine and the sine, a bound
on the error of each, and a report where the point is on the evolute and there is none.

## Where the method was read

Nowhere. The formulas are the implicit function theorem applied to the foot equation, and
the bound is derived in the contract from the bounds the feet already had.

## What was measured

### Against exact arithmetic

Each derivative given is compared with the same formula in rational intervals, with the
sine and cosine of the angle summed from their series and every other number exact.

| | |
| --- | --- |
| Ellipses | 36 in the family, radii in either order, a circle and a near circle, ratios to 40 and to 7000, three rotations, about the origin and 10^4 from it |
| Feet differentiated | 511, every foot `feet!` finds of four points of each ellipse, and the known cases |
| Given | 507, eight derivatives each, each within the bound written for it |
| Not shown | 3, at and beside a cusp of the evolute; and 1 not held, radii too large |
| The worst error | 0.033 of its bound |

### The formulas themselves

An exact evaluation of a wrong formula would pass that. So each formula is held to what it
is the derivative of: for three ellipses and every foot of a point of each, each of the
eight numbers is moved by 2^-22, the foot is followed from where it was, and its angle
moves by the derivative times that, to a part in a thousand. 64 numbers moved.

### Answers known in advance

A circle of radius 2 from (3, 4): the angle is the point's own direction, its derivatives
in the point are (-4, 3) / 25, those in the centre are the same with the sign changed, and
those in the two radii are equal and opposite. A cusp of the evolute at the angle of the
three feet that are one there, and beside it at two angles where the slope as computed is
not zero and is within its error of zero: not shown. Feet just inside the evolute, where
the slope's own error is most of the error of a derivative. A cosine and a sine of no one
angle. Radii too large to hold. A long flat ellipse seen
from far along its short axis, where the rounding of the point turned back is most of the
error of the derivatives in the radii.

### Refusals, a batch and its points, allocation

Every size; a point, an angle or a number of the ellipse that is not finite; a radius of
zero; a rotation of no direction; no point at all; the derivatives written over their own
bounds. A batch of four points is its points, bit for bit. Through a loop compiled in
another file and package, at both safety policies: 0 bytes a call.

### The scale sweep

| Entry | Across the sweep |
| --- | --- |
| The radii and the points scaled | exact from 2^-400 to 2^400, a few last places off to 2^-512; beyond, limits, as the feet themselves have |

### The aliasing roster

`foot-derivatives!` is a member. The eight derivatives of one point and their eight bounds
have one length and both are written: refused.

## What the planted defects showed

`tests/plants/batch7.py`: 14 planted, 14 caught, none invalid, and the restored source
passes.

**The first run caught 10.** The four it missed were each a fixture that was not there:

| Planted | What was missing |
| --- | --- |
| The derivative in the first radius without the pair's length | Every fixture's pair was a cosine and a sine of one angle, of length one. Two pairs of other lengths were added |
| Derivatives given where the slope is within its error of zero | The one cusp fixture had a slope of exactly zero, which both tests refuse. Two angles beside the cusp were added, where the slope as computed is about 10^-14 and its error 10^-13. The first two chosen were so near the cusp that the slope still came out zero, and the plant was missed a second time |
| A bound with nothing for the error of the slope | Nowhere was the slope small beside its error. Feet just inside the evolute were added |
| The bounds in the radii with nothing for the rounding of the point turned back | That rounding is most of the error only for a flat ellipse seen from far off. More points of that kind were added |

**The runner changed with this batch.** A roster now names the tests that guard its plants,
and each plant is run against those alone, after one run of the unplanted source to learn
which pass marks they print: this roster's 14 took four minutes, where the whole suite a
plant took most of an hour. The complete check, at both safety policies, is run once on the
final tree. [The guide](development.md#the-commands) has the commands. The first such run
refused to start: a fixture just added gave one point two angles, and the unplanted source
did not pass its own tests.

## Limits

- **No timing was taken.**
- **The derivatives are of the root of the equation at the angle given.** The distance of
  that angle from the foot is not in the bound; the contract says so.
- **The derivative in the rotation as an angle is the caller's**, from the two in the
  cosine and the sine.
- **Beside the evolute the bounds are wide**, since the slope they are divided by is small.
  They are true bounds.
