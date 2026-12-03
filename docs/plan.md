# Batch plan

State: reviewed and accepted by the library's first consumer on 2026-11-22. **Batches 1
to 15 are built** (records: [batch 1](batch1.md), [batch 2](batch2.md),
[batch 3](batch3.md), [batch 4](batch4.md), [batch 5](batch5.md), [batch 6](batch6.md), [batch 7](batch7.md), [batch 8](batch8.md), [batch 9](batch9.md), [batch 10](batch10.md), [batch 11](batch11.md), [the first fix batch](fixes1.md), [the second](fixes2.md), [the third](fixes3.md), [batch 11's review](review11.md) and [its answers](batch11a.md), [batch 12](batch12.md), [its review](review12.md) and [the answers](batch12a.md), [batch 13](batch13.md), [its review](review13.md) and [the answers](batch13a.md), [batch 14](batch14.md), [its review](review14.md) and [the answers](batch14a.md), [batch 15](batch15.md), [its review](review15.md) and [the answers](batch15a.md), and [an outside audit of the three](batch3a.md)); nothing else is. [The roadmap](../ROADMAP.md) has the
consumer's ranking this plan follows; [the design notes](design.md) have the decisions
every batch rests on.

**Batches 2 and 3 go as far as a contract first.** The consumer asked, on 2026-11-23, for
each to be sent as a draft contract for its review, with code after it signs: the
derivatives with respect to control points and the interface of the batched search are
where its answers shape the design. Batch 2's was signed as written the same day and is
built. Batch 3's was accepted in shape, its bounds derived and checked by the consumer by
hand, and it is built, but for the derivatives of the foot, which are left for a batch of
their own.

**Batch 2 is the curve that is not rational.** The consumer's splines are not rational and
the rational curve is left out of batch 2. A text for it is held since
([the reference texts](references.md)); it waits for a consumer.

A batch is one module, or one coherent addition to one, delivered whole: its contract, its
source, its tests against an independent reference, its entries in both rosters, its
planted defects, and a record of what was measured. The order below is the order of first
need, adjusted so that nothing is built before what it stands on.

## The batches

| Batch | Module | What it gives | Stands on |
| --- | --- | --- | --- |
| 1, built | `spline/basis` | B-spline basis functions and their derivatives at a parameter, and for a batch of parameters | nothing |
| 2, built | `spline/curve` | A point of a B-spline curve and its derivatives with respect to the parameter, with the weights that are its derivatives with respect to the control points. [Contract](spline-curve.md) | 1 |
| 3, built | `spline/nearest` | The parameter of the nearest point of a spline curve to each of a batch of points, with its branch report. [Contract](spline-nearest.md) | 2 |
| 4, built | `spline/nearest` | The derivatives of that parameter with respect to the point and the control points, each with a bound, and a report where there is none. [Its section](spline-nearest.md#derivatives-of-the-foot-asked-for-apart) | 3 |
| 5, built | `conic/ellipse` | Every foot of a point on an ellipse, the nearest and the farthest marked. [Contract](conic-ellipse.md) | nothing |
| 6, built | `conic/ellipse` | One foot followed from where it was, from one state and along a segment of states, with the end of its stretch reported. [Its section](conic-ellipse.md#a-foot-followed-from-where-it-was) | 5 |
| 7, built | `conic/ellipse` | The derivatives of a foot's angle in the point, the centre, the radii, and the cosine and sine of the rotation, each with a bound. [Its section](conic-ellipse.md#the-derivatives-of-a-foots-angle) | 5 |
| 8, built | `conic/ellipse` | The radius of curvature and the unit tangent at an angle, with their derivatives in the radii, the angle and the pair. [Its section](conic-ellipse.md#the-shape-at-an-angle) | nothing |
| 9, built | `conic/parabola` | A point's distance from the focus less its distance from the directrix, with its derivatives in the point, the focus and the vertex; and the radius of curvature and the unit tangent at a point of the parabola, with theirs. [Contract](conic-parabola.md) | nothing |
| 10, built | `spline/curve` | The direction in which a plane curve leaves a clamped end and its signed curvature there, with their derivatives in the three control points at the end. [Its section](spline-curve.md#the-shape-at-a-clamped-end) | 2 |
| 11, built | `rotation` | The exponential and the logarithm between rotation vectors and unit quaternions, composition, and a rotation applied to a vector. [Contract](rotation.md#batch-11-the-exponential-the-logarithm-composition-and-action) | nothing |
| 12, built | `rotation` | The right and left Jacobians of the exponential and their inverses. [Scope](rotation.md#batch-12-the-jacobians) | 11 |
| 13, built | `rotation` | The angle of a rotation about an axis, followed across whole turns. [Scope](rotation.md#batch-13-an-angle-followed-about-an-axis) | 11 |
| 14, built | `measure` | Distances between points, lines and planes, with feet, nearest points and gradients. [Scope and contract](measure.md#batch-14-distances) | nothing |
| 15, built | `measure` | Angles between directions, and about an axis, signed and followed, with gradients named where they do not exist. [Scope and contract](measure.md#batch-15-angles) | 14 |
| 16, built | `surface` | Nearest points on a sphere, a cylinder, a cone and a circle of space, each with its distance and normal; the plane is the measures'. [Contract](surface.md), built in three passes over the whole module; [its review](review16.md) and [the answers](batch16a.md) | 14 |

**The order from batch 4 on is the first consumer's**, given on 2026-11-29 as the seven
things it needs next, in the order it needs them; it reviews each before the next is built
on it. The rotations and the measures of the earlier plan follow them.

**From batch 11 on the modules are general-purpose**, written to the mathematics and not
to one consumer's needs. A scope and a contract come before any code. Each batch is then
reviewed by a reader who is given the commit, the contract and the reference texts, and
none of this library's tests, reasoning or expected values; who writes tests of their own
against exact or high-precision references; and whose report is kept word for word as the
batch's review record, each finding answered with a fix or a reason.

Batches 4 to 7 stand on nothing before them and can be taken in whatever order the
consumer reaches them. Batch 1 is first because it is the smallest thing two later batches
need, and because it is where the conventions for arrays, batches and derivative layouts
are tried on something whose right answer can be computed exactly.

**Splines first, by the consumer's answer.** A solver's cost on a spline is the larger
one, since each held point is searched for many times in a step, and that is where a
compiled routine gains most. The conics have closed forms already and come after.

## What every batch has

The same things, so that a reviewer knows where to look.

- **A contract** in `docs/`, written and read by the consumer before the code: every call
  with its types, what it writes and where, every refusal by name, what is allocated, and
  the mathematical conventions it uses, by reference to [the conventions](../CONTEXT.md).
- **An independent reference.** Exact rational arithmetic wherever the answer is a rational
  function of the inputs, which covers the spline bases, curve points and their
  derivatives, and every closed form without a root. High-precision arithmetic, with the
  precision stated, where it is not: a nearest point, a logarithm. The reference is
  computed by a different route from the implementation's, never the same recurrence
  written twice.
- **Identities**, beside the reference: a basis sums to one; a derivative agrees with the
  difference of two exact evaluations to the order the mathematics says; an exponential
  followed by a logarithm returns its argument; a foot is perpendicular.
- **Entries in both rosters.** The scale sweep states each output's power: scale a figure
  by two and parameters, angles and basis values stay, lengths double, a derivative with
  respect to a parameter divides by two when the parameter scales.
- **The four questions answered in the contract**, and the fifth: what a degenerate input
  gets.
- **Planted defects** in a roster under `tests/plants/`, run by
  [`tools/plants.py`](../tools/plants.py): each applied alone, each compiled, each caught.
- **Allocation measured** in a compiled caller, at both safety policies: nothing in a
  warmed call.
- **A record**, `docs/batchN.md`: what was built, what was measured, what the controls
  caught, and the limits.
- **Provenance** entered before the code lands, cited to the page and the equation.

## Batch 1 in outline

[Its contract](spline-basis.md) was written and accepted, with an error bound derived
before the code, and is built. In short: a handle made once for a
degree and a highest derivative order owns the scratch; a call takes the knots, a
parameter or a batch of them, and caller-owned arrays, and writes the span and the values
of the basis functions that are not zero there, and of their derivatives. A knot vector
that is not one, a parameter outside the domain, and a derivative asked for where the
basis does not have it are each refused by name.

## What was needed before batch 1 could be built

- ~~**A reference text on splines.**~~ In hand since 2026-11-23: H. Prautzsch, W. Boehm
  and M. Paluszny, *Bézier and B-Spline Techniques* (Springer, 2002). Its chapter 5 states
  the recurrence, the convention for knots that coincide, the derivative, and the identity
  the independent reference rests on, all as mathematics and prose with no listing, so it
  fits [the provenance rule](provenance.md) as it stands.
  [The reference texts](references.md) name the edition and the sections batch 1 reads,
  and the three places where the contract departs from the text. The reviewer reads the
  same copy.
- ~~**The consumer reaching it.**~~ On 2026-11-23 it asked for the batch ahead of its own
  need, so that the module is reviewed and ready when it comes to splines.

Later batches had needs that no text to hand covered; the same page lists them, and what
the texts held since leave to this library.

## Not planned

- Predicates, intersections, knot insertion and subdivision: candidates on the roadmap
  that nobody has asked for.
- Anything of general size in linear algebra. A batch that came to need it would take it
  from the sister library, and say so in its contract.
