"""Planted defects for the second fix batch: a held foot walked for past a fold.

    python tools/plants.py tests/plants/fixes2.py

Each is one edit to the source that a reader could make by mistake and that still compiles. Each is
applied alone and must be noticed by the checks.

The first is the defect itself, put back: where no step can be taken the answer is unresolved, and the
fold that the walk has come to is not asked for. The second asks for it as though the walk had not
begun, where a slope beyond its error of the wrong sign ends the stretch at once with no bound: here
the slope has the right sign, and an end written at once is an end that is not there.
"""

SOURCE = "src/conic/ellipse.ct"

PASS_MARKS = ("CONIC-ELLIPSE-HELD-KNOWN-PASS", "CONIC-ELLIPSE-HELD-FOLDS-PASS", "CONIC-ELLIPSE-HELD-REFUSALS-PASS",
              "CONIC-ELLIPSE-HELD-PASS", "CONIC-ELLIPSE-HELD-BATCH-PASS", "CONIC-ELLIPSE-FOLLOW-PASS",
              "CHECK-PASS safety=1")

TESTS = ("run-held-foot-tests",)

PLANTS = [
    (SOURCE, 'a step that cannot be taken answered as unresolved, the fold not asked for',
     '            (fold-end! store i at False out reports)\n            (arr:set! state s-done 1))',
     '            (write-held! store i held-unresolved at 0.0d0 out reports)\n            (arr:set! state s-done 1))'),
    (SOURCE, 'the fold asked for as though the walk had not begun',
     '            (fold-end! store i at False out reports)\n            (arr:set! state s-done 1))',
     '            (fold-end! store i at True out reports)\n            (arr:set! state s-done 1))'),
    (SOURCE, 'a foot within half a last place mistaken for a fold where no step can be taken',
     '      ((and (not first) (> (abs de) (* e0 kept-up)) (foot-enclosed? store gain))\n       (write-held! store i held-foot angle (arr:aref num n-bound) out reports))',
     '      ((and (not first) (< (abs de) 0.0d0) (foot-enclosed? store gain))\n       (write-held! store i held-foot angle (arr:aref num n-bound) out reports))'),
    (SOURCE, 'a fold behind the angle given enclosed where no step can be taken',
     '      ((and (> (abs de) (* e0 kept-up))\n            (not (and (== (> e 0.0d0) (> dde 0.0d0))\n                      (> (- (abs e) e0) (* (* (+ (abs de) e0) reach) kept-up)))))\n       (write-held! store i held-unresolved angle 0.0d0 out reports))',
     '      ((and (< (abs de) 0.0d0)\n            (not (and (== (> e 0.0d0) (> dde 0.0d0))\n                      (> (- (abs e) e0) (* (* (+ (abs de) e0) reach) kept-up)))))\n       (write-held! store i held-unresolved angle 0.0d0 out reports))'),
    (SOURCE, 'm3 doubled before its root is taken',
     '         (let part = (* 2.0d0 (* (sqrt (* 0.5d0 m3)) (sqrt gain))))',
     '         (let part = (* (sqrt (* 2.0d0 m3)) (sqrt gain)))'),
    (SOURCE, 'the blended pair squared before it is scaled',
     '    (let scale = (max (max (abs c1) (abs s1)) (max (abs c2) (abs s2))))',
     '    (let scale = (+ 1.0d0 (* 0.0d0 (+ (+ (abs c1) (abs s1)) (+ (abs c2) (abs s2))))))'),
]
