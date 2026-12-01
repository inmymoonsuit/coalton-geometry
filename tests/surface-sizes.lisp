;;;; The surface module at every size, against the promises of docs/surface.md. A difference of two points is taken
;;;; as the doubles give it, as the contract states its promises, and everything after it in rational numbers with
;;;; each root enclosed to 2^-200. Every number written is held to its bound, the worst of each kind is kept, and a
;;;; report is held to what the exact numbers allow: many nearest only for a point within the promise of an axis, not
;;;; held only where a number of the answer is past the top of the format.

(in-package #:coalton-geometry/tests)

(defparameter *surface-eps* (expt 2 -48) "The unit of every promise of the module.")
(defparameter *surface-least* (* 8 *half-least*) "What the roundings of one answer may cost among the smallest numbers.")

(defstruct surface-record (reports (make-hash-table)) (ratios (make-measure-record)))

(defun surface-count (record report) (incf (gethash report (surface-record-reports record) 0)) report)

(defun surface-written (label out record what k exact bound)
  "Place K against its exact value, within BOUND; or, with no bound, a number all the same."
  (if bound
      (measure-hold label 0 what (aref out k) exact bound (surface-record-ratios record))
      (assert (basis-finite-p (aref out k)) () "~A, ~A: ~S is written as given." label what (aref out k))))

(defun surface-finish (label kind out report record wanted distance distance-bound nearest nearest-bound normal normal-bound)
  "The answer against what it is to be. NEAREST and NORMAL are three rationals each, or nil for places written as
not numbers; a bound of nil is a promise that says nothing, where only a number is asked for. A report of not held is
taken only where a number of the answer is past the top of the format."
  (when (= report surface:surface-not-held)
    (assert (apply #'past-the-top-p distance (or nearest '(0))) () "~A: not held, and every number of the answer can be: ~S." label
            (float distance 1d0))
    (assert (measure-nans-p out 0 0 7))
    (return-from surface-finish (surface-count record report)))
  (assert (= report wanted) () "~A: report ~D, and ~D was to be." label report wanted)
  (let ((name (string-downcase (symbol-name kind))))
    (surface-written label out record (format nil "~A, distance" name) 0 distance distance-bound)
    (if nearest
        (loop :for q :in nearest :for k :from 1
              :do (surface-written label out record (format nil "~A, nearest point" name) k q
                                   (and nearest-bound (+ nearest-bound (half-a-place (aref out k))))))
        (assert (measure-nans-p out 0 1 4) () "~A: a nearest point is written under report ~D." label report))
    (if normal
        (loop :for n :in normal :for k :from 4
              :do (surface-written label out record (format nil "~A, direction" name) k n normal-bound))
        (assert (measure-nans-p out 0 4 7) () "~A: a direction is written under report ~D." label report)))
  (surface-count record report))

(defun surface-upright (label kind out report unit lean radius)
  "Under given, however poorly the direction from the axis is known: the direction written is of length one, a
cylinder's is across the axis and a cone's leans from it by the sine of its half angle; and a circle's nearest point
is in the circle's plane, to the roundings of its own numbers."
  (when (= report surface:surface-given)
    (let ((normal (rationals-of out 4 3)) (eps *surface-eps*))
      (assert (<= (abs (- (exact-dot normal normal) 1)) (* 4 eps)) () "~A: a direction of length ~E." label
              (sqrt (float (exact-dot normal normal) 1d0)))
      (ecase kind
        (:cylinder (assert (<= (abs (exact-dot normal unit)) (* 4 eps)) () "~A: a normal ~E along its axis." label
                           (float (exact-dot normal unit) 1d0)))
        (:cone (assert (<= (abs (+ (exact-dot normal unit) lean)) (* 4 eps)) () "~A: a normal ~E along its axis, and ~E was to be."
                       label (float (exact-dot normal unit) 1d0) (float (- lean) 1d0)))
        (:circle nil)))
    (when (eq kind :circle)
      (let ((from (mapcar #'- (rationals-of out 1 3) lean)))
        (assert (<= (abs (exact-dot from unit))
                    (+ (* 4 *surface-eps* radius) (* 2 (reduce #'+ (mapcar #'half-a-place (doubles-of out 1 3)))) *surface-least*))
                () "~A: a nearest point ~E off the circle's plane." label (float (exact-dot from unit) 1d0))))))

(defun surface-loose (bound)
  "A bound on a direction, or nil where it is one or more and says nothing."
  (and bound (< bound 1) bound))

(defun surface-check (label kind call point surface record)
  "One point against one surface, as lists of doubles: every number written and its report, held."
  (multiple-value-bind (out reports) (surface-run call (list (apply #'doubles point) (apply #'doubles surface)) 1)
    (let* ((report (aref reports 0)) (origin (subseq surface 0 3))
           (direction (unless (eq kind :sphere) (mapcar #'rational (subseq surface 3 6))))
           (radius (case kind (:sphere (rational (fourth surface))) (:cone nil) (t (rational (seventh surface)))))
           (offset (mapcar #'- point origin)) (eps *surface-eps*) (least *surface-least*))
      (flet ((blank (wanted what)
               (measure-blank label 0 out 0 7 report wanted what)
               (return-from surface-check (surface-count record report))))
        (when (and direction (every #'zerop direction)) (blank surface:surface-no-direction "no direction"))
        (when (and radius (< radius 0)) (blank surface:surface-no-surface "a radius below nothing"))
        (when (and (eq kind :cone) (not (and (> (seventh surface) 0) (> (eighth surface) 0))))
          (blank surface:surface-no-surface "no half angle"))
        (when (notevery #'basis-finite-p offset) (blank surface:surface-not-held "an offset too large")))
      (let* ((offset (mapcar #'rational offset)) (origin (mapcar #'rational origin))
             (reach (surface-root (exact-dot offset offset))))
        (flet ((finish (wanted distance distance-bound nearest nearest-bound normal normal-bound)
                 (surface-finish label kind out report record wanted distance distance-bound nearest nearest-bound normal normal-bound)))
          (if (eq kind :sphere)
              (if (zerop reach)
                  (finish surface:surface-many-nearest (- radius) 0 nil nil nil nil)
                  (let ((normal (mapcar (lambda (r) (/ r reach)) offset)))
                    (finish surface:surface-given (- reach radius) (+ (* eps (+ reach radius)) least)
                            (mapcar (lambda (c n) (+ c (* radius n))) origin normal) (+ (* eps radius) least) normal eps)))
              (multiple-value-bind (height radial unit outward) (surface-frame offset '(0 0 0) direction)
                (let* ((near (<= radial (* eps reach)))
                       ;; How well the direction from the axis is known: as the offset is long beside it.
                       (turn (unless (zerop radial) (* eps (/ reach radial))))
                       (outward (or outward '(0 0 0))))
                  (ecase kind
                    (:cylinder
                     (if (= report surface:surface-many-nearest)
                         (progn (assert near () "~A: many nearest, ~E from the axis of an offset of ~E." label (float radial 1d0) (float reach 1d0))
                                (finish surface:surface-many-nearest (- radial radius) (+ (* eps (+ reach radius)) least) nil nil nil nil))
                         (prog1 (finish surface:surface-given (- radial radius) (+ (* eps (+ reach radius)) least)
                                        (mapcar (lambda (p u e) (+ p (* height u) (* radius e))) origin unit outward)
                                        (and (surface-loose turn) (+ (* eps reach) (* radius turn) least))
                                        outward (surface-loose turn))
                           (surface-upright label kind out report unit nil nil))))
                    (:cone
                     (let* ((pair (surface-root (+ (expt (rational (seventh surface)) 2) (expt (rational (eighth surface)) 2))))
                            (c (/ (rational (seventh surface)) pair)) (s (/ (rational (eighth surface)) pair))
                            (along (+ (* c height) (* s radial))) (off (- (* c radial) (* s height))))
                       (cond
                         ((= report surface:surface-at-apex)
                          (assert (<= along (* 2 eps reach)) () "~A: at the apex, ~E along the side of an offset of ~E." label
                                  (float along 1d0) (float reach 1d0))
                          (assert (equal (doubles-of out 1 3) (subseq surface 0 3)) () "~A: the apex is written as ~S." label (doubles-of out 1 3))
                          (surface-finish label kind out report record surface:surface-at-apex (if (> along 0) off reach)
                                          (+ (* 4 eps reach) least) origin 0 nil nil))
                         ((= report surface:surface-many-nearest)
                          (assert (and near (> height 0)) () "~A: many nearest, ~E from the axis of an offset of ~E." label
                                  (float radial 1d0) (float reach 1d0))
                          (finish surface:surface-many-nearest off (+ (* 2 eps reach) least) nil nil nil nil))
                         ;; Not held behind the apex: it is the distance from the apex that is to be past the top.
                         ((and (= report surface:surface-not-held) (<= along 0))
                          (surface-finish label kind out report record surface:surface-at-apex reach nil origin 0 nil nil))
                         (t
                          (assert (or (/= report surface:surface-given) (>= along (* -2 eps reach))) ()
                                  "~A: given, behind the apex by ~E of its offset." label (float (/ along reach) 1d0))
                          (let ((turn (and turn (+ eps turn))))
                            (prog1 (finish surface:surface-given off (+ (* 4 eps reach) least)
                                           (mapcar (lambda (p u e) (+ p (* (max along 0) (+ (* c u) (* s e))))) origin unit outward)
                                           (and (surface-loose turn) (+ (* 4 eps reach) (* 2 reach turn) least))
                                           (mapcar (lambda (u e) (- (* c e) (* s u))) unit outward) (surface-loose turn))
                              (surface-upright label kind out report unit s nil)))))))
                    (:circle
                     (cond
                       ((zerop radius)
                        (if (zerop reach)
                            (finish surface:surface-on-curve 0 0 origin 0 nil nil)
                            (finish surface:surface-given reach (+ (* eps reach) least) origin 0
                                    (mapcar (lambda (r) (/ r reach)) offset) eps)))
                       ((= report surface:surface-many-nearest)
                        (assert near () "~A: many nearest, ~E from the axis of an offset of ~E." label (float radial 1d0) (float reach 1d0))
                        (finish surface:surface-many-nearest
                                (surface-root (+ (expt (- radial radius) 2) (expt height 2))) (+ (* 2 eps (+ reach radius)) least)
                                nil nil nil nil))
                       (t
                        (let* ((from (mapcar (lambda (r e) (- r (* radius e))) offset outward))
                               ;; The distance has no direction in it, and is known where the nearest point is not.
                               (long (surface-root (+ (expt (- radial radius) 2) (expt height 2))))
                               (nearest (mapcar (lambda (p e) (+ p (* radius e))) origin outward))
                               (nearest-bound (and (surface-loose turn) (+ (* radius turn) least)))
                               (width (* 2 eps (+ reach radius))))
                          (if (= report surface:surface-on-curve)
                              (progn (assert (<= long width) () "~A: on the curve, ~E from it." label (float long 1d0))
                                     (finish surface:surface-on-curve 0 0 nearest nearest-bound nil nil))
                              (prog1 (finish surface:surface-given long (+ width least) nearest nearest-bound
                                             (if (zerop long) '(0 0 0) (mapcar (lambda (f) (/ f long)) from))
                                             (and turn (not (zerop long)) (surface-loose (+ eps turn (/ width long)))))
                                (surface-upright label kind out report unit origin radius))))))))))))))))

(defun surface-all (label point origin direction radius pair record)
  "The four surfaces through one origin, against one point. A radius scaled past the top of the format is no input,
and is left out."
  (when (basis-finite-p radius)
    (surface-check label :sphere #'sc:point-sphere-code point (append origin (list radius)) record)
    (surface-check label :cylinder #'sc:point-cylinder-code point (append origin direction (list radius)) record)
    (surface-check label :cone #'sc:point-cone-code point (append origin direction pair) record)
    (surface-check label :circle #'sc:point-circle-code point (append origin direction (list radius)) record)))

(defun surface-times (numbers k)
  "Each number times 2^k, as the doubles round it."
  (mapcar (lambda (x) (* x (scale-float 1d0 k))) numbers))

(defun surface-family (record)
  "Every size from the smallest number there is to the top of the format; axes of every length; radii of nothing,
of a hair and far larger than the offset; points a hair apart far from nothing; and points on and beside an axis."
  (let ((problems 0))
    (dotimes (problem 12)
      (let* ((point (measure-triple 1d0)) (origin (measure-triple 1d0)) (direction (measure-triple 1d0))
             (radius (abs (measure-number 1d0))) (angle (* 1.5d0 (/ (1+ (basis-random 99)) 100d0)))
             (pair (list (cos angle) (sin angle))))
        (assert (notevery #'zerop direction))
        ;; Every length at every size.
        (dolist (k '(-1074 -1073 -1070 -1022 -600 -30 0 30 600 1000 1021 1023))
          (dolist (factor (list 1d0 0d0 (scale-float 1d0 20) (scale-float 1d0 -20)))
            (surface-all (format nil "sizes ~D at 2^~D" problem k) (surface-times point k) (surface-times origin k) direction
                         (first (surface-times (list (* radius factor)) k)) pair record)
            (incf problems)))
        ;; An axis and a pair of every length.
        (dolist (j '(-1074 -1073 -700 700 1023))
          (surface-all (format nil "axis ~D at 2^~D" problem j) point origin (surface-times direction j) radius
                       (surface-times pair (max j -1022)) record)
          (incf problems))
        ;; A hair apart, far from nothing.
        (dolist (far '(20 40 52))
          (let ((origin (surface-times origin far)))
            (surface-all (format nil "a hair apart ~D at 2^~D" problem far)
                         (mapcar (lambda (p o) (+ o (* p 1d-3))) point origin) origin direction (* radius 1d-3) pair record)
            (incf problems)))
        ;; On and beside an axis: along the axis as the doubles give it, and a step of every size off it. An axis
        ;; no double holds, one along a coordinate, and one of whole numbers.
        (dolist (axis (list direction '(0d0 0d0 3d0) '(2d0 2d0 1d0)))
          (dolist (along (list (measure-number 4d0) -2.5d0))
            (let ((on (mapcar (lambda (o d) (+ o (* along d))) origin axis)))
              (dolist (m '(nil 0 10 30 45 50 52 54 60))
                (surface-all (format nil "beside an axis ~D, 2^-~D" problem m)
                             (if m (mapcar (lambda (p s) (+ p (* s (scale-float 1d0 (- m))))) on (measure-triple 1d0)) on)
                             origin axis radius pair record)
                (incf problems)))))
        ;; The surface's own point.
        (surface-all (format nil "its own point ~D" problem) origin origin direction radius pair record)
        (incf problems)))
    ;; A point of the surface, at every size, and beside it by a step of every size: on a sphere, a cylinder and a
    ;; circle of radius a half about (1, 2, 3) across the third axis. The cone is by the way.
    (dolist (k '(-1074 -1073 -1022 -300 0 300 1021))
      (dolist (m '(nil 20 40 52 53 60))
        (surface-all (format nil "a point of the surface at 2^~D, 2^-~D" k m)
                     (surface-times (if m (list (+ 1.5d0 (scale-float 1d0 (- m))) 2d0 (- 3d0 (scale-float 1d0 (- m)))) '(1.5d0 2d0 3d0)) k)
                     (surface-times '(1d0 2d0 3d0) k) '(0d0 0d0 3d0) (first (surface-times '(0.5d0) k)) '(0.6d0 0.8d0) record)
        (incf problems)))
    ;; At the top of the format, where a sum or a product on the way is past it and the answer is not: an offset
    ;; longer than any number under a radius that brings the distance back; a nearest point whose three parts are
    ;; not past the top together though two of them are; and a nearest point that is past it.
    (let ((top most-positive-double-float) (lean (sqrt 0.5d0)))
      (flet ((of (&rest parts) (mapcar (lambda (part) (* part top)) parts)))
        (surface-all "an offset past the top" (of 0.8d0 0.8d0 0.8d0) '(0d0 0d0 0d0) '(0d0 0d0 1d0) (* 0.9d0 top) '(0.6d0 0.8d0) record)
        (surface-all "a nearest point of parts past the top" (of -0.13d0 0.13d0 0d0) (of -0.9d0 -0.5d0 0d0) (list lean lean 0d0)
                     (* 0.85d0 top) '(0.6d0 0.8d0) record)
        (surface-all "a nearest point past the top" (of 0.95d0 0d0 0d0) (of 0.9d0 0d0 0d0) '(0d0 0d0 1d0) (* 0.5d0 top) '(0.6d0 0.8d0) record)
        (incf problems 3)))
    ;; On an axis whose numbers are one number, or one and its negative: what the arithmetic leaves of a point on it
    ;; is then along the axis exactly, and is no part across it. And beside each, by a step of every size.
    (dolist (axis '((1d0 1d0 0d0) (1d0 1d0 1d0) (1d0 -1d0 0d0) (3d0 3d0 0d0) (0d0 -7d0 7d0) (-1d0 -1d0 1d0)))
      (dolist (along '(1d0 2.5d0 -4d0 0.375d0 1d10))
        (dolist (m '(nil 30 52 60))
          (surface-all (format nil "on an even axis ~S, ~S along, 2^-~D" axis along m)
                       (mapcar (lambda (o d s) (+ o (* along d) (if m (* s (scale-float 1d0 (- m))) 0d0))) '(1d0 2d0 3d0) axis '(1d0 -0.5d0 0.25d0))
                       '(1d0 2d0 3d0) axis 0.75d0 '(0.6d0 0.8d0) record)
          (incf problems))))
    ;; What the review of the module found. At the top of the format: a cylinder's nearest point whose part along
    ;; the axis is past the top by itself, and a cone's whose part from the apex is, where the point is not. And a
    ;; cone whose cosine or sine is nothing once its pair is of length one, on its axis and off it.
    (let* ((top most-positive-double-float) (half (* 0.5d0 top)) (eighth (* 0.125d0 top)))
      (surface-all "a part along an axis past the top" (list 0d0 (- half) (- top)) '(0d0 0d0 0d0) '(0d0 5d0 12d0) eighth '(3d0 1d0) record)
      (surface-all "a part along an axis past the top, between two far points" (list half half half) (list (- half) (- half) (- half))
                   '(1d0 0.1d0 0.1d0) half '(1d0 1d0) record)
      (surface-all "a part from an apex past the top" (list half half 0d0) (list 0d0 (- half) 0d0) '(0d0 1d0 0d0) eighth '(4d0 1d0) record)
      (surface-all "a part from an apex past the top, between two far points" (list half half 0d0) (list (- half) (- half) 0d0)
                   '(1d0 0.9d0 0d0) eighth '(1d0 1d0) record)
      (incf problems 4))
    (dolist (pair (list '(1d-300 1d30) (list least-positive-double-float 2d0) (list least-positive-double-float 1d0)
                        (list (* 3 least-positive-double-float) 4d0) '(1d-170 1d170) '(1d30 1d-300) '(1d170 1d-170)
                        (list 1d0 least-positive-double-float)))
      (dolist (case '(((0d0 0d0 2d0) (0d0 0d0 1d0)) ((1d-300 0d0 2d0) (0d0 0d0 1d0)) ((1d0 0d0 2d0) (0d0 0d0 1d0))
                      ((0d0 0d0 -2d0) (0d0 0d0 1d0)) ((7d0 7d0 7d0) (1d0 1d0 1d0)) ((-7d0 -7d0 -7d0) (1d0 1d0 1d0))
                      ((7d0 7d0 6d0) (1d0 1d0 1d0))))
        (surface-check (format nil "a cone of pair ~S" pair) :cone #'sc:point-cone-code (first case)
                       (append '(0d0 0d0 0d0) (second case) pair) record)
        (incf problems)))
    ;; An offset among the smallest numbers under a radius of ordinary size: their ratio is past the top of the format.
    (dolist (radius '(1d0 3d0 1d-200))
      (surface-all "a hair from the middle of a surface" (surface-times '(1d0 0d0 2d0) -1074) '(0d0 0d0 0d0) '(0d0 0d0 3d0) radius
                   '(0.6d0 0.8d0) record)
      (incf problems))
    problems))

(defun surface-allocation-tests ()
  (let* ((points (doubles 1d0 2d0 3d0 0d0 0d0 0d0 4d0 -1d0 2d0 1d0 1d0 1d0))
         (spheres (doubles 0d0 0d0 0d0 2d0 0d0 0d0 0d0 1d0 1d0 1d0 1d0 -1d0 5d0 1d0 1d0 0.5d0))
         (sevens (doubles 0d0 0d0 0d0 1d0 1d0 0d0 2d0 0d0 0d0 0d0 0d0 0d0 0d0 1d0 1d0 1d0 1d0 0d0 2d0 -3d0 1d0 1d0 1d0 2d0 0d0 0d0 1d0 0d0))
         (cones (doubles 0d0 0d0 0d0 1d0 1d0 0d0 0.8d0 0.6d0 0d0 0d0 0d0 0d0 0d0 0d0 0.8d0 0.6d0 1d0 1d0 1d0 0d0 2d0 -3d0 0.6d0 0.8d0
                         1d0 1d0 2d0 0d0 0d0 1d0 3d0 3d0))
         (tally (indices 0)) (out (basis-sentinel 28)) (reports (rotation-reports 4))
         (bytes (list (bytes-a-call (lambda (rounds) (sc:point-sphere-loop points spheres out reports tally rounds)) 20000)
                      (bytes-a-call (lambda (rounds) (sc:point-cylinder-loop points sevens out reports tally rounds)) 20000)
                      (bytes-a-call (lambda (rounds) (sc:point-cone-loop points cones out reports tally rounds)) 20000)
                      (bytes-a-call (lambda (rounds) (sc:point-circle-loop points sevens out reports tally rounds)) 20000))))
    (assert (every #'zerop bytes) () "The four calls allocate ~S bytes a call of 4." bytes)
    (assert (= 0 (aref tally 0)))
    (format t "SURFACE-ALLOCATION-PASS ~{~D~^, ~} bytes a call of 4~%" bytes)))

(defun run-surface-size-tests ()
  (let* ((record (make-surface-record)) (problems (surface-family record)) (reports (surface-record-reports record)))
    (flet ((reached (report) (gethash report reports 0)))
      (assert (every (lambda (report) (plusp (reached report))) '(0 1 4 5 6)) ()
              "A kind of answer was never reached: ~S." (loop :for report :below 7 :collect (reached report)))
      (format t "SURFACE-SIZES-PASS problems=~D given=~D not-held=~D many-nearest=~D at-an-apex=~D on-the-curve=~D~%"
              problems (reached 0) (reached 1) (reached 4) (reached 5) (reached 6)))
    (let* ((ratios (measure-record-ratios (surface-record-ratios record)))
           (kinds (sort (loop :for kind :being :the :hash-keys :of ratios :collect kind) #'string<)))
      (dolist (kind kinds)
        (format t "SURFACE-BOUND ~A: worst-error=~,3F of its bound~%" kind (float (gethash kind ratios) 1d0)))))
  (surface-allocation-tests))
