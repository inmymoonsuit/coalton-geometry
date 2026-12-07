# The third fix batch: an outside contribution

State: merged 2026-12-02; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. Version 0.16.5.

Robert Smith contributed four commits as the library's second pull request: two of fixes
and two that make calls faster. They were reviewed before the merge on copies of the tree
before and after, and this page is what the review measured. The four points it raised
with the author are at the end; none held the merge.

## The fixes

Each has a test that fails on the tree before and passes after.

- **`end-shape!`** formed the quotient of two knot spans as one number before taking it
  apart. Where the first span is far smaller than the first two together the quotient
  underflows, and the curvature was written as nothing where it is `1.94e-11` in one new
  case and `0.5` in the other. The span is now taken apart first.
- **`held-foot!` at a step that cannot be taken.** [The second fix batch](fixes2.md) asked
  for the fold there. But a walk also stops where the step to a foot is less than half a
  last place of the angle, and where a fold is behind it; and the fold's enclosure, which
  says only that a fold is near, was then answered as the end of the stretch. A foot is
  now looked for first, and a fold enclosed only where it is ahead and no foot lies before
  it. [The contract](conic-ellipse.md) has the conditions.
- **`held-foot!` with a third-derivative bound above `2^1023`.** Twice the bound was past
  the top of the format, the step came to nothing, and the first step was answered as an
  end.
- **`follow-foot!`'s test of the blended pair** squared the cosines and sines as they
  stood, and a pair of `2^-600` was refused as passing through zero. The pairs are scaled
  by their largest number first.

## What the fold change does to answers

A family of 39,270 calls about folds: three ellipses, seven places on the evolute, 17
margins from 0.3 to nothing either side of it, 11 starts from `10^-9` to 0.4 either side,
both kinds, and 0, 3, 1,000, `10^6` and `10^10` turns.

- **At 0 to `10^6` turns no answer changed**, on the evolute included.
- **At `10^10` turns**, where doubles are `7.6e-6` apart, 1,320 answers changed, each from
  an end. Held to the equation in 100-digit arithmetic: in 639 the end was wrong, since a
  foot lies on the stretch, and the answer is now that foot, shown to be inside its
  enclosure, in 143, and unresolved in 496. In the other 681, all within `10^-10` of the
  evolute, the end was right and the answer is now unresolved: true, and less than was
  said before.

## The faster calls

The spline search evaluates each span's middle once when the search is made; the ellipse's
calls take one sine and cosine an angle where they took two, and keep a state across the
halvings of a stretch; the batch calls take a direction apart once a batch.

**No answer changed.** Every call the tests make through their callers was recorded on
both trees as a digest of what went in and what came out: 83,677 calls, every one alike.
The timings are the author's and were not measured here.

## The planted defects

All 472 sites of the rosters still occur once. The pull request reworded two plants of
batch 10 for the new expression, re-indented two of batch 6, and added one to batch 10 and
four to the second fix batch's. Every plant inside a function the changes touch was run:
119 planted, 119 caught.

## Found beside it, and open

**At `10^10` turns a foot is written with an enclosure that does not hold it.** This is
not of the pull request: it is in the tree before it and the tree after, and it is filed
here and not looked into.

The measurement is on the family above, over the answers the two trees give alike. Each
`held-foot` answer was held to the equation in 100-digit arithmetic: is there a root of
the kind, with the slope of the kind, inside the angle written and its bound?

| Turns | `held-foot` answers | A root of the kind inside | None inside |
| --- | --- | --- | --- |
| 0, 3, 1,000 and `10^6` | 1,613 each, 6,452 in all | 6,452 | 0 |
| `10^10` | 1,225 | 1,164 | 61 |

Of the 61, 58 have no root at all inside the enclosure and 3 have a fold inside and no
foot of the kind. In all 58 the foot is there, and near: within 0.58 of the spacing of
doubles at that angle, which is `7.6e-6`, and between 1.0 and 12.6 times the bound away.
The bounds written are from 0.004 to 0.56 of that spacing. Three examples, on the ellipse
of radii 5 and 2 about `(0.5, -1)` turned by the cosine and sine of 0.4:

| Point | Kind | Angle written | Bound written | The foot is off by |
| --- | --- | --- | --- | --- |
| `(3.8715027965526065, -0.034166566550437816)` | least | `62831853072.14636` | `3.1676e-6` | `3.1707e-6` |
| `(3.324035195136613, -2.8539039239099306)` | greatest | `62831853072.49582` | `2.2479e-6` | `2.2536e-6` |
| `(3.324035205126213, -2.853903924343393)` | least | `62831853072.495865` | `3.0150e-8` | `3.8026e-7` |

**What it looks like, not shown:** the foot lies between two doubles, the angle written is
the double beside it, and the bound does not take in the distance between them. At angles
of ordinary size that distance is far below any bound; at `10^10` turns it is larger than
most. This is a reading of the numbers and has not been traced in the code.

**What it does not touch.** Nothing was found at a million turns or fewer. The sine and
cosine of the platform were measured at these angles and are right to the last place, so
the contract's one assumption holds there. The library's first consumer does not reach
such angles: it carries an angle from one answer to the next, and nothing in it winds one
through turns. The check is the review's own, in decimals; the tests' exact arithmetic is
too slow at these angles to repeat it, and no test holds this yet.

## Raised with the author

1. Halving the bound before its root, in place of doubling it, loses a bound among the
   smallest numbers. Measured near `2^-529`: no report changes, and 58 of 6,300 angles
   move by about `10^-7` inside enclosures of 0.03 and more. The root of two, times the
   two roots, has neither hazard.
2. The spline search reaches unexported names of two other packages with a double colon,
   where the library imports by name, and writes one of them.
3. The fold's routine tells a stopped walk from a slope not shown by the slope's size
   alone.
4. The contract, the changelog and the version were not in the pull request; they are in
   the commit that follows the merge.
