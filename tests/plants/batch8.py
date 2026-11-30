"""Planted defects for the radius of curvature and the unit tangent of an ellipse.

    python tools/plants.py tests/plants/batch8.py

Each is one edit to the source of curvature-radius! or tangent! that a reader could make by mistake and
that still compiles. Each is applied alone and must be noticed by the checks.
"""

SOURCE = "src/conic/ellipse.ct"

PASS_MARKS = ("CONIC-ELLIPSE-SHAPE-KNOWN-PASS", "CONIC-ELLIPSE-SHAPE-REFUSALS-PASS", "CONIC-ELLIPSE-SHAPE-PASS",
              "CONIC-ELLIPSE-SHAPE-BATCH-PASS", "ALIASING-ROSTER-PASS", "SCALE-SWEEP-PASS", "CHECK-PASS safety=1")

TESTS = ("run-ellipse-shape-tests", "run-aliasing-tests", "run-scale-sweep-tests")

PLANTS = [
    (SOURCE, 'the radius without the length of the pair',
     '    (let (values r-part r-exponent) = (times-split core-part core-exponent k-part k-exponent))',
     '    (let (values r-part r-exponent) = (times-split core-part core-exponent 0.5d0 1))'),
    (SOURCE, "the derivative in a radius with a term's sign lost",
     '(if first-larger (- (* 2.0d0 (* p p)) moved) (- (* 2.0d0 moved) (* q q)))',
     '(if first-larger (+ (* 2.0d0 (* p p)) moved) (+ (* 2.0d0 moved) (* q q)))'),
    (SOURCE, 'the derivative in a radius without its two',
     '(if first-larger (- (* 2.0d0 (* p p)) moved) (- (* 2.0d0 moved) (* q q)))',
     '(if first-larger (- (* 1.0d0 (* p p)) moved) (- (* 1.0d0 moved) (* q q)))'),
    (SOURCE, 'the derivative in the second radius over the wrong radius',
     '    (let (values b1 f1) = (over h-part h-exponent a-part))',
     '    (let (values b1 f1) = (over h-part h-exponent b-part))'),
    (SOURCE, 'the ratio of the radii times the wrong one of the sine and the cosine',
     '    (let (values wc-part wc-exponent) = (times cosine-part cosine-exponent b-over-a))',
     '    (let (values wc-part wc-exponent) = (times sine-part sine-exponent b-over-a))'),
    (SOURCE, 'the derivative in the angle with a two for its three',
     '(* 3.0d0 (* (/ (- a b) m) (+ a-part b-part)))',
     '(* 2.0d0 (* (/ (- a b) m) (+ a-part b-part)))'),
    (SOURCE, 'the difference of the radii taken after each was rounded',
     '(* (/ (- a b) m) (+ a-part b-part))',
     '(* (- a-part b-part) (+ a-part b-part))'),
    (SOURCE, 'the derivative in the cosine with its sign lost',
     '    (let (values p1 q1) = (times core-part core-exponent c-unit))',
     '    (let (values p1 q1) = (times core-part core-exponent (negate c-unit)))'),
    (SOURCE, 'a radius of zero given',
     '    (unless (> (arr:aref out base) 0.0d0)',
     '    (unless (>= (arr:aref out base) 0.0d0)'),
    (SOURCE, 'the derivative in the angle with the sine multiplied in before the factors that bring it into range',
     '    (let (values t2 g2) = (times-split t1 g1 sine-part sine-exponent))',
     '    (let (values t2 g2) = (split-binary (* (scale-binary t1 g1) (scale-binary sine-part sine-exponent))))'),
    (SOURCE, "the sense left out of the tangent's second number",
     '    (let wy = (* sense (+ (* s-unit tx) (* c-unit uy))))',
     '    (let wy = (* 1.0d0 (+ (* s-unit tx) (* c-unit uy))))'),
    (SOURCE, 'the tangent turned by the pair the other way',
     '    (let wx = (* sense (- (* c-unit tx) (* s-unit uy))))',
     '    (let wx = (* sense (+ (* c-unit tx) (* s-unit uy))))'),
    (SOURCE, "the turning with the first radius taken with the first radius's own part",
     '    (let (values ra re) = (times n4 e4 b-part))',
     '    (let (values ra re) = (times n4 e4 a-part))'),
    (SOURCE, 'the turning with the angle divided by the length once',
     '    (let (values g2 f2) = (over-split g1 f1 h-part h-exponent))',
     '    (let (values g2 f2) = (times-split g1 f1 0.5d0 1))'),
    (SOURCE, 'the turning with the cosine with its sign lost',
     '    (let (values k1 l1) = (over-split (negate s-unit) 0 k-part k-exponent))',
     '    (let (values k1 l1) = (over-split s-unit 0 k-part k-exponent))'),
    (SOURCE, 'a quarter turn the wrong way',
     '    (arr:set! out place (negate (* wy rate)))',
     '    (arr:set! out place (* wy rate))'),
    (SOURCE, "the tangent's first part formed as one number before its direction is taken",
     '    (let (values ux uy h-part h-exponent) = (direction-split u-part u-exponent v-part v-exponent))',
     '    (let (values ux uy h-part h-exponent) = (direction (scale-binary u-part u-exponent) (scale-binary v-part v-exponent)))'),
    (SOURCE, 'a sense below zero taken for -1',
     '(== (arr:aref senses i) -1.0d0))',
     '(< (arr:aref senses i) 0.0d0))'),
    (SOURCE, 'radii of curvature accepted into an array too long',
     '(== (arr:length out) (* 6 count))',
     '(>= (arr:length out) (* 6 count))'),
    (SOURCE, 'the radii of curvature allowed over the ellipse',
     '    (when (unsafe-pointer-eq? out ellipse)',
     '    (when (unsafe-pointer-eq? out angles)'),
    (SOURCE, 'the angles of the tangents not looked at for a number that is not finite',
     '(== (arr:length out) (* 12 count))\n                 (== (arr:length reports) count))\n      (return EllipseBadSize))\n    (unless (all-finite? angles)',
     '(== (arr:length out) (* 12 count))\n                 (== (arr:length reports) count))\n      (return EllipseBadSize))\n    (unless (all-finite? senses)'),
    (SOURCE, 'an angle with nothing to give left with what was there before',
     '      (arr:set! out (+ (* width i) k) math:nan))',
     '      (arr:set! out (+ (* width i) k) (arr:aref out (+ (* width i) k))))'),
]
