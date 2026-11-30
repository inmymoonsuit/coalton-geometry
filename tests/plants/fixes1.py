"""Planted defects for the fix batch: a held foot beside a cusp, and the arithmetic every routine shares.

    python tools/plants.py tests/plants/fixes1.py

The first is in the walk to a held foot. The rest are in src/scaled.ct, which the ellipse, the parabola
and the spline all run, so the tests named are those of every call that runs a planted line.

Two more were planted in the walk, missed, and taken out, because no outcome can show them. Where the
equation is within its error of zero at an angle, a foot is written within twice (|E| + e0) / g of it, and
only where the slope is shown to stay above g / 2 that far. One plant dropped the showing, and one halved
the radius. Beside a cusp the showing fails and the answer is unresolved, with or without the second; and
with the first, the doubled radius still holds the foot there, since for three roots at d1 <= d2 <= d3 from
the angle the slope is at most 3 A d2 d3 while |E| = A d1 d2 d3 is at most e0, so both halves of the radius
are at least two thirds of d1. Away from a cusp the arithmetic's real error is far inside e0, and a radius
a quarter as wide still holds its foot. Each weakens what the certificate claims and makes no answer false.
The showing is kept because it is the argument: with it the enclosure rests on a slope shown over the whole
of it, which is what was asked, and without it on a property of this one equation.
"""

PASS_MARKS = ("CONIC-ELLIPSE-HELD-KNOWN-PASS", "CONIC-ELLIPSE-HELD-PASS", "CONIC-ELLIPSE-FOLLOW-PASS",
              "CONIC-ELLIPSE-SHAPE-KNOWN-PASS", "CONIC-ELLIPSE-SHAPE-PASS", "CONIC-PARABOLA-KNOWN-PASS", "CONIC-PARABOLA-PASS",
              "SPLINE-END-KNOWN-PASS", "SPLINE-END-PASS", "SPLINE-CURVE-PASS", "SCALE-SWEEP-PASS", "CHECK-PASS safety=1")

TESTS = ("run-spline-curve-tests", "run-held-foot-tests", "run-ellipse-shape-tests", "run-conic-parabola-tests",
         "run-spline-end-tests", "run-scale-sweep-tests")

PLANTS = [
    ('src/conic/ellipse.ct', 'a step whose far end is within its error taken to hold the foot between its ends',
     '              ((<= (abs e-next) (* e0 kept-up))\n               (arr:set! num n-at next))',
     '              ((<= (abs e-next) -1.0d0)\n               (arr:set! num n-at next))'),
    ('src/scaled.ct', "a product of two numbers with the second's exponent taken away",
     '    (values p (+ (+ e s) shift)))',
     '    (values p (+ (- e s) shift)))'),
    ('src/scaled.ct', "a quotient of two numbers with the second's exponent added",
     '    (values p (+ (- e s) shift)))',
     '    (values p (+ (+ e s) shift)))'),
    ('src/scaled.ct', 'a product of two split numbers with the second exponent taken away',
     '    (values p (+ (+ e k) shift)))',
     '    (values p (+ (- e k) shift)))'),
    ('src/scaled.ct', "the smaller of a vector's two numbers taken for the larger",
     '(True (>= eu ev))))',
     '(True (<= eu ev))))'),
    ('src/scaled.ct', 'a length taken from its first number alone',
     '    (let n = (sqrt (+ (* u u) (* v v))))',
     '    (let n = (sqrt (+ (* u u) (* 0.0d0 v))))'),
    ('src/scaled.ct', 'a unit vector made by dividing by the length put together as one number',
     '    (values (/ u n) (/ v n) m (+ e shift)))',
     '    (values (/ (scale-binary fu eu) (scale-binary m (+ e shift))) (/ v n) m (+ e shift)))'),
]
