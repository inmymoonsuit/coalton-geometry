# Batch 6: one foot of an ellipse, followed from where it was

State: completed 2026-11-29; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It waits for the first consumer's
review.

The third of the seven things the consumer asked for, which it numbers G3.

## What was built

Two calls in package `coalton-geometry/conic/ellipse`, to
[their section of the contract](conic-ellipse.md#a-foot-followed-from-where-it-was), on the
search handle `feet!` uses:

- `held-foot!`: from an angle, the foot of a given kind on that angle's stretch, or the
  fold where the stretch ends, or neither shown.
- `follow-foot!`: along a straight segment from one ellipse and point to another, the same
  foot at the end where a foot of the kind is shown to persist at every state on the way.

Angles are not brought into one turn. `feet!` was not changed in what it does; three pieces
of it were lifted out so that all three calls use them, and its twenty-one planted defects
were run again on the source as changed.

## Where the method was read

Nowhere. The consumer described the behaviour it needs in words, and agreed the two designs
before they were built; its own implementation was not read. The walk, the enclosure of a
fold, and the stretches of a segment are derived in the contract.

## What was measured

### From one state

Each answer is held in rational intervals: a foot by a root of its kind inside its
enclosure; an end of a stretch by the slope of the equation passing through zero inside its
own; an end at the angle given by the slope having the other sign there; and both by the
slope keeping its sign and the equation its own at nine places from the angle given to the
answer. Position and distance are held to the angle written.

| | |
| --- | --- |
| Ellipses | 36 in the family, radii in either order, a circle and a near circle, ratios to 40 and to 7000, three rotations, about the origin and 10^4 from it |
| Answers | 973 |
| Feet | 877 |
| Ends of a stretch | 70, of which 61 at the angle given |
| Unresolved | 26 |
| Feet of `feet!` followed from beside themselves and found again | 840, each to within the two bounds |

**Known in advance.** From (6, 3) on radii 5 and 2: the least foot from four angles of its
stretch; the same three turns on, returned three turns on; a least foot asked beside the
greatest, which is an end at the angle given; the greatest foot; with a step; with no step
allowed. Twenty points to each side of the evolute, each from three angles and for both
kinds: beyond it, where a least and a greatest foot have just become one and gone, the
stretch is still there with no foot on it and its end is returned. A cusp of the evolute
from four angles: unresolved.

### Along a segment

A foot certified is held at the second state by a root of its kind inside its enclosure,
in rational intervals; and on the way by the first call, which is walked through seventeen
states of the segment from the angle given, must find a foot at each, and must arrive at
the same angle.

| | |
| --- | --- |
| Segments | 52 |
| Certified | 43, each walked: 731 states |
| Not certified | 9 |

**Known in advance.** No move. The point moved, the centre, the radii, the rotation, and
all at once; a turn of two radians, blended through a pair much shorter than one; the radii
exchanged in length on the way, through a circle. A foot three turns on. Five segments out
through the evolute from inside, along which the foot is lost: none certified; and the same
five stopped short of it: certified. A segment from inside the evolute near one cusp to
inside it near the next, which passes outside on the way: of the four feet at most two are
certified, and those are walked. An angle beside the foot at the first state, which is
walked to the foot first; an angle where no foot of the kind is to be had; no stretch
allowed. Twelve random moves of everything at once, every foot of each.

### Refusals, batches, allocation

Every size; a step that is none; a point, an angle or a number of an ellipse that is not
finite; a kind that is none; a radius of zero; a rotation of no direction; a cosine and
sine that pass through zero on the way, exactly and to within the arithmetic's reach; an
output over an input. A batch is its points, bit for bit, for both calls. Through loops
compiled in another file and package, at both safety policies: 0 bytes a call for each.

### The scale sweep

| Entry | Across the sweep |
| --- | --- |
| `held-foot!`, the radii and the points scaled | exact from 2^-400 to 2^400, a few last places off to 2^-512, and limits beyond, as `feet!` has |
| `follow-foot!`, the same | exact from 2^-510 to 2^400, with the same limits |

### The aliasing roster

Both are members. For `held-foot!` the kinds and the reports have one length and one is
written: refused. For `follow-foot!` on a segment of no length the two ellipses may be one
array, and the two points, being only read; the kinds and the reports are refused.

## What the planted defects showed

Nineteen edits to the source of the two calls, each applied alone and each caught:
`python tools/plants.py tests/plants/batch6.py`. The twenty-one of `feet!` were run again on
the source as changed, and each is still caught.

| Planted | Noticed first by |
| --- | --- |
| A least foot walked to as a greatest is, and a greatest as a least | the known answers |
| The walk taken away from the foot | the known answers |
| The way to the foot taken from a product that underflows | the scale sweep |
| A step of the walk with nothing for how the slope falls toward a fold | the known answers |
| A stretch that ends where it is asked reported as nothing shown | the known answers |
| A fold enclosed whatever the slope's own rate of change | the known answers |
| The walk carried on past the foot | the known answers |
| The bracket of the foot searched from the wrong end's sign | the known answers |
| More angles accepted than there are points | the refusals |
| The reports allowed to be the array of kinds | the refusals |
| A foot's position turned the wrong way | the family |
| A stretch certified with nothing for how the equation changes with the state | the segments |
| The bending over a stretch taken to be the bending at its first state | the scale sweep |
| The follow begun at the angle given, not at the foot walked to from it | the segments |
| A cosine and sine refused only where they are both exactly zero on the way | the segments |
| A state blended the wrong way from the first | the segments |
| A number taken to stand still over a stretch | the scale sweep |
| The second ellipse's rotation not looked at | the segments |
| The foot of a stretch searched for with the last stretch's loop still marked ended | the feet of the first call |

**The first run missed three of twenty.**

- *A fold enclosed whatever the slope's own rate of change* was missed because no case stood
  where the slope is within its error of zero and does not pass through it. A cusp of the
  evolute, from four angles, was added, and it is caught.
- *More angles accepted than there are points* was missed because the refusals gave an angle
  too few and never one too many. One was added.
- *A stretch certified with nothing, in the slope's margin, for how the slope changes with
  the state* was missed, and missed again after a segment was added that leaves the evolute
  and comes back in. **It makes no report false**, and the roster says why; *corrected
  2026-11-30 after the consumer's review*: a segment can pass from not certified to
  certified under it, and the argument is by the slope's bound integrated across the window,
  not by the slope being half as large. [The fix batch's record](fixes1.md) has the review's
  terms. It was taken out. The segment added for it stays.

## What the building found

1. **A product of two numbers of the equation's size underflows.** The way to the foot was
   taken from the sign of `E × E'`, which is the square of a length; at a scale of 2^-520
   it is zero and the walk went the other way, to an end that was reported. The scale sweep
   found it. The two signs are compared, and a planted defect holds that.
2. **A loop's flag was shared.** The bracketed search and the loop of the follow marked
   their endings in one slot, so that a follow of more than one stretch ended after the
   first and returned the first state's foot as certified. The first plain segment of the
   tests found it; the search has a slot of its own, and a planted defect holds that.
3. **The follow starts from the first call's answer**, as the consumer has it, and not from
   the angle given as it stands. The first build did the second.
4. **An exact check can be too slow to keep.** Summing a sine and a cosine in rationals at
   thirty-three places for each answer made the suite five times as long. Nine places, each
   brought to a multiple of 2^-40 toward the angle given, hold the same thing.

## Limits

- **No timing was taken.**
- **A cusp of the evolute is unresolved** by the first call, where the slope and its own
  rate of change are both within their error of zero. The consumer accepts that as the
  safer side.
- **"Not certified" is not a finding.** A segment whose foot persists can fail the test
  where the foot comes near a fold, and a caller asks the first call at the second state.
- **The path of the cosine and sine is a straight one between two pairs**, not a turn at a
  steady rate; a half turn between two states is refused and is followed in two.
- **The walk from one state checks its way at nine places in the tests**, not everywhere:
  the module's own steps are each shown, and the tests sample them.
