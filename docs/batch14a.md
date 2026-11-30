# Batch 14a: the answers to the review of the distances

State: completed 2026-11-30; both complete checks pass at safety 1 and safety 0 on Windows
x86-64, SBCL 2.6.10 and the pinned Coalton compiler. Version 0.14.1.

[The review](review14.md) is kept as its reviewer wrote it. It found one defect in the
code, five faults of the contract, and made four notes; every other promise held on
109,055 calls of the library against exact references of its own, at both compile
policies, and on some eleven million more through a transcription of the four calls that
agreed with the library bit for bit. Each finding is answered here with a fix or a reason,
in its order. None is disputed.

## The defect

**1. `measure-not-held` where the whole answer is a number. Fixed, in the code.** A foot
was the line's own point and an offset added to it. Where the two lie on opposite sides of
nothing, each near the top of the format, the offset between them is past it while both
are numbers, and the sum was not one. The sum is now taken again in two halves where it is
not finite: half the offset is a number whenever the foot is, and the line's point and
half the offset is between the two. The same is done for the foot of lines taken as
parallel and for each nearest point of two lines. The review's three problems are
fixtures, and so is the rule that no report of not held is right unless a number of the
exact answer is past the top, or the promise itself is wider than the format; the first
tests allowed the report wherever anything was within a factor of four of the top, which
is what hid this.

## The contract

**2. The foot's bound named the wrong number's rounding. Reworded.** A foot is promised
within `2^-50 r` and a rounding of itself, as the nearest points of two lines already
were, and the contract now says what a rounding is: half the last place of the number as
written. The tests hold feet and nearest points to that, where they allowed twice it.

**3. Which `k` the bounds of `line-line!` are in. Said: `k` as written.** It is what a
caller has. The contract also says, where it speaks of a tolerance of zero, that with a
sine as written near `2^-53` the points written have no place right under a report of
given, and that a caller who cannot have that passes a tolerance or reads `k`. The tests
hold the bounds in `k` as written, as the reviewer's did.

**4. `measure-given` with a distance of zero. Said.** A distance below half the smallest
number there is, is written as nothing, with its unit vector, which is right. The contract
says so and that a caller who divides by `d` looks at `d`. The reviewer's point and line
are a fixture. Reporting it as no gradient would withhold a direction that is known.

**6. What a tolerance of zero takes as parallel. Reworded** as the reviewer gives it: a
cross product that rounds to nothing, which directions a last place or two apart have,
with a sine up to about `2^-53`.

**7. The gradient "which `distance!` gives from the two points written". Withdrawn.** It
does not, where the lines are close beside how far they are from nothing, as the review
measured: 0.028 in a number of a unit vector. The contract now tells a caller to form the
common normal from the directions and sign it. Writing it from the call, with the
parameters of the points along their lines that note 10 asks for, changes what the call
writes and is left to the batch that writes gradients; it is among the open points.

## The notes

**5. Not held within a rounding under the top.** The report's row and the page now say
"as the arithmetic rounds it", as the rotations' do.

**8. Wording.** The report's row names the difference of two points. The promise to a
caller in a plane excepts places written as not numbers. Where both lines are given by one
point, the second line's point is now written bit for bit, a zero's sign included, and is
a fixture.

**9. Not held among the smallest numbers, a rounding from parallel.** Said where the
report is described: it needs a sine below `2^-1023`, and the points may then be ordinary
numbers that are not written. The reviewer's pair of lines is a fixture. The promise there
is wider than the format by hundreds of places, so nothing a caller could use is lost.

**10. What a caller is not given.** The parameters and the common normal: see 7. That no
output can be an input, and that a tolerance above one takes every pair as parallel, are
now said.

For batch 15 the reviewer notes that its fixed `2^-26` is compared with a sine formed as
`k` is, so that findings 3 and 6 will apply to it in the same words. Its contract is to be
looked at for both before it is built, and the open points say so.

## What the review could not test

Allocation is measured by the library's own tests, at nothing a call. Traps, other
processors and fused arithmetic are outside what the library promises anywhere. The
bounds as theorems: the review's largest ratios, 0.23 to 0.68 at sizes where numbers have
their places, and 0.998 for the nearest points of two lines, are what there is.

## What was measured after

On the committed tree, at both policies: `MEASURE-PASS answers=3685 not-held=13 no-direction=74 no-gradient=61 parallel=189`, each of the thirteen not held with a number of its exact answer past the top of the format or a promise wider than it; the worst error at sizes where numbers have their places 0.488 of its bound, and of a foot or a nearest point, now held to a rounding of itself, 0.489; the family of the plane as before; 0 bytes a call, each of the four.

`tests/plants/batch14.py`: 60 planted, 60 caught, none invalid, and the restored source passes, all sixty run on the final source. Three are new, in the sum that is taken in halves: the halves not taken, one half taken, and the line's own point not written bit for bit.
