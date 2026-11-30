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
    (SOURCE, "the radius without the length of the pair",
     "    (arr:set! out base (* core root-k))",
     "    (arr:set! out base core)"),
    (SOURCE, "the derivative in the first radius with a term's sign lost",
     "(- (* 2.0d0 (* sine sine)) (* b-over-a b-over-a))",
     "(+ (* 2.0d0 (* sine sine)) (* b-over-a b-over-a))"),
    (SOURCE, "the derivative in the first radius without its two",
     "(- (* 2.0d0 (* sine sine))",
     "(- (* 1.0d0 (* sine sine))"),
    (SOURCE, "the derivative in the second radius over the wrong radius",
     "(* (* (/ h a-part) (- (* 2.0d0 (* cosine cosine))",
     "(* (* (/ h b-part) (- (* 2.0d0 (* cosine cosine))"),
    (SOURCE, "the ratio of the radii times the wrong one of the sine and the cosine",
     "    (let b-over-a = (* (/ b a) cosine))",
     "    (let b-over-a = (* (/ b a) sine))"),
    (SOURCE, "the derivative in the angle with a two for its three",
     "(* 3.0d0 (* (/ h least)",
     "(* 2.0d0 (* (/ h least)"),
    (SOURCE, "the difference of the radii taken after each was rounded",
     "(* (/ (- a b) m) (+ a-part b-part))",
     "(* (- a-part b-part) (+ a-part b-part))"),
    (SOURCE, "the derivative in the cosine with the sine in it",
     "    (arr:set! out (+ base 4) (* core (/ c root-k)))",
     "    (arr:set! out (+ base 4) (* core (/ s root-k)))"),
    (SOURCE, "a radius of zero given",
     "    (unless (> (arr:aref out base) 0.0d0)",
     "    (unless (>= (arr:aref out base) 0.0d0)"),
    (SOURCE, "a tangent given with a pair too long to be a direction",
     "    (unless (finite? root-k)\n      (return (no-shape! i 12 tangent-not-held out reports)))",
     "    (unless (finite? h)\n      (return (no-shape! i 12 tangent-not-held out reports)))"),
    (SOURCE, "the sense left out of the tangent's second number",
     "    (let wy = (* sense (+ (* s-unit tx) (* c-unit ty))))",
     "    (let wy = (* 1.0d0 (+ (* s-unit tx) (* c-unit ty))))"),
    (SOURCE, "the tangent turned by the pair the other way",
     "    (let wx = (* sense (- (* c-unit tx) (* s-unit ty))))",
     "    (let wx = (* sense (+ (* c-unit tx) (* s-unit ty))))"),
    (SOURCE, "the turning with the first radius with the cosine twice",
     "    (turned! out (+ base 2) wx wy (* ty (/ sine size)))",
     "    (turned! out (+ base 2) wx wy (* ty (/ cosine size)))"),
    (SOURCE, "the turning with the angle divided by the length once",
     "    (turned! out (+ base 6) wx wy (/ (/ least h) h))",
     "    (turned! out (+ base 6) wx wy (/ least h))"),
    (SOURCE, "the turning with the cosine with its sign lost",
     "    (turned! out (+ base 8) wx wy (negate (/ s-unit root-k)))",
     "    (turned! out (+ base 8) wx wy (/ s-unit root-k))"),
    (SOURCE, "a quarter turn the wrong way",
     "    (arr:set! out place (negate (* wy rate)))",
     "    (arr:set! out place (* wy rate))"),
    ("src/scaled.ct", "a length taken from its first number alone",
     "    (let q = (max (abs u) (abs v)))",
     "    (let q = (abs u))"),
    (SOURCE, "a sense below zero taken for -1",
     "(== (arr:aref senses i) -1.0d0))",
     "(< (arr:aref senses i) 0.0d0))"),
    (SOURCE, "radii of curvature accepted into an array too long",
     "(== (arr:length out) (* 6 count))",
     "(>= (arr:length out) (* 6 count))"),
    (SOURCE, "the radii of curvature allowed over the ellipse",
     "    (when (unsafe-pointer-eq? out ellipse)",
     "    (when (unsafe-pointer-eq? out angles)"),
    (SOURCE, "the angles of the tangents not looked at for a number that is not finite",
     "(== (arr:length out) (* 12 count))\n                 (== (arr:length reports) count))\n      (return EllipseBadSize))\n    (unless (all-finite? angles)",
     "(== (arr:length out) (* 12 count))\n                 (== (arr:length reports) count))\n      (return EllipseBadSize))\n    (unless (all-finite? senses)"),
    (SOURCE, "an angle with nothing to give left with what was there before",
     "      (arr:set! out (+ (* width i) k) math:nan))",
     "      (arr:set! out (+ (* width i) k) (arr:aref out (+ (* width i) k))))"),
]
