"""Planted defects for the derivatives of a foot.

    python tools/plants.py tests/plants/batch4.py

Each is one edit to the source of differentiate! that a reader could make by mistake and that
still compiles. Each is applied alone and must be noticed by the checks.
"""

SOURCE = "src/spline/nearest.ct"

PASS_MARKS = ("SPLINE-NEAREST-PASS", "SPLINE-FOOT-KNOWN-PASS", "SPLINE-FOOT-FORMULA-PASS", "SPLINE-FOOT-REFUSALS-PASS",
              "SPLINE-FOOT-DERIVATIVES-PASS", "SPLINE-FOOT-BATCH-PASS", "ALIASING-ROSTER-PASS", "SCALE-SWEEP-PASS",
              "CHECK-PASS safety=1")

GIVEN = "by-point by-controls spans bounds reports)))"

PLANTS = [
    (SOURCE, "h taken to be the squared speed, with nothing for the curve's bending",
     "    (let h = (+ (cell:read squares) w))",
     "    (let h = (+ (cell:read squares) (* 0.0d0 w)))"),
    (SOURCE, "the derivatives in the control points with their sign lost",
     "        (let quotient = (/ (negate (+ first second)) h))",
     "        (let quotient = (/ (+ first second) h))"),
    (SOURCE, "the derivatives in the control points without the gap times the basis's own derivative",
     "        (let second = (* rate gap))",
     "        (let second = (* 0.0d0 (* rate gap)))"),
    (SOURCE, "a derivative given where h is below zero",
     "    (unless (> h (* eh kept-up))",
     "    (unless (> (abs h) (* eh kept-up))"),
    (SOURCE, "the end of the domain differentiated as a point inside it",
     "    (when (or (== t start) (== t end))",
     "    (when (== t start)"),
    (SOURCE, "a parameter that is not a number let through to the evaluation",
     "    (unless (and (>= t start) (<= t end))",
     "    (when (or (< t start) (> t end))"),
    (SOURCE, "a knot where the bending has two values reported as too large to hold",
     "(no-derivative! store i derivative-at-knot " + GIVEN,
     "(no-derivative! store i derivative-not-held " + GIVEN),
    (SOURCE, "bounds taken to be one number a point",
     "(product? (arr:length bounds) count 2)",
     "(product? (arr:length bounds) count 1)"),
    (SOURCE, "the bounds allowed to be the array of points",
     "(unsafe-pointer-eq? bounds points)",
     "(unsafe-pointer-eq? bounds feet)"),
    (SOURCE, "the points not looked at for a number that is not finite",
     "    (unless (and (all-finite? controls) (all-finite? points))",
     "    (unless (and (all-finite? controls) (all-finite? controls))"),
    (SOURCE, "the derivatives in the control points placed a row of the basis apart",
     "(arr:set! by-controls (+ (+ (* i block) (* r d)) c) quotient)",
     "(arr:set! by-controls (+ (+ (* i block) (* r width)) c) quotient)"),
    (SOURCE, "the span never written",
     "    (arr:set! spans i used)",
     "    (arr:set! spans i 0)"),
    (SOURCE, "a point with no derivative left with what was there before",
     "      (arr:set! by-point (+ (* i d) c) math:nan))",
     "      (arr:set! by-point (+ (* i d) c) (arr:aref by-point (+ (* i d) c))))"),
    (SOURCE, "the bound of a derivative with nothing for the error of h",
     "    (+ (+ (* (/ (+ numerator-error (* (abs quotient) eh)) h-low) kept-up) (* margin (abs quotient))) tiny))",
     "    (+ (+ (* (/ (+ numerator-error (* (* 0.0d0 (abs quotient)) eh)) h-low) kept-up) (* margin (abs quotient))) tiny))"),
    (SOURCE, "the bound of a derivative in the point with nothing for the error of the curve's own derivative",
     "      (let bound = (quotient-bound eps1 quotient eh h-low))",
     "      (let bound = (quotient-bound 0.0d0 quotient eh h-low))"),
]
