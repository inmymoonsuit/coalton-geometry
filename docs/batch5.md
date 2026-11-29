# Batch 5: the feet of a point on an ellipse

State: completed 2026-11-29; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It waits for the first consumer's
review.

The second of the seven things the consumer asked for, which it numbers G2.

## What was built

Package `coalton-geometry/conic/ellipse`, in [`src/conic/ellipse.ct`](../src/conic/ellipse.ct),
to [its contract](conic-ellipse.md): `make-feet-search`, the workspaces with the depth and
the budget of a search, and `feet!`, which for a batch of points writes every foot of each
on an ellipse, each with its angle, a bound on the angle's error, its position and its
distance, marks the nearest and the farthest, and reports a tie or an arc on which the
feet could not be counted.

The ellipse's rotation is given as a cosine and a sine and taken as given, as the consumer
asked: the first build took an angle and was changed before it was committed.

## Where the method was read

[The register](provenance.md#the-register) has three entries: how many feet there are, by
the evolute; the foot equation in the angle; and what breaks the routes not taken. The
search itself is derived in the contract.

## What was measured

### Against the exact reference

The reference shares nothing with the module. It counts the feet as the real roots of a
quartic in the tangent of half the angle, by a Sturm chain in rationals, in two charts that
between them hold every angle once; it takes the distance of each from the cosine and sine
that a root gives as rationals; and it holds each foot written by the sign of the foot
equation inside the enclosure written for it, in rational intervals with the sine and
cosine of the angle summed from their series.

| | |
| --- | --- |
| Ellipses | 56 in the family, with radii in either order, a circle, a near circle, and ratios of the radii to 10^6; four rotations each; about the origin and 10^6 from it. Each is searched twice: with all the work it needs, and with little |
| Points | 1,466 |
| Feet written | 3,492, each shown to have a root of its kind inside its enclosure |
| Points with every foot written and counted right | 1,054, of which 5 with a tie reported |
| Points with an arc unresolved | 412, nearly all of them searches allowed little work |
| The widest enclosure of an angle | 7.8 × 10^-7, beside the evolute; away from it about 10^-14 |

For each point the test checks that the feet written are no more than there are, and as
many where nothing is unresolved; that each has a root of its kind inside its enclosure;
that they are in increasing order and, where all are written, alternate in kind; that the
position and distance written are those of the angle written; **that a foot marked nearest
is at the least distance of all the feet there are, written or not**, and the same for the
farthest; that a tie reported is one; and that where none is reported the others of the
kind are farther or nearer by more than the tie.

### The assumption about the platform

The contract assumes a sine and a cosine within one unit in the last place. Measured at
ten angles against the series summed in rationals: **0.42 of a unit at the worst.**

### Answers known in advance

Radii 5 and 2: two feet from outside, four from inside the evolute. The centre: four feet,
both pairs tied. A point of the long axis outside: the two ends of the axis, at distances 4
and 14. A cusp of the evolute and a point beside it: an arc unresolved, the farthest marked
and the nearest not. A circle: two feet, and from its centre every angle. A point of the
ellipse itself: its own nearest foot, at distance zero. A tie wide enough to take in the
second least foot, and one that is not. **A cosine and a sine of no one angle**, four pairs:
the feet are those of the ellipse those numbers give, exactly. A long flat ellipse seen
from far along its short axis, where the rounding of the point is most of the equation's
error. Forty-two points on the evolute and to each side of it. Searches of eight small
depths and budgets, and a grid of 225 points at depths 0, 1 and 2. Radii too large to hold.

### Refusals, a batch and its points, allocation

Every size; each tolerance below zero, not a number or without bound; each number of the
ellipse and a point that is not finite; a radius of zero or below; a rotation of no
direction; the order in which they are asked; no point at all; the feet written over the
points. A batch of six points is its points, bit for bit. Through a loop compiled in
another file and package, at both safety policies: 0 bytes a call.

### The scale sweep

| Entry | Across the sweep |
| --- | --- |
| The radii and the points scaled | exact from 2^-400 to 2^400, and to a few last places at 2^-510. From 2^510 the foot equation, a product of two lengths, cannot be held; below 2^-510 the number added for underflow is most of its error, and an angle is enclosed loosely or not at all. Both are limits |

### The aliasing roster

`feet!` is a member. The feet are twenty doubles a point and the points two, so the two
have one length only when there is no point; then they can be one array, and it is refused.

## What the planted defects showed

Twenty-one edits to the module's source, each applied alone and each caught:
`python tools/plants.py tests/plants/batch5.py`.

| Planted | Noticed first by |
| --- | --- |
| The foot equation with a sine where its last term has a cosine | the known answers |
| The derivative of the foot equation with a sign lost | the known answers |
| An arc shown to hold no foot with nothing for how the equation bends | the known answers |
| The least slope of a block taken to be the slope at a middle | the scale sweep |
| A least foot called a greatest and a greatest a least | the known answers |
| The point turned into the ellipse's frame the wrong way | the known answers |
| An angle past a half turn returned as it is | the known answers |
| The farthest of the least feet marked the nearest | the known answers |
| The tie left out of the test for a second foot as near | the known answers |
| The nearest marked whatever an unresolved arc may hold | the known answers |
| A radius of zero accepted | the refusals |
| Marks accepted when they are too long | the refusals |
| The feet allowed to be the array of points | the refusals |
| Only the first coordinate of the points looked at for a number that is not finite | the refusals |
| A foot's position turned the wrong way | the known answers |
| The distance formed with a cosine in its second coordinate | the known answers |
| The sine left out of the length of the pair | the known answers |
| A rotation of no direction accepted | the refusals |
| The error of the equation with nothing for the rounding of the point | the known answers |
| The feet written in decreasing order of the angle | the known answers |
| The sign of the equation after an unresolved arc taken from the arc before it | the known answers |

**The first run of this roster missed two of twenty-one, and finding out why changed the
tests three times and the interface once.**

- *The error of the equation with nothing for the rounding of the point* was missed because
  that term is small beside the others unless the point, turned back by the pair, is a
  small difference of large products, and the ellipse is long across it. The flat ellipse
  seen from far along its short axis was added, and it is caught.
- *The sign after an unresolved arc taken from the arc before it* was missed because no
  search in the tests ran out of work, so that an unresolved arc held one foot only at a
  cusp. **A search could not be given less work**: its depth and budget were constants.
  They are now given when a search is made, as the spline search's are. Searches of small
  depth and budget were added; then every ellipse of the family a second time with little
  work; then a grid of 225 points at three small depths, where it is caught.
- **The points on the evolute, added for that plant, failed on the source as it was, and
  the fault was the test's.** It asked that the equation change sign from one end of a
  foot's enclosure to the other. Beside the evolute an enclosure reaches past the next
  foot, and the sign at its far end is that foot's. The contract promises a root of the
  kind inside the enclosure, and the test now asks for that.
- **The marks were held only to the feet written.** A foot marked nearest was compared with
  the other feet the module wrote, which says nothing where one was left out. The reference
  now gives the distance of every foot there is, and a foot marked nearest or farthest is
  held to those.

## Limits

- **No timing was taken.**
- **One assumption about the platform**, as above: it is measured, not proved.
- **Near the evolute an enclosure is wide**, to 10^-6 in these tests, because the equation's
  slope there is small. It is a true enclosure. The feet there are the ones a solver should
  not lean on, and the bound says so.
- **No hint is taken and nothing is differentiated**: the next two batches.
- **Not tested**: radii in a ratio above 10^6, and centres farther than 10^6 from the origin.
