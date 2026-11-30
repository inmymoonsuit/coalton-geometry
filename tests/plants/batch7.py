"""Planted defects for the derivatives of a foot's angle on an ellipse.

    python tools/plants.py tests/plants/batch7.py

Each is one edit to the source of foot-derivatives! that a reader could make by mistake and that
still compiles. Each is applied alone and must be noticed by the checks.
"""

SOURCE = "src/conic/ellipse.ct"

PASS_MARKS = ("CONIC-ELLIPSE-PASS", "CONIC-ELLIPSE-DERIVATIVES-KNOWN-PASS", "CONIC-ELLIPSE-DERIVATIVES-REFUSALS-PASS",
              "CONIC-ELLIPSE-DERIVATIVES-PASS", "CONIC-ELLIPSE-DERIVATIVES-BATCH-PASS", "ALIASING-ROSTER-PASS",
              "SCALE-SWEEP-PASS", "CHECK-PASS safety=1")

TESTS = ("run-angle-derivative-tests", "run-aliasing-tests", "run-scale-sweep-tests")

PLANTS = [
    (SOURCE, "every derivative with its sign lost",
     "    (let quotient = (negate (/ numerator slope)))",
     "    (let quotient = (/ numerator slope))"),
    (SOURCE, "the derivative in the point's first coordinate with one term's sign lost",
     "(angle-derivative! out bounds base (negate (+ first-x second-x))",
     "(angle-derivative! out bounds base (negate (- first-x second-x))"),
    (SOURCE, "the derivatives in the centre taken to be those in the point",
     "(angle-derivative! out bounds (+ base 2) (+ first-x second-x)",
     "(angle-derivative! out bounds (+ base 2) (negate (+ first-x second-x))"),
    (SOURCE, "the derivative in the first radius without the pair's length",
     "    (let first-a = (* (* (* 2.0d0 k) a) both))",
     "    (let first-a = (* (* (* 2.0d0 1.0d0) a) both))"),
    (SOURCE, "the derivative in the second radius with the first radius in it",
     "    (let first-b = (* (* (* 2.0d0 k) b) both))",
     "    (let first-b = (* (* (* 2.0d0 k) a) both))"),
    (SOURCE, "the derivative in the cosine with the point's coordinates exchanged",
     "    (let second-c = (* (* a px) sine))",
     "    (let second-c = (* (* a py) sine))"),
    (SOURCE, "the derivative in the sine with a term's sign lost",
     "(angle-derivative! out bounds (+ base 7) (- (- first-s second-s) third-s)",
     "(angle-derivative! out bounds (+ base 7) (+ (- first-s second-s) third-s)"),
    (SOURCE, "derivatives given where the slope is within its error of zero",
     "    (unless (> (abs slope) (* e0 kept-up))\n      (return (no-angle-derivative! i derivative-not-shown out bounds reports)))",
     "    (unless (> (abs slope) 0.0d0)\n      (return (no-angle-derivative! i derivative-not-shown out bounds reports)))"),
    (SOURCE, "a bound with nothing for the error of the slope",
     "(+ (+ (+ (* relative size) extra) tiny) (* (abs quotient) e0))",
     "(+ (+ (+ (* relative size) extra) tiny) (* (* 0.0d0 (abs quotient)) e0))"),
    (SOURCE, "the bounds in the radii with nothing for the rounding of the point turned back",
     "(+ (abs first-a) (abs second-a)) ex slope e0 low)",
     "(+ (abs first-a) (abs second-a)) (* 0.0d0 ex) slope e0 low)"),
    (SOURCE, "a point with no derivative left with what was there before",
     "      (arr:set! out (+ (* 8 i) k) math:nan)",
     "      (arr:set! out (+ (* 8 i) k) (arr:aref out (+ (* 8 i) k)))"),
    (SOURCE, "bounds accepted when they are too long",
     "(cl:= (cl:length bounds) (cl:* 8 count))",
     "(cl:>= (cl:length bounds) (cl:* 8 count))"),
    (SOURCE, "the derivatives allowed to be the array of their bounds",
     "    (when (or (unsafe-pointer-eq? out bounds)\n              (unsafe-pointer-eq? out ellipse) (unsafe-pointer-eq? out points) (unsafe-pointer-eq? out angles)",
     "    (when (or (unsafe-pointer-eq? out out)\n              (unsafe-pointer-eq? out ellipse) (unsafe-pointer-eq? out points) (unsafe-pointer-eq? out angles)"),
    (SOURCE, "the angles not looked at for a number that is not finite",
     "    (unless (and (all-finite? points) (all-finite? angles))\n      (return EllipseNonFinite))\n    (let loaded = (load-ellipse! store ellipse))\n    (unless (== loaded EllipseSuccess)\n      (return loaded))\n    (for ((i 0 (+ i 1))) :while (< i count)\n      (one-angle-derivative!",
     "    (unless (and (all-finite? points) (all-finite? points))\n      (return EllipseNonFinite))\n    (let loaded = (load-ellipse! store ellipse))\n    (unless (== loaded EllipseSuccess)\n      (return loaded))\n    (for ((i 0 (+ i 1))) :while (< i count)\n      (one-angle-derivative!"),
]
