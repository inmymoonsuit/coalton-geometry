> **This is the reviewer's report as it was written, kept as the review record of the surface module.**
> The reviewer was given an export of the commit of the third pass and the contract, with the
> contract's account of what the library's own tests measured taken out, and none of the
> library's tests, records, earlier reviews or reasoning; and wrote its own tests against its own
> references. Nothing below this note is the library's author's, and nothing was changed but
> this: the name of a folder on the machine it ran on appears once, and is written here as
> `[the review's folder]`. The reviewer's files are kept outside the repository.
> [The answers](batch16a.md) say what was done about each finding.

# Review of `coalton-geometry/surface` against `docs/surface.md`

Reviewer's record, 2026-11-30. Commit as exported under `[the review's folder]`. SBCL 2.6.10, `COALTON_ENV=release`, safety 1 (and one whole repeat at safety 0). All references are my own: exact rational arithmetic on the doubles given (the difference of the points taken as the doubles give it, then projections in rationals), with square roots taken to more than 300 bits. No test, expected value or other implementation was consulted.

## Verdict

Across 269,694 generated cases in the largest run (four calls, 195 family batches, sizes from `2^-1074` to the top of the format) every number written under `surface-given`, `surface-many-nearest`, `surface-at-apex` and `surface-on-curve` was inside its bound in the table apart from finding 1's, and every structural promise I could measure held: finiteness, unit length, the plane promise, statuses writing nothing, a batch equal to its items, output over a cylinder's or a circle's own array. Three places break the contract, all at the ends of the format: a cone whose cosine is lost when the pair is brought to length one reports `surface-at-apex` with a distance of the wrong sign for a point on its axis inside it (finding 1); and `point-cylinder!` and `point-cone!` report `surface-not-held` for answers that are representable when the point is farther than the largest double from the surface's own point (findings 2 and 3), which the contract says is formed another way. A fourth is a vagueness the code and the contract share: what "the point" written under `surface-on-curve` is (finding 4). Allocation was not measured.

## Findings

### 1. `point-cone!`: a pair whose cosine underflows gives `surface-at-apex` and a distance of the wrong sign on the axis inside the cone

Inputs (one point, one cone):

| | doubles | bits |
| --- | --- | --- |
| point | `(0, 0, 2)` | `0000000000000000 0000000000000000 4000000000000000` |
| apex | `(0, 0, 0)` | |
| axis | `(0, 0, 1)` | `0000000000000000 0000000000000000 3FF0000000000000` |
| cosine, sine | `1e-300, 1e30` | `01A56E1FC2F8F359 46293E5939A08CEA` |

Written: report 5 (`surface-at-apex`), `out = (2.0, 0, 0, 0, NaN, NaN, NaN)`.

Reference: the pair brought to length one has cosine `2^-1096` and sine 1 to 300 bits; `h = 2`, `ρ = 0`, so `c h + s ρ = 2^-1095`, above zero: the point is ahead of the apex along the side, on the axis inside the cone. The signed distance is `c ρ - s h = -2`. What is written is `+2`: off by `4 = 2 r` against the cone's `4 ε r = 2.8e-14`, a ratio of `1.4e14`, and the report is the apex's where the contract's own rule (`c h + s r` not above zero) is not met. The neighbouring point `(1e-300, 0, 2)` against the same cone is `surface-given` with distance `-2.0`, nearest point `(1e-300, 0, 0)`, normal `(0, 0, -1)`, all within bound; so the sign flips on the axis alone.

Where it starts: the pair `(2^-1074, 2)` (`0000000000000001 4000000000000000`) gives the same report 5 with `+2`; `(2^-1074, 1)` and `(3·2^-1074, 4)` give report 4 with `-2`, which is right. That is a cosine-to-sine ratio at or below `2^-1075`: from reading the code, `cosine / max` rounds to zero, `c` is then zero, and with `r` taken as nothing on the axis `tau = c h` is zero. With a tilted axis the same: point `(7, 7, 7)`, axis `(1, 1, 1)`, pair `(1e-170, 1e170)` writes report 5 and `+12.12435565298214` where the reference is `-12.124…`. In the family built for it (2,500 cones with pairs of ratio anywhere from `2^-2097` to `2^2097`, a third of the points along a coordinate axis) 178 of 1,052 `surface-at-apex` reports carried a distance `2 r` from the reference, all with the cosine lost; none in any other family. A sine that underflows did not reproduce a defect: on the axis inside it writes report 4 with distance `-0.0` (reference `-1e-400 h`), and off it every number was within bound.

Against: "the pair may be of any length and is brought to length one"; "At an apex is a point not ahead of the apex along the cone's side … `c h + s r` not above zero"; "The distance is above zero outside the surface and below it inside"; the cone's row of the table, `4 ε r`.

One line: on the axis, where `r` is nothing, decide ahead or behind by the sign of `h` and not by `c h` (or report a pair whose cosine or sine is nothing at length one as `surface-no-surface`, and say so in the contract).

### 2. `point-cylinder!`: `surface-not-held` where every number of the answer is representable

With `M = 1.7976931348623157e308` (`7FEFFFFFFFFFFFFF`), `M/2 = 8.988465674311579e307` (`7FDFFFFFFFFFFFFF`), `M/8 = 2.2471164185778946e307` (`7FBFFFFFFFFFFFFF`):

| | doubles |
| --- | --- |
| point | `(0, -M/2, -M)` |
| point of the axis | `(0, 0, 0)` |
| axis | `(0, 5, 12)` |
| radius | `M/8` |

Written: report 1, seven NaN.

Reference (exact; `ρ = M/13`): distance `-8.642755456068826e306`; nearest point `(0, -9.786258485641008e307, -1.7644517677235894e308)`, the largest of which is `0.98151 M`; direction `(0, -12/13, 5/13)`. The difference of the points is the point itself and is finite. Nothing of the answer is within a rounding of the top.

The same problem divided by `M` — point `(0, -0.5, -1)`, radius `0.125` — is answered: `(-0.048076923076923045, 0, -0.5443786982248521, -0.9815088757396448, 0, -0.9230769230769231, 0.38461538461538464)`, report 0.

From reading the code: the part of the nearest point along the axis is `(0, -0.42899 M, -1.02959 M)`, and `most * (uz * step)` is past the top before `sum3` has it; `sum3`'s halves cover a sum of parts that is past the top, not a part that is.

It needs a point farther than `M` from the cylinder's own point (as a length; no single number need exceed `M`). Other reproductions: point `(M/2, M/2, M/2)`, own point `(-M/2, -M/2, -M/2)`, axis `(1, 0.1, 0.1)`, radius `M/2`: report 1; reference distance `1.3666999371162639e308`, nearest `(1.0902228377097817e308, -5.803478396196104e306, -5.803478396196104e306)`, direction `(-0.140028008402801, 0.7001400420140049, 0.7001400420140049)`. And found at random: point `(5.544386614301094e294, -7.58475509680723e307, -M)`, own point zero, axis `(0, 5, 12)`, radius `2.213202346977674e307`: report 1; reference distance `-2.1260943147799065e307`, nearest `(1.408693223543774e296, -9.547303695065605e307, -1.71592027660155e308)`.

How often, in the families at the top: 12 of 195 `surface-not-held` reports (2,500 cases, the point and the own point of opposite signs near `2^1022`), 3 of 13 in its plane family, 2 of 98 with the own point small and the point near the top, 2 of 25 near an axis at the top; each with every reference number below `(1 - 2^-30) M`. The same check found none for `point-sphere!` (745 not-held reports) and none for `point-circle!` (1,034).

Against: "`surface-not-held` is reported only where a number of the answer is past the top of the format, as the arithmetic rounds it, or the difference of the points is. A product or a sum on the way that is past the top where the answer is not is formed another way". The docstring of `surface-not-held` says the same and is not kept either.

One line: form the part along the axis as its half (or in units of `most`) so that the three halves are summed before anything is multiplied back to full size.

### 3. `point-cone!`: `surface-not-held` where every number of the answer is representable

| | doubles |
| --- | --- |
| point | `(M/2, M/2, 0)` |
| apex | `(0, -M/2, 0)` |
| axis | `(0, 1, 0)` |
| cosine, sine | `4, 1` |

Written: report 1, seven NaN.

Reference: `h = M`, `ρ = M/2`, `tau = 1.09141 M`; signed distance `4.3600462808735656e307`; nearest point `(4.758599474635541e307, 1.0045932224230587e308, 0)`; normal `(0.9701425001453319, -0.24253562503633297, 0)`. The offset from the apex to the nearest point is `(0.26471 M, 1.05882 M, 0)`: its second number is past the top, and the apex's `-M/2` brings the sum back to `0.55882 M`.

The same problem divided by `M` is answered: `(0.24253562503633297, 0.2647058823529412, 0.5588235294117647, 0, 0.9701425001453319, -0.24253562503633297, 0)`, report 0.

A second reproduction: point `(M/2, M/2, 0)`, apex `(-M/2, -M/2, 0)`, axis `(1, 0.9, 0)`, pair `(1, 1)`: report 1; reference signed distance `-1.7007237626609941e308`, nearest `(-7.995265047315824e307, 9.882346238607756e307, 0)`, normal `(-0.9986178293325098, 0.05255883312276366, 0)`. In the family at the top, 20 of 479 not-held reports and 4 of 47 in its plane family.

From reading the code: `(+ px (* most (* tau …)))` has two parts and no halving; the product is past the top where the sum is not. With the apex at the origin this cannot arise (the product is then the answer); a probe of that shape (point `(0, M/2, M)`, axis `(0, 5, 12)`, pair `(3, 1)`) was answered within bound.

Against the same sentences as finding 2. The contract's remedy, "a nearest point of three parts as their halves", names the cylinder's shape only; the general sentence before it covers the cone.

One line: add the apex's half to half the product, formed from `most / 2`.

### 4. `point-circle!`, `surface-on-curve`: the point written is not the point given

Point `(7, 24, 0)`, centre `(0, 0, 0)`, normal `(0, 0, 1)`, radius 25. Written: report 6, `out = (0.0, 6.999999999999999, 24.0, 0.0, NaN, NaN, NaN)` (the first number of the point is one last place under 7). Likewise `(20, 21, 0)` with radius 29 writes `19.999999999999996`, `(40, 42, 0)` with radius 58 writes `39.99999999999999`, `(28, 45, 0)` with radius 53 writes `28.000000000000007`, and `(1, -1, 0)` on the circle of normal `(1, 1, 1)` and radius `sqrt 2` (as a double) writes `(1.0000000000000002, -1.0000000000000002, 0)`.

Measured over the families: 793 of 1,720 `surface-on-curve` reports wrote a point that is not the point given bit for bit; the largest difference was 3,627 last places of the given number. Every one was within the circle's nearest-point bound of the reference `centre + R e` (largest 0.08 of the bound), so the table is kept. From reading the code, what is written is `centre + R e`, beside a distance written as exactly nothing.

Against: "`surface-on-curve` | The distance, which is nothing, and the point", and the docstring "the point is on the circle. The distance, which is nothing, and the point are written". If "the point" is the point given, it is not written as given; if it is the nearest point of the circle, the contract and the docstring should say so, as the cone's row says "the apex is written bit for bit".

One line: write the point given under `surface-on-curve`, or name `centre + R e` as what is written.

## Contract faults

1. **The half angle has an unstated range** (finding 1). "The pair may be of any length" is kept for the pair's length (pairs times `2^±1000` and `2^±500` gave bit-identical answers; pairs of `(2^-1074, 2^-1074)` and `(M, M)` gave the same answer as each other), but a ratio at or below `2^-1075` cannot be brought to length one in doubles, and the contract does not say whether that is `surface-no-surface` or a cone.
2. **"The point" under `surface-on-curve`** is undefined (finding 4).
3. **The remedy named for the top of the format is narrower than the promise** (findings 2 and 3): the sentence promises every product or sum on the way; the two remedies named do not cover a part of a nearest point that is itself past the top, and a cone's nearest point has two parts, not three.
4. **`R` for a cone and `d` before it is defined.** "`surface-many-nearest` … its distance is then within `2 ε (r + R)`" is said of the cone too, which has no `R` (I took it as zero: the largest seen was 0.125 of `2 ε r` with its `2^-1072`). The circle's direction bound uses `d`, which the preamble does not define; the bullet after the table does.
5. **"More along the axis than across it" is not what the code tests.** The module's header comment says "where less than half of it is then left", and the code is `kept < 0.5`: the remainder must be within 30 degrees of the axis, not 45. No report I measured turns on the difference (the largest `ρ / (ε r)` under `surface-many-nearest` was 0.032), so only the wording is at stake.
6. **Two structural promises carry no tolerance**: "a cylinder's [direction] is across its axis" and "a circle's nearest point is in the circle's plane". Measured: the cylinder's direction along the unit axis was at most `0.015 × 4 ε`; the circle's nearest point less its centre, along the unit normal, was at most 0.963 of `4 ε R` plus the half last places of the three numbers written, so it is in the plane to the rounding of what is written and no better.
7. **The order of the reports is stated only for direction against surface.** Measured: no direction, then no surface, then not held (a sphere of negative radius whose centre is past the top from its point reports `surface-no-surface`).
8. **The float traps are a precondition the contract does not name.** In this process the traps are off after the library loads (also in a new thread), and the calls report as the contract says. With SBCL's start-up traps put back (`:overflow :invalid :divide-by-zero`), `point-sphere!` signalled `FLOATING-POINT-OVERFLOW` for a difference past the top and for an answer past the top, where the contract says report 1; an ordinary call and the calls that only write NaN places (a sphere's centre, a cylinder's axis) returned normally.
9. **A sphere and a cylinder of nothing do not write the one nearest point they have.** At the centre, or on the axis, the report is `surface-many-nearest` with a distance of nothing and no point, where the nearest point is the point itself; a circle of nothing writes it under `surface-on-curve`. The contract states both, so this is its choice and not the code's; the two are not alike.
10. **"The distance written is the point's distance from the apex, above zero"**: at the apex itself it is zero (written `0.0`, with the apex bit for bit, signed zeros kept).

The plane promise's clause for the circle reads two ways (a normal along the third axis, or a normal whose third number is zero); both were run and both held.

## Docstrings against the contract

- `surface-not-held`: agrees with the contract; neither is kept in findings 2 and 3.
- `surface-on-curve`: "the point … [is] written" — finding 4.
- `sum3`: promises the halves only "where a sum on the way is past the top"; the contract's sentence is of "a product or a sum".
- The header comment's "less than half of it is then left" against the contract's "more along the axis than across it" — contract fault 5. The same comment describes the step findings 2 and 3 turn on: "its size is multiplied back once onto a product already formed".
- I found no other disagreement: the docstrings of the four calls, of `surface-many-nearest`, `surface-at-apex`, `surface-no-direction`, `surface-no-surface`, and of `one-point-cone!` and `one-point-circle!` say what the contract says.

## Minor notes

- **A point on an axis in exact arithmetic is reported by what the roundings leave.** Integer multiples of the axes `(1,1,0)`, `(1,1,1)`, `(3,4,0)`, `(1,2,2)` reported `surface-many-nearest` from the cylinder, the circle and (ahead of the apex) the cone; `(2,4,6)` on `(1,2,3)` reported `surface-given` from all three, the cylinder's with a distance `2.2e-16` from the reference and a unit direction across the axis that the promise says nothing of. The contract allows both. Points along a coordinate axis (6,689 of them over the cylinder, cone and circle) were always reported on the axis, or at the apex behind it, apart from finding 1's 160.
- **A point on a circle in exact arithmetic likewise**: with normal `(0,0,1)` and centre zero, the triples `(3,4,5)`, `(5,12,13)`, `(7,24,25)`, `(20,21,29)`, `(40,42,58)`, `(12,35,37)`, `(28,45,53)` reported `surface-on-curve`; `(8,15,17)`, `(9,40,41)`, `(11,60,61)`, `(33,56,65)` reported `surface-given` with distances `1.9e-15`, `4.6e-15`, `6.8e-15`, `1.4e-14`, inside `2 ε (r + R)`.
- **A direction's length**: times 1024, all 9,000 cases (3,000 each of cylinder, cone, circle, ordinary sizes) were bit-identical; times 3, every report was the same, about half the cases were bit-identical (1,420, 1,746 and 1,695), and the rest differed in last places (the largest difference was `2^19` last places of one written number, cylinder), with both sides inside every bound against the reference.
- **How near the bounds the numbers come.** Largest error over bound, all families: distance 0.125 for every call under `surface-given` (reached among the smallest numbers, where it is `2^-1075` against the `2^-1072` added; 0.131 once at ordinary size, cylinder); a circle's distance on its axis 0.22 of `2 ε (r + R) + 2^-1072`, also among the smallest numbers; direction 0.067 sphere, 0.064 cylinder, 0.052 cone, 0.032 circle; nearest point 0.9999, reached only where the bound is nearly all the half last place of the number written; unit length 0.031 of `4 ε`; a cone's lean 0.028 of `4 ε`. `surface-at-apex` was reported no farther than 0.030 of `2 ε r` ahead of the line, `surface-given` no farther than 0.017 of it behind, `surface-on-curve` no farther than 0.015 of `2 ε (r + R)` from the circle.
- Statuses were found in the order bad size, then not finite.

## What was tested

Harnesses `review\h1.lisp` to `h7.lisp`; logs beside them. Eight SBCL runs (one a failed read of my own script). The largest run, `h4`, and its repeat at safety 0, `h5`:

| Call | Cases | Family batches | Reports seen (0, 1, 2, 3, 4, 5, 6) |
| --- | --- | --- | --- |
| `point-sphere!` | 37,540 | 36 | 36,283; 745; –; 481; 31; –; – |
| `point-cylinder!` | 64,206 | 46 | 56,904; 450; 976; 273; 5,603; –; – |
| `point-cone!` | 80,038 | 51 | 48,094; 827; 1,325; 264; 3,287; 26,241; – |
| `point-circle!` | 87,910 | 62 | 75,910; 1,175; 3,450; 265; 5,267; –; 1,843 |

Families: ordinary sizes; everything scaled by `2^k` for sixteen `k` from -1074 to 1018; integer multiples of `2^-1074`; axes with numbers spread over up to 2,000 binades and cone pairs with ratios to `2^±900`, then to `2^±2097`; radii of zero and from `2^-1074` to `2^1023` beside an offset near one; points a few last places from the surface's own point at sizes to `2^1020`; points on and near axes (coordinate axes, `(1,1,0)`, `(1,1,1)`, `(1,2,3)`, `(3,4,0)` and others, random, and with spread numbers), exactly along, a few last places off, and off by `2^-20` to `2^-75` of the offset; points on and around the line where a cone's apex begins to be nearest, by `2^-30` to `2^-60` and for half angles to `2^-1070` from either end; points on and around circles (also with the centre far from the origin beside the radius), and around spheres, cylinders and cones; those again at seven scales from `2^-1070` to `2^1015`; four families at the top of the format; random numbers spread over the whole format within one point; refusals (zero directions, radii and pairs not above zero, alone and together, with and without a difference past the top). Most families with a plane variant where every third number is zero, and for the circle also the normal along the third axis: 62,489 plane cases, no third number written other than zero.

Checked for every case: the report against the reference geometry (when each may be given); every number written against its bound in the table, with `r`, `ρ`, `d` from the doubles' difference; NaN in every place not written; finiteness, unit length, a cylinder's direction across its axis, a cone's lean, a circle's nearest point in its plane; `surface-not-held` only where a reference number is at or past `(1 - 2^-30)` of the largest double or the difference is not finite; the apex bit for bit. For a cone the distance was held to the reference of the side the point is on in exact arithmetic (the signed distance where `c h + s ρ` is above zero, the distance from the apex otherwise), under whichever report was given. For the first 120 items of each batch, the item alone against the item in its batch (23,400 comparisons, all bit-identical). For each cylinder and circle batch, the call with `out` the surfaces' own array against the call with a separate array (108 batches, 152,116 items, all bit-identical, reports equal). Statuses: empty batches (success, nothing touched); nine wrong lengths; NaN, +Inf and -Inf in a point, an axis, a radius and a sine, and for the sphere in a second item behind a valid first; in every case the status named and `out` and `reports` untouched. The per-family statistics at safety 0 were identical to those at safety 1.

One false alarm of my own, corrected before the runs reported here: my check of "exactly on a coordinate axis" multiplied two doubles to find a sign, and the product underflowed among the smallest numbers; the code's reports there were right.

## What was not tested

- **Allocation.** Not measured; I say nothing of "No call allocates".
- Timing; calls from several threads at once; array types other than `(simple-array double-float (*))` and `(simple-array (unsigned-byte 62) (*))`; rounding modes other than to nearest; any machine or SBCL but this one.
- `out` over an array other than a cylinder's or circle's own (the contract promises no other).
- Whether the direction written is the gradient was taken through the reference direction, not by differencing the distance.
- The bounds were tested by sampling, with structured families at the places the code branches; no proof of a bound was attempted, and the margins above are what was seen, not what is the worst.
