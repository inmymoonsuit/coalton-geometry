# The second fix batch: a held foot walked for past a fold

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. It waits for the first consumer's
review, since the first consumer met it and uses the call. Version 0.15.2.

## What was met

The library's first consumer, following a foot of an ellipse as its point moves, asked
`held-foot!` for a least foot from an angle whose stretch has none: the point was past the
evolute, and the stretch ends at a fold. The call answered `held-unresolved`. It did so
with a budget of 2,200 steps and with one of 100,000, from three angles, and at each of
seven crossings of the evolute the consumer tried. The fold was a clean one: the slope's
own rate of change there is about 7.8 against a third derivative's bound of 34, far from a
cusp, and the enclosure the contract gives for a fold holds with room.

## What was wrong

Where the slope still has the kind's sign, the walk steps toward where a foot would be by
the smaller of a little more than Newton's step and half of `r`, the distance over which
the slope is shown to keep its sign. Toward a fold with no foot before it, the slope falls
away in proportion to what is left of the way: `r` is that distance, the step is half of
it, and the walk closes on the fold by halves. After fifty steps or so the step is less
than doubles are apart, and the angle does not move.

The contract's enclosure of a fold was asked only where the slope had fallen to within its
error. A step of half the remaining way never gets it there: the slope where the walk
stops is a few times its error, since the angle's own last place is that far from the
fold. And the branch for a step that cannot be taken wrote `held-unresolved` and asked
nothing. So the fold was a rounding away, enclosed by the contract's own inequality, and
not looked for.

It was in the call from its first build, batch 6. It is not the cusp change of the first
fix batch, which is in the branch for an equation within its error and is not reached
here. The tests of batch 6 and of the first fix batch had folds within a hair of the angle
given, and ends at the angle given; none walked to a fold from a distance.

## What was done

Where no step can be taken, the fold's enclosure is asked for, as it is where the slope is
not shown: `q = |E''| - 4 e0` above zero, and `ρ = 2 (|E'| + e0) / q` so small that
`M3 ρ ≤ q`. The inequality does not need the slope to be within its error; it needs the
slope's rate of change to be far enough from nothing that the slope, whatever it is to
within `e0`, passes through zero within `ρ`. Where it holds the answer is `held-locus-end`
at the angle the walk stands at, with the bound `ρ`. Where it does not, as beside a cusp,
the answer is unresolved, as before. One line of the source changed.

## What was measured

| | |
| --- | --- |
| The case that was met | From each of the three angles: `held-locus-end` at 1.98814092096712, within `10^-9` of the fold the consumer measured independently, with a bound below `10^-12` |
| A family of clean folds | 1,008 searches: three ellipses, off the axes and turned; seven parameters of the evolute away from its cusps; points 0.3, 0.05 and `10^-3` to either side of it; each kind, from 0.15 and 0.4 to either side of the fold's angle |
| Their answers | 248 feet and 760 ends, 256 of the ends walked to and written with a bound; none unresolved |
| The whole of the call's tests | `CONIC-ELLIPSE-HELD-PASS ellipses=36 points=2866 feet=1125 ends=1292 of-which-at-the-angle-given=1003 unresolved=449 found-again=840`, where the last complete check before the change had 1,855 points, 877 feet, 508 ends and 470 unresolved |
| `follow-foot!`, which asks this call | as it was: 52 segments, 43 certified |

Each answer is held by the exact equation, as every answer of the call is: for an end, the
slope passes through zero inside the enclosure written, and from the angle given to the
enclosure the slope keeps the kind's sign.

**Watched to fail first.** On the source as it was, the consumer's case failed with report
2 from each of its three angles, and, run without that case, the family failed with 197 of
its 1,008 answers unresolved. On the mended source both pass.

**What still refuses.** The fixtures beside a cusp and beside a fold within the equation's
error, from the first fix batch, pass as they were: a foot is written only where there is
one, and beside a cusp nothing is. In the older family 21 answers that were unresolved are
now ends, each held as above; no foot and no other end changed.

**The planted defects.** `tests/plants/fixes2.py`: 2 planted, 2 caught, and the restored
source passes. The first is the defect put back. The second asks for the fold as though
the walk had not begun, where a slope beyond its error ends the stretch at once with no
bound: an end written at once where there is none, which the exact equation refuses.

**Allocation**, through the loops compiled in another file and package: 0 bytes a call.

## Limits

- **The bound is the enclosure's, a few last places of the angle**, and is not made
  smaller by more work. The walk stops where its steps do.
- **A fold beside a cusp is still unresolved.** The slope's rate of change is nothing
  there too, and no slope encloses it.
- **Fifty steps or so are spent closing on a fold by halves.** A search's budget below
  that leaves the stretch unresolved; the budgets the tests use are 600 and 2,200.
