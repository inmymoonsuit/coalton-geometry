;;;; A foot followed from where it was, against docs/conic-ellipse.md. Each answer is held in rational intervals, as
;;;; the feet are: a foot by a root of its kind inside its enclosure, an end by a root of the slope inside its own, and
;;;; both by the slope keeping its sign and the equation its own from the angle given to the answer. And each foot the
;;;; first call finds is followed from beside itself, and must be found again.

(in-package #:coalton-geometry/tests)

(defun ellipse-slope (frame angle)
  "The derivative of the foot equation at a rational angle, as an interval: alpha (cos^2 - sin^2) - beta cos - gamma sin."
  (destructuring-bind (alpha beta gamma &rest rest) frame
    (declare (ignore rest))
    (multiple-value-bind (sine cosine) (exact-sine-cosine angle)
      (iv- (iv- (iv* alpha (iv- (iv* cosine cosine) (iv* sine sine))) (iv* beta cosine)) (iv* gamma sine)))))

(defstruct held-record (points 0) (feet 0) (ends 0) (ends-at-once 0) (unresolved 0) (again 0))

(defun held-run (search conic points froms kinds step)
  (let* ((count (/ (length points) 2)) (out (basis-sentinel (* 5 count)))
         (reports (make-array count :element-type '(unsigned-byte 62) :initial-element 99))
         (code (ec:held-code search conic points froms kinds step out reports)))
    (assert (= 0 code) () "held-foot! was refused with ~D for ~S." code conic)
    (values out reports)))

(defun held-path-holds (label i frame wanted from to)
  "Between two rational angles, at 9 places, each brought to a multiple of 2^-40 so that its sine and cosine are
quick to sum, and brought toward the first so that none is past the second: the slope of the equation has the sign of the kind, and the equation the sign it has at the first of
them or none."
  (let ((first-sign (iv-sign (ellipse-equation frame from))))
    (dotimes (k 9)
      (let* ((angle (/ (funcall (if (> to from) #'floor #'ceiling) (* (+ from (* (- to from) (/ k 8))) (expt 2 40))) (expt 2 40)))
             (slope (iv-sign (ellipse-slope frame angle))) (value (iv-sign (ellipse-equation frame angle))))
        (assert (/= slope (- wanted)) () "~A, point ~D: at ~E on the way the slope has the wrong sign." label i
                (float angle 1d0))
        (assert (or (zerop first-sign) (/= value (- first-sign))) ()
                "~A, point ~D: the equation changes sign at ~E, before the answer." label i (float angle 1d0))))))

(defun held-check (label conic points froms kinds record &key (search (ellipse:make-feet-search 44 600)) (step 0d0))
  "Follow, and hold every answer to the exact equation. Returns the five numbers of each point and the reports."
  (multiple-value-bind (out reports) (held-run search conic points froms kinds step)
    (dotimes (i (/ (length points) 2))
      (incf (held-record-points record))
      (let* ((frame (ellipse-frame conic (subseq points (* 2 i) (* 2 (1+ i)))))
             (from (rational (aref froms i))) (kind (aref kinds i))
             (wanted (if (= kind ellipse:kind-least) -1 1))
             (report (aref reports i)) (angle (aref out (* 5 i))) (bound (aref out (1+ (* 5 i)))))
        (cond
          ((= report ellipse:held-foot)
           (incf (held-record-feet record))
           (assert (and (basis-finite-p angle) (basis-finite-p bound) (>= bound 0)))
           (assert (and (ellipse-sign-within frame (rational angle) (rational bound) -1 (- wanted))
                        (ellipse-sign-within frame (rational angle) (rational bound) 1 wanted))
                   () "~A, point ~D: no root of kind ~D is shown inside the enclosure of half-width ~S about ~S." label i
                   kind bound angle)
           (let ((side (signum (- (rational angle) from))))
             (when (> (abs (- (rational angle) from)) (rational bound))
               (held-path-holds label i frame wanted from (- (rational angle) (* side (rational bound))))))
           ;; The position and the distance are those of the angle written.
           (multiple-value-bind (sine cosine) (exact-sine-cosine (rational angle))
             (let* ((u (* (rational (aref conic 2)) (car cosine))) (v (* (rational (aref conic 3)) (car sine)))
                    (cr (rational (aref conic 4))) (sr (rational (aref conic 5)))
                    (x (+ (rational (aref conic 0)) (- (* cr u) (* sr v))))
                    (y (+ (rational (aref conic 1)) (+ (* sr u) (* cr v))))
                    (slack (* 1/1000000000 (+ 1 (abs x) (abs y)))))
               (assert (and (<= (abs (- (rational (aref out (+ (* 5 i) 2))) x)) slack)
                            (<= (abs (- (rational (aref out (+ (* 5 i) 3))) y)) slack))
                       () "~A, point ~D: its position is (~S ~S)." label i (aref out (+ (* 5 i) 2)) (aref out (+ (* 5 i) 3)))))
           (let ((square (ellipse-squared-distance frame (rational angle))) (d (rational (aref out (+ (* 5 i) 4)))))
             (assert (<= (abs (- (* d d) (car square))) (* 1/1000000 (+ 1 (car square)))) ()
                     "~A, point ~D: distance ~S, and its square is exactly ~E." label i (aref out (+ (* 5 i) 4))
                     (float (car square) 1d0))))
          ((= report ellipse:held-locus-end)
           (incf (held-record-ends record))
           (cond
             ((and (zerop bound) (= (rational angle) from))
              (incf (held-record-ends-at-once record))
              (assert (= (iv-sign (ellipse-slope frame from)) (- wanted)) ()
                      "~A, point ~D: an end at the angle given, where the slope has the sign of the kind." label i))
             (t
              ;; The slope passes through zero inside the enclosure: it has the kind's sign somewhere on one side of
              ;; the angle and not on the other.
              (flet ((sign-there (side sign)
                       (loop :for k :from 0 :to 80
                             :thereis (= sign (iv-sign (ellipse-slope frame (+ (rational angle)
                                                                              (* side (rational bound) (expt 2 (- k))))))))))
                (assert (or (and (sign-there -1 wanted) (sign-there 1 (- wanted)))
                            (and (sign-there 1 wanted) (sign-there -1 (- wanted))))
                        () "~A, point ~D: an end at ~S, and the slope does not pass through zero within ~S of it." label i
                        angle bound))
              (let ((side (signum (- (rational angle) from))))
                (when (> (abs (- (rational angle) from)) (rational bound))
                  (held-path-holds label i frame wanted from (- (rational angle) (* side (rational bound)))))))))
          (t
           (incf (held-record-unresolved record))
           (assert (every #'sb-ext:float-nan-p (subseq out (* 5 i) (* 5 (1+ i)))) ()
                   "~A, point ~D: report ~D, and a number was written." label i report)))))
    (values out reports)))

;;; ---- Answers known in advance ----------------------------------------------------------------

(defun held-cusp-tests (record)
  "At the cusp of the evolute as a double, (21/5, 0) on radii 5 and 2, the equation is exactly zero at the angle 0 and
its slope there is below zero by the rounding of 21/5: the least foot is at 0 and is the only one near. The slope
falls away as the square of the angle, so a slope shown at one angle is not the slope a little further on. A foot
written must have 0 inside its enclosure; where no slope can be shown over an enclosure, none is written. The same
with the point a little inside the cusp, where the feet are within 10^-6 of 0."
  (let ((flat (doubles 0d0 0d0 5d0 2d0 1d0 0d0)) (feet 0) (others 0))
    (dolist (case (list (list 4.2d0 0d0) (list (- 4.2d0 1d-12) 1d-6)))
      (destructuring-bind (x reach) case
        (dolist (from '(0.05d0 2.0944d0 0.4383d0 -2.0944d0 1d-3 -1d-3 1d-5 1d-7 0d0))
          (multiple-value-bind (out reports) (held-check "beside the cusp" flat (doubles x 0d0) (doubles from) (indices 1) record)
            (cond ((= (aref reports 0) ellipse:held-foot)
                   (incf feet)
                   (assert (<= (abs (aref out 0)) (+ (aref out 1) reach)) ()
                           "From ~S toward the cusp's foot at 0: a foot at ~S with bound ~S, which does not hold it."
                           from (aref out 0) (aref out 1)))
                  (t (incf others)))))))
    (assert (plusp others) () "Beside the cusp every answer was a foot: ~D." feet)
    (list feet others)))

(defun held-fold-tests (record)
  "Beside a fold, within the equation's error of it, away from the cusps. A point of the evolute is where two feet are
one; a hair to one side of it they are two, a hair apart, and a hair to the other they are none: the equation comes
within its error of nothing there and does not reach it, and its nearest roots are not real. Asked from an angle
beside the fold, the equation is within its error and its slope is small and still has a sign. A foot may be written
only where there is one: every foot written is held, by the exact equation, to have a root of its kind inside its
enclosure, and on the side with no feet none can be."
  (let ((feet 0) (others 0))
    (dolist (shape '((5d0 2d0) (2d0 3.5d0)))
      (destructuring-bind (a b) shape
        (dolist (parameter '(0.3d0 1.1d0 -0.8d0))
          (let* ((conic (doubles 0d0 0d0 a b 1d0 0d0)) (difference (- (* a a) (* b b)))
                 (ex (* (/ difference a) (expt (cos parameter) 3))) (ey (* (/ difference b) -1 (expt (sin parameter) 3)))
                 ;; Across the evolute is along the ellipse at that angle.
                 (tx (* -1 a (sin parameter))) (ty (* b (cos parameter))) (size (sqrt (+ (* tx tx) (* ty ty)))))
            (dolist (units '(-100 -10 -3 -1 0 1 3 10 100))
              (let ((point (doubles (+ ex (* units 2d-16 (/ tx size))) (+ ey (* units 2d-16 (/ ty size))))))
                (dolist (aside '(1d-9 -1d-9 1d-8 -1d-8 1d-7 -1d-7 1d-6 -1d-6))
                  (dolist (kind '(1 2))
                    (multiple-value-bind (out reports)
                        (held-check "beside a fold" conic point (doubles (+ parameter aside)) (indices kind) record)
                      (declare (ignore out))
                      (if (= (aref reports 0) ellipse:held-foot) (incf feet) (incf others)))))))))))
    (assert (and (plusp others) (> (+ feet others) 800)) () "Beside a fold: ~D feet and ~D other answers." feet others)
    (list feet others)))

(defun held-clean-fold-tests (record)
  "Past a fold that is not beside a cusp. A point a clear way to the side of the evolute with no feet there has, on
the stretch that ends at the fold, no foot to be walked to: the equation does not reach nothing, and its slope falls
away to nothing at the fold. The walk toward where a foot would be closes half of what is left to the fold at each
step, and the fold is where it stops: the end of the stretch, written with its bound. It is not unresolved, with any
work allowed, since the slope's own rate of change is far from nothing there and encloses it."
  ;; The case that was met, as its numbers were given: an ellipse off the axes, a point past its evolute, and a search
  ;; for a least foot from the far side of the fold.
  (let ((conic (doubles 1.5d0 -0.75d0 2.25d0 3.5d0 (cos -1.1d0) (sin -1.1d0)))
        (point (doubles 3.0564405665255863d0 -0.2944433894964167d0)))
    (dolist (from '(2.469619822332643d0 2.2d0 2d0))
      (multiple-value-bind (out reports)
          (held-check "past a fold, the case that was met" conic point (doubles from) (indices ellipse:kind-least) record
                      :search (ellipse:make-feet-search 52 2200))
        (assert (= (aref reports 0) ellipse:held-locus-end) () "Past a fold, from ~S: report ~D." from (aref reports 0))
        (assert (and (< (abs (- (aref out 0) 1.9881409209671244d0)) 1d-9) (< 0d0 (aref out 1) 1d-12)) ()
                "Past a fold, from ~S: an end at ~S within ~S." from (aref out 0) (aref out 1)))))
  ;; A family: points to either side of the evolute, a clear way and a little way, at parameters away from its
  ;; cusps; asked for each kind from angles to either side of the fold's. Every answer is a foot or an end, each held
  ;; to the exact equation by held-check; none is unresolved; and ends away from the angle given are among them.
  (let ((feet 0) (ends 0) (walked 0) (unresolved '()))
    (dolist (shape '((5d0 2d0) (2d0 3.5d0) (2.25d0 3.5d0)))
      (destructuring-bind (a b) shape
        (dolist (parameter '(0.35d0 0.7d0 1.15d0 -0.8d0 2d0 2.7d0 -2.4d0))
          (let* ((conic (doubles 0.5d0 -1d0 a b (cos 0.4d0) (sin 0.4d0))) (difference (- (* a a) (* b b)))
                 (ex (* (/ difference a) (expt (cos parameter) 3))) (ey (* (/ difference b) -1 (expt (sin parameter) 3)))
                 (tx (* -1 a (sin parameter))) (ty (* b (cos parameter))) (size (sqrt (+ (* tx tx) (* ty ty)))))
            (dolist (margin '(0.3d0 -0.3d0 0.05d0 -0.05d0 1d-3 -1d-3))
              ;; The point in the ellipse's own frame, then turned and moved with it.
              (let* ((u (+ ex (* margin (/ tx size)))) (v (+ ey (* margin (/ ty size))))
                     (point (doubles (+ 0.5d0 (- (* (cos 0.4d0) u) (* (sin 0.4d0) v))) (+ -1d0 (+ (* (sin 0.4d0) u) (* (cos 0.4d0) v))))))
                (dolist (aside '(0.15d0 -0.15d0 0.4d0 -0.4d0))
                  (dolist (kind (list ellipse:kind-least ellipse:kind-greatest))
                    (multiple-value-bind (out reports)
                        (held-check "past a fold" conic point (doubles (+ parameter aside)) (indices kind) record
                                    :search (ellipse:make-feet-search 52 2200))
                      (cond ((= (aref reports 0) ellipse:held-foot) (incf feet))
                            ((= (aref reports 0) ellipse:held-locus-end)
                             (incf ends)
                             (when (plusp (aref out 1)) (incf walked)))
                            (t (push (list a b parameter margin aside kind) unresolved))))))))))))
    (assert (null unresolved) () "Past a clean fold, ~D answers are unresolved; the first: ~S." (length unresolved) (first (last unresolved)))
    (assert (and (> feet 100) (> walked 100)) () "Past a clean fold: ~D feet, ~D ends, ~D of them walked to." feet ends walked)
    (format t "CONIC-ELLIPSE-HELD-FOLDS-PASS feet=~D ends=~D of-which-walked-to=~D unresolved=0~%" feet ends walked)))

(defun held-known-tests (record)
  (held-cusp-tests record)
  (held-fold-tests record)
  (let ((flat (doubles 0d0 0d0 5d0 2d0 1d0 0d0)) (point (doubles 6d0 3d0)))
    ;; From (6, 3) the ellipse has a least foot near 0.484 and a greatest near -3.024. From an angle on the least
    ;; foot's stretch the least foot is found, from either side; and from a whole number of turns on, that many on.
    (dolist (from '(0d0 0.3d0 0.9d0 1.2d0))
      (multiple-value-bind (out reports) (held-check "the least foot from (6, 3)" flat point (doubles from) (indices 1) record)
        (assert (and (= (aref reports 0) ellipse:held-foot) (<= (abs (- (aref out 0) 0.48403165758688704d0)) 1d-12)) ()
                "From ~S: report ~D at ~S." from (aref reports 0) (aref out 0))))
    (multiple-value-bind (out reports)
        (held-check "three turns on" flat point (doubles (+ 0.3d0 (* 6 pi))) (indices 1) record)
      (assert (and (= (aref reports 0) ellipse:held-foot) (<= (abs (- (aref out 0) 0.48403165758688704d0 (* 6 pi))) 1d-11))
              () "Three turns on: report ~D at ~S." (aref reports 0) (aref out 0)))
    ;; A foot near a fold on the inside of the evolute: at an angle many turns on that is a last place from the
    ;; foot, where the step to the foot is less than half a last place, the foot is enclosed and not mistaken for
    ;; the fold; and where m3 is above half the largest double, 2 m3 does not overflow and hide the foot.
    (let* ((param 0.35d0) (tx (* -5d0 (sin param))) (ty (* 2d0 (cos param))) (size (sqrt (+ (* tx tx) (* ty ty))))
           (px (+ (* 4.2d0 (expt (cos param) 3)) (* 1d-3 (/ tx size))))
           (py (+ (* -10.5d0 (expt (sin param) 3)) (* 1d-3 (/ ty size))))
           (inside (doubles px py px py))
           (scale (scale-float 0.7d0 509))
           (large-conic (doubles 0d0 0d0 (* 5d0 scale) (* 2d0 scale) 1d0 0d0))
           (large-point (doubles (* px scale) (* py scale) (* px scale) (* py scale))))
      (multiple-value-bind (out reports)
          (held-run (ellipse:make-feet-search 44 600) flat inside (doubles 50265.8483214769d0 (+ 0.355d0 (* 1d14 2d0 pi)))
                    (indices 1 1) 0d0)
        (assert (and (= (aref reports 0) ellipse:held-foot) (<= (aref out 1) 1d-11)) ()
                "Near a fold, many turns on: report ~D at ~S within ~S." (aref reports 0) (aref out 0) (aref out 1))
        (assert (= (aref reports 1) ellipse:held-unresolved) ()
                "A fold behind the angle given, where no step can be taken: report ~D." (aref reports 1)))
      (multiple-value-bind (out reports)
          (held-run (ellipse:make-feet-search 44 600) large-conic large-point (doubles 0.355d0 0.37d0) (indices 1 1) 0d0)
        (assert (and (every (lambda (r) (= r ellipse:held-foot)) reports)
                     (<= (abs (- (aref out 0) 0.3658640402073925d0)) 1d-11)
                     (<= (abs (- (aref out 5) 0.3658640402073925d0)) 1d-11))
                () "m3 above half the largest double: reports ~S, angles ~S and ~S." reports (aref out 0) (aref out 5))))
    ;; From beside the greatest foot a least foot is not to be had: the slope there has the other sign, and the
    ;; stretch ends where it is asked. A greatest foot is.
    (multiple-value-bind (out reports) (held-check "a least foot asked beside the greatest" flat point (doubles -3d0) (indices 1) record)
      (assert (and (= (aref reports 0) ellipse:held-locus-end) (= (aref out 0) -3d0) (zerop (aref out 1)))))
    (multiple-value-bind (out reports) (held-check "the greatest foot" flat point (doubles -3d0) (indices 2) record)
      (assert (and (= (aref reports 0) ellipse:held-foot) (<= (abs (- (aref out 0) -3.0241538656834184d0)) 1d-12))))
    ;; A step: the same foot, enclosed no better than asked.
    (multiple-value-bind (out reports) (held-check "with a step" flat point (doubles 0.9d0) (indices 1) record :step 1d-4)
      (assert (and (= (aref reports 0) ellipse:held-foot) (<= (aref out 1) 1d-4) (<= (abs (- (aref out 0) 0.484d0)) 1d-3))))
    ;; No work allowed: nothing shown.
    (multiple-value-bind (out reports)
        (held-check "no step allowed" flat point (doubles 0.9d0) (indices 1) record :search (ellipse:make-feet-search 44 0))
      (declare (ignore out))
      (assert (= (aref reports 0) ellipse:held-unresolved))))
  ;; A point just outside the evolute, where a least and a greatest foot have just become one and gone. The
  ;; stretch on which a least foot could be is still there, with no foot on it: from inside it the walk reaches
  ;; its end, the fold. And just inside the evolute the foot is there and is found.
  (let ((ends 0) (feet 0))
    (dolist (angle '(0.4d0 0.8d0 1.2d0 -0.7d0 2.2d0))
      (dolist (factor '(1.001d0 1.02d0 0.999d0 0.98d0))
        (let ((point (doubles (* factor 4.2d0 (expt (cos angle) 3)) (* factor -10.5d0 (expt (sin angle) 3)))))
          (dolist (kind '(1 2))
            (dolist (offset '(-0.02d0 0d0 0.02d0))
              (multiple-value-bind (out reports)
                  (held-check "beside the evolute" (doubles 0d0 0d0 5d0 2d0 1d0 0d0) point (doubles (+ angle offset))
                              (indices kind) record)
                (declare (ignore out))
                (cond ((= (aref reports 0) ellipse:held-locus-end) (incf ends))
                      ((= (aref reports 0) ellipse:held-foot) (incf feet)))))))))
    (assert (and (>= ends 20) (>= feet 20)) () "Beside the evolute: ~D ends and ~D feet of 120." ends feet))
  ;; A cusp of the evolute, as near as doubles come to it: the slope of the equation is within its error of zero
  ;; at the angle of the cusp and for a little way to each side, and so is its own rate of change, or nearly. No
  ;; fold can be enclosed there, since the slope does not pass through zero, and nothing is shown.
  (dolist (from '(0d0 1d-8 -1d-8 3d-8))
    (multiple-value-bind (out reports)
        (held-check "at a cusp of the evolute" (doubles 0d0 0d0 5d0 2d0 1d0 0d0) (doubles 4.2d0 0d0) (doubles from)
                    (indices 1) record)
      (declare (ignore out))
      (assert (= (aref reports 0) ellipse:held-unresolved) () "At a cusp from ~S: report ~D." from (aref reports 0))))
  (format t "CONIC-ELLIPSE-HELD-KNOWN-PASS~%"))

;;; ---- Every foot the first call finds, followed from beside itself -----------------------------

(defun held-family (record)
  (let ((search (ellipse:make-feet-search 44 600)) (ellipses 0))
    (flet ((number (span) (coerce (* (- (basis-random 2001) 1000) 1/1000 span) 'double-float)))
      (dolist (shape '((5d0 2d0) (2d0 5d0) (1d0 1d0) (3d0 2.999d0) (40d0 1d0) (1d-3 7d0)))
        (dolist (offset '(0d0 1d4))
          (dolist (rotation (list 0d0 0.7d0 (number 3)))
            (destructuring-bind (a b) shape
              (let* ((conic (ellipse-of (+ offset (number 3)) (- (number 3) offset) a b rotation))
                     (points (let ((found (make-array 8 :element-type 'double-float)))
                               (dotimes (i 4 found)
                                 (let ((span (if (< i 2) (* 2 (max a b)) (* 0.2d0 (min a b)))))
                                   (setf (aref found (* 2 i)) (+ (aref conic 0) (number span))
                                         (aref found (1+ (* 2 i))) (+ (aref conic 1) (number span))))))))
                (incf ellipses)
                (multiple-value-bind (feet marks) (ellipse-run search conic points 0d0 0d0)
                  (dotimes (i 4)
                    (when (zerop (aref marks (+ (* 8 i) 3)))
                      (dotimes (j (aref marks (* 8 i)))
                        (let ((angle (aref feet (+ (* 20 i) (* 5 j)))) (kind (aref marks (+ (* 8 i) 4 j)))
                              (point (subseq points (* 2 i) (* 2 (1+ i)))))
                          ;; From beside the foot on each side, once a whole turn back: the same foot.
                          (dolist (offset '(1d-3 -1d-3))
                            (multiple-value-bind (out reports)
                                (held-check (format nil "radii ~S ~S, rotation ~S, foot ~D of point ~D" a b rotation j i)
                                            conic point (doubles (+ angle offset (if (plusp offset) (* -2 pi) 0d0)))
                                            (indices kind) record :search search)
                              (when (= (aref reports 0) ellipse:held-foot)
                                (incf (held-record-again record))
                                (assert (<= (abs (- (+ (aref out 0) (if (plusp offset) (* 2 pi) 0d0)) angle))
                                            (+ (aref out 1) (aref feet (+ (* 20 i) (* 5 j) 1)) 1d-14))
                                        () "Foot ~D of point ~D at ~S was followed to ~S." j i angle (aref out 0))))))))))))))))
    ellipses))

;;; ---- Refusals, a batch and its points, allocation ---------------------------------------------

(defun held-refusal-tests ()
  (let ((search (ellipse:make-feet-search 44 600)) (conic (ellipse-of 0d0 0d0 5d0 2d0 0.3d0)) (points (doubles 6d0 3d0 1d0 1d0)))
    (flet ((refused (code what &key (conic conic) (points points) (froms (doubles 0.5d0 1d0)) (kinds (indices 1 2))
                                    (step 0d0) (sizes '(10 2)))
             (let* ((out (basis-sentinel (first sizes)))
                    (reports (make-array (second sizes) :element-type '(unsigned-byte 62) :initial-element 99))
                    (found (ec:held-code search conic points froms kinds step out reports)))
               (assert (= found code) () "~A: wanted status ~D and got ~D." what code found)
               (assert (and (basis-untouched-p out) (every (lambda (x) (= x 99)) reports)) ()
                       "~A: refused, and something was written." what))))
      (refused 1 "an ellipse of five numbers" :conic (doubles 0d0 0d0 5d0 2d0 1d0))
      (refused 1 "points that are not whole" :points (doubles 6d0 3d0 1d0))
      (refused 1 "an angle too few" :froms (doubles 0.5d0))
      (refused 1 "an angle too many" :froms (doubles 0.5d0 1d0 2d0))
      (refused 1 "a kind too many" :kinds (indices 1 2 1))
      (refused 1 "the five numbers of a point too short" :sizes '(9 2))
      (refused 1 "reports too many" :sizes '(10 3))
      (let ((none (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
        (dolist (bad (list -1d0 sb-ext:double-float-positive-infinity none))
          (refused 2 "a step that is no tolerance" :step bad))
        (dolist (bad (list sb-ext:double-float-positive-infinity none))
          (refused 3 "a point that is not finite" :points (doubles 6d0 3d0 bad 1d0))
          (refused 3 "an angle that is not finite" :froms (doubles 0.5d0 bad))
          (refused 3 "a number of the ellipse that is not finite" :conic (doubles 0d0 bad 5d0 2d0 1d0 0d0))))
      ;; A number of the ellipse that is not finite, a radius of zero and a rotation of no direction are each said
      ;; before a kind that is none.
      (refused 3 "a number of the ellipse that is not finite, and a kind that is none"
               :conic (doubles 0d0 (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity) 5d0 2d0 1d0 0d0)
               :kinds (indices 1 0))
      (refused 4 "a radius of zero, and a kind that is none" :conic (doubles 0d0 0d0 0d0 2d0 1d0 0d0) :kinds (indices 1 0))
      (refused 5 "a rotation of no direction, and a kind that is none" :conic (doubles 0d0 0d0 5d0 2d0 0d0 0d0)
               :kinds (indices 1 0))
      (refused 6 "a kind that is none" :kinds (indices 1 0))
      (refused 6 "a kind that is no kind" :kinds (indices 3 2))
      (refused 4 "a radius of zero" :conic (doubles 0d0 0d0 0d0 2d0 1d0 0d0))
      (refused 5 "a rotation of no direction" :conic (doubles 0d0 0d0 5d0 2d0 0d0 0d0)))
    (assert (= 0 (ec:held-code search conic (doubles) (doubles) (indices) 0d0 (doubles) (indices))))
    (let ((one (indices 1)))
      (assert (= 108 (ec:held-code search conic (doubles 6d0 3d0) (doubles 0.5d0) one 0d0 (basis-sentinel 5) one))))
    (format t "CONIC-ELLIPSE-HELD-REFUSALS-PASS~%")))

(defun held-batch-tests ()
  (let* ((search (ellipse:make-feet-search 44 600)) (conic (ellipse-of 1d0 -2d0 5d0 2d0 0.7d0))
         (points (doubles 6d0 3d0 1d0 -2d0 1.1d0 -1.9d0 -4d0 0d0 5.2d0 -1.4d0 1d0 -1.5d0)) (count 6)
         (froms (doubles 0.2d0 1.5d0 -1.4d0 9d0 0.1d0 -7d0)) (kinds (indices 1 2 1 2 1 1)))
    (multiple-value-bind (out reports) (held-run search conic points froms kinds 0d0)
      (assert (find ellipse:held-foot reports))
      (dotimes (i count)
        (multiple-value-bind (one-out one-report)
            (held-run search conic (subseq points (* 2 i) (* 2 (1+ i))) (subseq froms i (1+ i)) (subseq kinds i (1+ i)) 0d0)
          (assert (and (same-bits-p one-out (subseq out (* 5 i) (* 5 (1+ i)))) (= (aref one-report 0) (aref reports i)))
                  () "Point ~D of the batch differs from its own call." i)))
      (let* ((tally (indices 0))
             (bytes (bytes-a-call (lambda (rounds) (ec:held-loop search conic points froms kinds 0d0 out reports tally rounds))
                                  20000)))
        (assert (= 0 bytes) () "held-foot! allocates ~D bytes a call of ~D points." bytes count)
        (assert (= 0 (aref tally 0)))
        (format t "CONIC-ELLIPSE-HELD-BATCH-PASS allocation: ~D bytes a call of ~D points~%" bytes count)))))

;;; ---- A foot followed along a segment of states -----------------------------------------------

(defstruct follow-record (segments 0) (certified 0) (not-certified 0) (walked 0))

(defun follow-run (search from to points-from points-to angles kinds)
  (let* ((count (/ (length points-from) 2)) (out (basis-sentinel (* 5 count)))
         (reports (make-array count :element-type '(unsigned-byte 62) :initial-element 99))
         (code (ec:follow-code search from to points-from points-to angles kinds 0d0 out reports)))
    (assert (= 0 code) () "follow-foot! was refused with ~D." code)
    (values out reports)))

(defun follow-blend (first second part)
  (map '(simple-array double-float (*)) (lambda (a b) (+ a (* part (- b a)))) first second))

(defun follow-check (label from to point-from point-to angle kind record &key (search (ellipse:make-feet-search 44 600)))
  "Follow one foot along one segment. A foot certified is held at the end state by a root of its kind inside its
enclosure in rational intervals, and on the way by the one-state call, which is walked through sixteen states of
the segment from the angle given and must find a foot at each and arrive at the same angle. Returns the report and
the angle."
  (multiple-value-bind (out reports) (follow-run search from to point-from point-to (doubles angle) (indices kind))
    (incf (follow-record-segments record))
    (cond
      ((= (aref reports 0) ellipse:follow-foot)
       (incf (follow-record-certified record))
       (let ((frame (ellipse-frame to point-to)) (wanted (if (= kind ellipse:kind-least) -1 1))
             (end (aref out 0)) (bound (aref out 1)))
         (assert (and (ellipse-sign-within frame (rational end) (rational bound) -1 (- wanted))
                      (ellipse-sign-within frame (rational end) (rational bound) 1 wanted))
                 () "~A: certified, and no root of kind ~D is inside the enclosure of half-width ~S about ~S at the end."
                 label kind bound end))
       (let ((at angle))
         (loop :for j :from 0 :to 16
               :do (multiple-value-bind (one report)
                       (held-run search (follow-blend from to (/ j 16d0)) (follow-blend point-from point-to (/ j 16d0))
                                 (doubles at) (indices kind) 0d0)
                     (assert (= (aref report 0) ellipse:held-foot) ()
                             "~A: certified, and at part ~D of 16 of the way the one-state call reports ~D from ~S." label j
                             (aref report 0) at)
                     (incf (follow-record-walked record))
                     (setf at (aref one 0))))
         (assert (<= (abs (- at (aref out 0))) (+ (aref out 1) 1d-9)) ()
                 "~A: certified to ~S, and walked state by state the foot arrives at ~S." label (aref out 0) at)))
      (t
       (incf (follow-record-not-certified record))
       (assert (every #'sb-ext:float-nan-p out) () "~A: not certified, and a number was written." label)))
    (values (aref reports 0) (aref out 0))))

(defun follow-tests ()
  (let ((record (make-follow-record)) (flat (doubles 0d0 0d0 5d0 2d0 1d0 0d0)) (least 0.48403165758688704d0))
    ;; A segment of no length is certified, and the foot is where it was.
    (multiple-value-bind (report angle) (follow-check "no move" flat flat (doubles 6d0 3d0) (doubles 6d0 3d0) least 1 record)
      (assert (and (= report ellipse:follow-foot) (<= (abs (- angle least)) 1d-12))))
    ;; The point moved, the centre moved, the radii changed, the ellipse turned, and all at once.
    (dolist (move (list (list flat (doubles 6.5d0 2d0))
                        (list (doubles 0.5d0 -0.25d0 5d0 2d0 1d0 0d0) (doubles 6d0 3d0))
                        (list (doubles 0d0 0d0 5.5d0 1.5d0 1d0 0d0) (doubles 6d0 3d0))
                        (list (doubles 0d0 0d0 5d0 2d0 (cos 0.4d0) (sin 0.4d0)) (doubles 6d0 3d0))
                        (list (doubles 0.5d0 -0.25d0 5.5d0 1.5d0 (cos 0.4d0) (sin 0.4d0)) (doubles 7d0 1d0))
                        ;; A turn of more than a right angle, blended through a pair much shorter than one.
                        (list (doubles 0d0 0d0 5d0 2d0 (cos 2d0) (sin 2d0)) (doubles 6d0 3d0))
                        ;; The radii exchanged in length on the way: a circle is passed.
                        (list (doubles 0d0 0d0 2d0 5d0 1d0 0d0) (doubles 6d0 3d0))))
      (multiple-value-bind (report angle)
          (follow-check (format nil "a move to ~S and ~S" (first move) (second move)) flat (first move) (doubles 6d0 3d0)
                        (second move) least 1 record)
        (declare (ignore angle))
        (assert (member report (list ellipse:follow-foot ellipse:follow-not-certified)))))
    (assert (>= (follow-record-certified record) 5) () "Of eight plain segments ~D were certified." (follow-record-certified record))
    ;; A foot is carried many turns: the ellipse stays, and the angle given is the foot three turns on.
    (multiple-value-bind (report angle)
        (follow-check "three turns on" flat flat (doubles 6d0 3d0) (doubles 6.5d0 2d0) (+ least (* 6 pi)) 1 record)
      (assert (and (= report ellipse:follow-foot) (> angle 18d0))))
    ;; A pair whose numbers are too small to square as they stand is still a direction, and does not pass through zero.
    (let* ((small-pair (scale-float 1d0 -600))
           (scaled-circle (doubles 0d0 0d0 5d0 5d0 small-pair 0d0)))
      (multiple-value-bind (report angle)
          (follow-check "a pair too small to square" scaled-circle scaled-circle (doubles 6d0 3d0) (doubles 6.5d0 2d0)
                        (atan 3d0 6d0) 1 record)
        (assert (and (= report ellipse:follow-foot) (<= (abs (- angle (atan 2d0 6.5d0))) 1d-12)))))
    ;; A point carried out through the evolute along a ray from the centre. Inside, a least and a greatest foot
    ;; lie near the angle of the evolute's point; they become one on it and are gone outside. Followed across, the
    ;; foot is lost, and that must not be certified. Followed only as far as inside, it is.
    (let ((lost 0) (kept 0))
      (dolist (angle '(0.4d0 0.8d0 1.2d0 -0.7d0 2.2d0))
        (let* ((ex (* 4.2d0 (expt (cos angle) 3))) (ey (* -10.5d0 (expt (sin angle) 3)))
               (inside (doubles (* 0.9d0 ex) (* 0.9d0 ey))))
          (multiple-value-bind (feet marks) (ellipse-run (ellipse:make-feet-search 44 600) flat inside 0d0 0d0)
            (assert (and (= 4 (aref marks 0)) (zerop (aref marks 3))))
            ;; The foot nearest in angle to the evolute's own is one of the pair that merges.
            (let ((j (first (sort (list 0 1 2 3) #'< :key (lambda (j) (abs (- (aref feet (* 5 j)) angle)))))))
              (let ((foot (aref feet (* 5 j))) (kind (aref marks (+ 4 j))))
                (when (= ellipse:follow-not-certified
                         (follow-check "out through the evolute" flat flat inside (doubles (* 1.1d0 ex) (* 1.1d0 ey)) foot
                                       kind record))
                  (incf lost))
                (when (= ellipse:follow-foot
                         (follow-check "toward the evolute, short of it" flat flat inside (doubles (* 0.97d0 ex) (* 0.97d0 ey))
                                       foot kind record))
                  (incf kept)))))))
      (assert (and (= lost 5) (>= kept 4)) () "Through the evolute: ~D of 5 not certified; short of it: ~D of 5 certified."
              lost kept))
    ;; Between two points inside the evolute near two of its cusps, a straight segment passes outside it, since
    ;; its sides curve inward. Two of the four feet are lost on the way and two others are there at the end: no
    ;; foot lost is the foot found again. Of the four followed, those certified must be walked state by state
    ;; to the same angle, and at most two can be.
    (let ((start (doubles 3.8d0 -0.05d0)) (end (doubles 0.05d0 -9.5d0)) (kept 0))
      (multiple-value-bind (feet marks) (ellipse-run (ellipse:make-feet-search 44 600) flat start 0d0 0d0)
        (assert (and (= 4 (aref marks 0)) (zerop (aref marks 3))))
        (dotimes (j 4)
          (when (= ellipse:follow-foot
                   (follow-check "out of the evolute and in again" flat flat start end (aref feet (* 5 j)) (aref marks (+ 4 j))
                                 record))
            (incf kept))))
      (assert (<= kept 2) () "Out of the evolute and in again: ~D of 4 feet certified." kept))
    ;; The foot at the first state is the one-state call's from the angle given: from an angle on the foot's
    ;; stretch it is that foot, and from an angle where no foot of the kind is to be had nothing is certified.
    (multiple-value-bind (report angle)
        (follow-check "from an angle beside the foot" flat flat (doubles 6d0 3d0) (doubles 6.1d0 3d0) 1.2d0 1 record)
      (assert (and (= report ellipse:follow-foot) (< 0.4d0 angle 0.6d0))))
    (assert (= ellipse:follow-not-certified
               (follow-check "from an angle with no foot of the kind" flat flat (doubles 6d0 3d0) (doubles 6.1d0 3d0) -3d0 1
                             record)))
    ;; No work allowed: not certified.
    (assert (= ellipse:follow-not-certified
               (follow-check "no stretch allowed" flat flat (doubles 6d0 3d0) (doubles 6.1d0 3d0) least 1 record
                             :search (ellipse:make-feet-search 44 0))))
    ;; A family: every foot of several points, followed along a move of everything at once.
    (let ((search (ellipse:make-feet-search 44 600)))
      (flet ((number (span) (coerce (* (- (basis-random 2001) 1000) 1/1000 span) 'double-float)))
        (dotimes (round 12)
          (let* ((from (ellipse-of (number 2) (number 2) (+ 3d0 (number 2)) (+ 2d0 (number 1)) (number 3)))
                 (to (ellipse-of (+ (aref from 0) (number 0.3d0)) (+ (aref from 1) (number 0.3d0))
                                 (+ (aref from 2) (number 0.3d0)) (+ (aref from 3) (number 0.3d0))
                                 (+ (atan (aref from 5) (aref from 4)) (number 0.3d0))))
                 (point (doubles (number 8) (number 8)))
                 (moved (doubles (+ (aref point 0) (number 0.5d0)) (+ (aref point 1) (number 0.5d0)))))
            (multiple-value-bind (feet marks) (ellipse-run search from point 0d0 0d0)
              (when (zerop (aref marks 3))
                (dotimes (j (aref marks 0))
                  (follow-check (format nil "round ~D, foot ~D" round j) from to point moved (aref feet (* 5 j))
                                (aref marks (+ 4 j)) record :search search))))))))
    ;; Refusals. A cosine and sine that pass through zero on the way; sizes; values; kinds; an output over an input.
    (let ((search (ellipse:make-feet-search 44 600)) (point (doubles 6d0 3d0)))
      (flet ((code (&key (from flat) (to flat) (pf point) (pt point) (angles (doubles least)) (kinds (indices 1))
                         (out (basis-sentinel 5)) (reports (indices 99)))
               (let ((found (ec:follow-code search from to pf pt angles kinds 0d0 out reports)))
                 (unless (zerop found)
                   (assert (and (basis-untouched-p out) (= 99 (aref reports 0))) () "Refused with ~D, and something was written." found))
                 found)))
        (assert (= 5 (code :to (doubles 0d0 0d0 5d0 2d0 -1d0 0d0))))
        (assert (= 5 (code :to (doubles 0d0 0d0 5d0 2d0 -2d0 0d0))))
        ;; Not through zero, and nearer to it than the arithmetic can tell from it.
        (assert (= 5 (code :to (doubles 0d0 0d0 5d0 2d0 -1d0 1d-30))))
        (assert (= 0 (code :to (doubles 0d0 0d0 5d0 2d0 -1d0 1d-3))))
        (assert (= 1 (code :to (doubles 0d0 0d0 5d0 2d0 1d0))))
        (assert (= 1 (code :pt (doubles 6d0 3d0 1d0 1d0))))
        (assert (= 1 (code :angles (doubles least least))))
        (assert (= 1 (code :out (basis-sentinel 6))))
        (assert (= 3 (code :pt (doubles 6d0 sb-ext:double-float-positive-infinity))))
        (assert (= 3 (code :angles (doubles sb-ext:double-float-positive-infinity))))
        (assert (= 3 (code :to (doubles 0d0 sb-ext:double-float-positive-infinity 5d0 2d0 1d0 0d0))))
        (assert (= 6 (code :kinds (indices 0))))
        (assert (= 4 (code :to (doubles 0d0 0d0 5d0 0d0 1d0 0d0))))
        (let ((one (indices 1)))
          (assert (= 108 (ec:follow-code search flat flat point point (doubles least) one 0d0 (basis-sentinel 5) one))))
        (assert (= 0 (ec:follow-code search flat flat (doubles) (doubles) (doubles) (indices) 0d0 (doubles) (indices))))))
    ;; A batch is its points, and nothing is allocated.
    (let* ((search (ellipse:make-feet-search 44 600)) (to (doubles 0.5d0 -0.25d0 5.5d0 1.5d0 (cos 0.4d0) (sin 0.4d0)))
           (pf (doubles 6d0 3d0 6d0 3d0 1d0 1d0)) (pt (doubles 7d0 1d0 6.5d0 2d0 1.1d0 0.8d0))
           (angles (doubles least -3.0241538656834184d0 1.3521266755100632d0)) (kinds (indices 1 2 1)))
      (multiple-value-bind (out reports) (follow-run search flat to pf pt angles kinds)
        (dotimes (i 3)
          (multiple-value-bind (one report)
              (follow-run search flat to (subseq pf (* 2 i) (* 2 (1+ i))) (subseq pt (* 2 i) (* 2 (1+ i)))
                          (subseq angles i (1+ i)) (subseq kinds i (1+ i)))
            (assert (and (same-bits-p one (subseq out (* 5 i) (* 5 (1+ i)))) (= (aref report 0) (aref reports i))) ()
                    "Point ~D of the batch differs from its own call." i)))
        (let* ((tally (indices 0))
               (bytes (bytes-a-call (lambda (rounds) (ec:follow-loop search flat to pf pt angles kinds 0d0 out reports tally rounds))
                                    20000)))
          (assert (= 0 bytes) () "follow-foot! allocates ~D bytes a call of 3 points." bytes)
          (assert (= 0 (aref tally 0)))
          (format t "CONIC-ELLIPSE-FOLLOW-PASS segments=~D certified=~D not-certified=~D states-walked=~D allocation: ~D bytes a call~%"
                  (follow-record-segments record) (follow-record-certified record) (follow-record-not-certified record)
                  (follow-record-walked record) bytes))))))

(defun run-held-foot-tests ()
  (let ((record (make-held-record)))
    (held-known-tests record)
    (held-clean-fold-tests record)
    (held-refusal-tests)
    (let ((ellipses (held-family record)))
      (assert (and (plusp (held-record-feet record)) (plusp (held-record-ends record))
                   (plusp (held-record-ends-at-once record)) (plusp (held-record-unresolved record))
                   (> (held-record-again record) 100))
              () "A kind of answer was never reached: ~S." record)
      (format t "CONIC-ELLIPSE-HELD-PASS ellipses=~D points=~D feet=~D ends=~D of-which-at-the-angle-given=~D unresolved=~D found-again=~D~%"
              ellipses (held-record-points record) (held-record-feet record) (held-record-ends record)
              (held-record-ends-at-once record) (held-record-unresolved record) (held-record-again record))))
  (held-batch-tests)
  (follow-tests))
