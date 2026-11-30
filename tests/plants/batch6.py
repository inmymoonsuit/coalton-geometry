"""Planted defects for a foot followed on an ellipse, from one state and along a segment of states.

    python tools/plants.py tests/plants/batch6.py

Each is one edit to the source of held-foot! or follow-foot! that a reader could make by mistake
and that still compiles. Each is applied alone and must be noticed by the checks.

One was planted, missed twice, and taken out: a stretch of a segment certified with nothing, in
the slope's own margin, for how the slope changes with the state. It makes no report false: a
segment can pass from not certified to certified, and a foot still persists wherever the planted
source says one does. The argument is the reviewer's. Write g' for the gain without the change D.
The test at the window's ends still carries D, and from it D < g'^2 / (4 M2) <= g' / 4. The slope
falls by no more than M2 for each unit of angle, so across a window of half-width r' it is at least
g' - D - M2 h at h from the middle, and integrating that across the window gives a change of at
least r' (3 g' / 4 - D) >= r' g' / 2, which is more than the window's ends need. A flat bound of
half the slope would give only half of that, and is not the argument. The last bound, which is
divided by the planted slope, can be understated by up to two; that it has room is measured and
not derived: the reviewer's worst error was 0.235 of the bound written on the clean source, and
0.035 under the plant.
"""

SOURCE = "src/conic/ellipse.ct"

PASS_MARKS = ("CONIC-ELLIPSE-PASS", "CONIC-ELLIPSE-HELD-KNOWN-PASS", "CONIC-ELLIPSE-HELD-REFUSALS-PASS",
              "CONIC-ELLIPSE-HELD-PASS", "CONIC-ELLIPSE-HELD-BATCH-PASS", "CONIC-ELLIPSE-FOLLOW-PASS",
              "ALIASING-ROSTER-PASS", "SCALE-SWEEP-PASS", "CHECK-PASS safety=1")

PLANTS = [
    (SOURCE, "a least foot walked to as a greatest is, and a greatest as a least",
     "    (let wanted = (if (== (arr:aref kinds i) kind-least) -1.0d0 1.0d0))\n    (arr:set! num n-at (arr:aref froms i))",
     "    (let wanted = (if (== (arr:aref kinds i) kind-least) 1.0d0 -1.0d0))\n    (arr:set! num n-at (arr:aref froms i))"),
    (SOURCE, "the walk taken away from the foot",
     "         (let toward = (if (== (> e 0.0d0) (> de 0.0d0)) -1.0d0 1.0d0))",
     "         (let toward = (if (== (> e 0.0d0) (> de 0.0d0)) 1.0d0 -1.0d0))"),
    (SOURCE, "the way to the foot taken from a product that underflows",
     "         (let toward = (if (== (> e 0.0d0) (> de 0.0d0)) -1.0d0 1.0d0))",
     "         (let toward = (if (> (* e de) 0.0d0) -1.0d0 1.0d0))"),
    (SOURCE, "a step of the walk with nothing for how the slope falls toward a fold",
     "(if (< (* toward (* wanted dde)) 0.0d0) (abs dde) 0.0d0)",
     "(if (< (* toward (* wanted dde)) 0.0d0) (* 0.0d0 (abs dde)) 0.0d0)"),
    (SOURCE, "a stretch that ends where it is asked reported as nothing shown",
     "       (write-held! store i held-locus-end angle 0.0d0 out reports))",
     "       (write-held! store i held-unresolved angle 0.0d0 out reports))"),
    (SOURCE, "a fold enclosed whatever the slope's own rate of change",
     "      ((and (> steep 0.0d0) (<= (* (* (arr:aref num n-m3) reach) kept-up) steep) (finite? reach))",
     "      ((and (> steep 0.0d0) (finite? reach))"),
    (SOURCE, "the walk carried on past the foot",
     "              ((and (> (abs e-next) (* e0 kept-up)) (== (> e-next 0.0d0) (> e 0.0d0)))",
     "              ((and (> (abs e-next) (* e0 kept-up)) (== (> e-next 0.0d0) (> e-next 0.0d0)))"),
    (SOURCE, "the bracket of the foot searched from the wrong end's sign",
     "               (narrow-angle! store (if (== (> e 0.0d0) (< at next)) 1.0d0 -1.0d0))",
     "               (narrow-angle! store (if (== (> e 0.0d0) (< at next)) -1.0d0 1.0d0))"),
    (SOURCE, "more angles accepted than there are points",
     "                 (== (arr:length froms) count)",
     "                 (>= (arr:length froms) count)"),
    (SOURCE, "the reports allowed to be the array of kinds",
     '(unsafe-pointer-eq? reports kinds))\n      (throw (EllipseOutputAliased "A foot followed is written over the ellipse',
     '(and False (unsafe-pointer-eq? reports kinds)))\n      (throw (EllipseOutputAliased "A foot followed is written over the ellipse'),
    (SOURCE, "a foot's position turned the wrong way",
     "(+ (arr:aref num n-cx) (- (* (arr:aref num n-cosr) along) (* (arr:aref num n-sinr) across)))",
     "(+ (arr:aref num n-cx) (+ (* (arr:aref num n-cosr) along) (* (arr:aref num n-sinr) across)))"),
    (SOURCE, "a stretch certified with nothing for how the equation changes with the state",
     "         (let short = (* (+ (+ (abs e) e0) spread) kept-up))",
     "         (let short = (* (+ (abs e) e0) kept-up))"),
    (SOURCE, "the bending over a stretch taken to be the bending at its first state",
     "         (let m2seg = (+ (arr:aref num n-m2seg) (* 2.0d0 e0)))",
     "         (let m2seg = (+ (arr:aref num n-m2) (* 2.0d0 e0)))"),
    (SOURCE, "the follow begun at the angle given, not at the foot walked to from it",
     "    (arr:set! num n-at (arr:aref out (* 5 i)))",
     "    (arr:set! num n-at (arr:aref angles i))"),
    (SOURCE, "a cosine and sine refused only where they are both exactly zero on the way",
     "    (not (> (+ (* u u) (* v v)) (* margin most))))",
     "    (not (> (+ (* u u) (* v v)) (* 0.0d0 most))))"),
    (SOURCE, "a state blended the wrong way from the first",
     "    (if (>= tau 1.0d0) second (+ first (* tau (- second first)))))",
     "    (if (>= tau 1.0d0) second (+ first (* tau (- first second)))))"),
    (SOURCE, "a number taken to stand still over a stretch",
     "    (+ (+ (* 0.5d0 (abs (- high low))) (* #.(cl:scale-float 1d0 -49) (+ (abs low) (abs high)))) tiny))",
     "    (+ (+ (* 0.0d0 (abs (- high low))) (* #.(cl:scale-float 1d0 -49) (+ (abs low) (abs high)))) tiny))"),
    (SOURCE, "the second ellipse's rotation not looked at",
     "    (let second = (load-ellipse! store to))\n    (unless (== second EllipseSuccess)\n      (return second))",
     "    (let second = (load-ellipse! store from))\n    (unless (== second EllipseSuccess)\n      (return second))"),
    (SOURCE, "the foot of a stretch searched for with the last stretch's loop still marked ended",
     "    (arr:set! state s-narrowed 0)",
     "    (arr:set! state s-narrowed (arr:aref state s-narrowed))"),
]
