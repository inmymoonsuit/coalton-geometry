"""Planted defects for the fix batch: a held foot beside a cusp, and the arithmetic every routine shares.

    python tools/plants.py tests/plants/fixes1.py

The first two are in the walk to a held foot. The rest are in src/scaled.ct, which the ellipse, the
parabola and the spline all run, so the tests named are those of every call that runs a planted line.

Where the equation is within its error of zero at an angle, a foot is written within twice (|E| + e0) / g
of it, and only where the slope is shown to stay above g / 2 that far. The first plant drops the showing.
It was planted, missed, and taken out with an argument that covered one case and not the other, and the
first consumer's second review put it back with the case:

- Beside a cusp, where three real roots are near, the doubled radius holds the nearest whether or not the
  slope is shown: with the roots at d1 <= d2 <= d3 from the angle, the slope is at most 3 A d2 d3 while
  |E| = A d1 d2 d3 is at most e0, so both halves of the radius are at least two thirds of d1. There the
  plant makes no answer false, and the cusp fixtures do not see it.
- Beside a fold with no foot near, the nearest roots are a complex pair and the equation never reaches
  zero. There the plant writes a foot where there is none. The showing is what refuses it: about the fold
  the equation is A ((t - c)^2 + d^2), being within its error needs A x^2 <= e0 at x from the fold, and the
  showing needs x^2 above about 2 e0 / A, so the two cannot both hold and the answer is unresolved.

The fixture for the second is held-fold-tests, and the plant is caught by it.

One more was planted in the walk, missed, and stays out: the enclosure not doubled. It weakens what the
certificate claims and makes no answer false while the arithmetic's real error is far inside e0, which it
is; the reviewer judged the same, of this and of its own plants of that kind.
"""

PASS_MARKS = ("CONIC-ELLIPSE-HELD-KNOWN-PASS", "CONIC-ELLIPSE-HELD-PASS", "CONIC-ELLIPSE-FOLLOW-PASS",
              "CONIC-ELLIPSE-SHAPE-KNOWN-PASS", "CONIC-ELLIPSE-SHAPE-PASS", "CONIC-PARABOLA-KNOWN-PASS", "CONIC-PARABOLA-PASS",
              "SPLINE-END-KNOWN-PASS", "SPLINE-END-PASS", "SPLINE-CURVE-PASS", "SCALE-SWEEP-PASS", "CHECK-PASS safety=1")

TESTS = ("run-spline-curve-tests", "run-held-foot-tests", "run-ellipse-shape-tests", "run-conic-parabola-tests",
         "run-spline-end-tests", "run-scale-sweep-tests")

PLANTS = [
    ('src/conic/ellipse.ct', 'a foot written where its equation is within its error, with nothing asked of the slope beyond it',
     '         (if (<= lost (* 0.5d0 gain))',
     '         (if (<= (* 0.0d0 lost) (* 0.5d0 gain))'),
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
