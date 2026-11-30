;;;; The radius of curvature and the unit tangent of an ellipse at an angle, against docs/conic-ellipse.md. Each number
;;;; is held to its formula in rational intervals, with the sine and cosine of the angle summed from their series and
;;;; each square root enclosed; and the formulas of the derivatives are held, in the same exact arithmetic, to the
;;;; quantities they are the derivatives of.

(in-package #:coalton-geometry/tests)

(defun iv-sqrt (a)
  "An interval that holds the square root of every number of an interval of none below zero, each end within a part
in 2^200 of the root of its own."
  (flet ((root (x up)
           (if (zerop x)
               0
               (let* ((short (max 0 (- 420 (- (integer-length (numerator x)) (integer-length (denominator x))))))
                      (shift (if (oddp short) (1+ short) short))
                      (scaled (* x (expt 2 shift))))
                 (/ (if up (1+ (isqrt (ceiling scaled))) (isqrt (floor scaled))) (expt 2 (/ shift 2)))))))
    (assert (>= (car a) 0))
    (cons (root (car a) nil) (root (cdr a) t))))

(defun iv-sqrt-tests ()
  (let ((two (iv-sqrt (iv 2))) (small (iv-sqrt (iv (expt 10 -90) (expt 10 -90)))))
    (assert (and (< (* (car two) (car two)) 2 (* (cdr two) (cdr two))) (< (- (cdr two) (car two)) (expt 2 -200))))
    (assert (and (<= (car small) (expt 10 -45) (cdr small)) (< (- (cdr small) (car small)) (expt 10 -100))))
    (assert (equal (iv-sqrt (iv 0)) (cons 0 0)))))

(defvar *shape-angles* (make-hash-table) "The sine and cosine of each rational angle asked for, kept: the same angles are asked of every ellipse.")

(defun shape-sine-cosine (angle)
  (values-list (or (gethash angle *shape-angles*)
                   (setf (gethash angle *shape-angles*) (multiple-value-list (exact-sine-cosine angle))))))

(defun exact-shape (numbers angle)
  "For the radii and the pair as four rationals and a rational angle, as intervals: the radius of curvature and its
derivatives in the first radius, the second, the angle, the cosine and the sine; the unit tangent in the sense of the
angle's growth; and the rates at which that tangent turns with the same five numbers."
  (destructuring-bind (a b c s) (mapcar #'iv numbers)
    (multiple-value-bind (sine cosine) (shape-sine-cosine angle)
      (let* ((two (iv 2)) (three (iv 3))
             (along (iv* a sine)) (across (iv* b cosine))
             (g (iv+ (iv* along along) (iv* across across))) (k (iv+ (iv* c c) (iv* s s)))
             (root-g (iv-sqrt (cons (max 0 (car g)) (cdr g)))) (root-k (iv-sqrt k))
             (ab (iv* a b)) (both (iv* sine cosine)) (roots (iv* root-k root-g))
             (radius (iv/ (iv* roots g) ab))
             (tx (iv-neg along)) (ty across))
        (values (list radius
                      (iv/ (iv* roots (iv- (iv* two (iv* along along)) (iv* across across))) (iv* a ab))
                      (iv/ (iv* roots (iv- (iv* two (iv* across across)) (iv* along along))) (iv* b ab))
                      (iv/ (iv* (iv* three roots) (iv* (iv- (iv* a a) (iv* b b)) both)) ab)
                      (iv/ (iv* radius c) k)
                      (iv/ (iv* radius s) k))
                (list (iv/ (iv- (iv* c tx) (iv* s ty)) roots) (iv/ (iv+ (iv* s tx) (iv* c ty)) roots))
                (list (iv/ (iv* b both) g) (iv-neg (iv/ (iv* a both) g)) (iv/ ab g) (iv-neg (iv/ s k)) (iv/ c k)))))))

(defun iv-middle (a) (/ (+ (car a) (cdr a)) 2))
(defun iv-most (a) (max (abs (car a)) (abs (cdr a))))

(defun shape-formula-tests ()
  "The formulas of the derivatives against what they are the derivatives of, in exact arithmetic: each of the five
numbers is moved by 2^-40 each way, and the quantity moves by its derivative times that, to the second order, which
at that step is below a part in 10^9."
  (let ((step (expt 2 -40)) (moved 0))
    (dolist (numbers '((5 2 1 0) (2 7/2 3/5 4/5) (3 3 -3/10 1/10) (1/8 40 6/5 1/2)))
      (dolist (angle '(0 1/3 -11/10 5/2 4 157/100))
        (multiple-value-bind (radii tangent rates) (exact-shape numbers angle)
          (loop :for place :in '(0 1 :angle 2 3) :for index :from 1
                :do (flet ((at (sign)
                             (if (eq place :angle)
                                 (exact-shape numbers (+ angle (* sign step)))
                                 (let ((other (copy-list numbers)))
                                   (incf (nth place other) (* sign step))
                                   (exact-shape other angle)))))
                      (multiple-value-bind (radii-up tangent-up) (at 1)
                        (multiple-value-bind (radii-down tangent-down) (at -1)
                          (flet ((slope (up down) (/ (- (iv-middle up) (iv-middle down)) (* 2 step)))
                                 (near (found formula)
                                   (assert (<= (abs (- found formula)) (+ (* (expt 10 -9) (abs formula)) (expt 10 -12))) ()
                                           "Radii and pair ~S at ~S, number ~D: it moves by ~F a unit, and the formula gives ~F."
                                           numbers angle index (float found 1d0) (float formula 1d0))
                                   (incf moved)))
                            (let ((rate (iv-middle (nth (1- index) rates))))
                              (near (slope (first radii-up) (first radii-down)) (iv-middle (nth index radii)))
                              (near (slope (first tangent-up) (first tangent-down)) (- (* rate (iv-middle (second tangent)))))
                              (near (slope (second tangent-up) (second tangent-down))
                                    (* rate (iv-middle (first tangent)))))))))))))
    (assert (= moved (* 4 6 5 3)))
    moved))

(defstruct shape-record (angles 0) (given 0) (not-held 0) (ratio 0))

(defun shape-off (computed interval)
  (max (abs (- (rational computed) (car interval))) (abs (- (rational computed) (cdr interval)))))

(defun shape-hold (label i what computed interval bound record)
  "One number written against its interval: within the bound the contract gives for it."
  (assert (basis-finite-p computed) () "~A, angle ~D, ~A: ~S is written as given." label i what computed)
  (let ((off (shape-off computed interval)))
    (assert (<= off bound) () "~A, angle ~D, ~A: ~S is off its exact value ~E by ~E, and its bound is ~E." label i what
            computed (float (iv-middle interval) 1d0) (float off 1d0) (float bound 1d0))
    (setf (shape-record-ratio record) (max (shape-record-ratio record) (/ off bound)))))

(defun shape-numbers (conic)
  (list (rational (aref conic 2)) (rational (aref conic 3)) (rational (aref conic 4)) (rational (aref conic 5))))

(defun curvature-run (conic angles)
  (let* ((count (length angles)) (out (basis-sentinel (* 6 count)))
         (reports (make-array count :element-type '(unsigned-byte 62) :initial-element 99))
         (code (ec:curvature-code conic angles out reports)))
    (assert (= 0 code) () "curvature-radius! was refused with ~D." code)
    (values out reports)))

(defun tangent-run (conic angles senses)
  (let* ((count (length angles)) (out (basis-sentinel (* 12 count)))
         (reports (make-array count :element-type '(unsigned-byte 62) :initial-element 99))
         (code (ec:tangent-code conic angles senses out reports)))
    (assert (= 0 code) () "tangent! was refused with ~D." code)
    (values out reports)))

(defun shape-check (label conic angles senses record &key promised)
  "Both calls at each angle, each number given held to its exact value within the bound the contract gives for it."
  (let ((tiny (expt 2 -1060)) (numbers (shape-numbers conic)))
    (multiple-value-bind (radii radius-reports) (curvature-run conic angles)
      (multiple-value-bind (tangents tangent-reports) (tangent-run conic angles senses)
        (dotimes (i (length angles))
          (incf (shape-record-angles record))
          (multiple-value-bind (exact-radii exact-tangent exact-rates) (exact-shape numbers (rational (aref angles i)))
            (cond
              ((= (aref radius-reports i) ellipse:curvature-given)
               (incf (shape-record-given record))
               (let ((radius (iv-most (first exact-radii))))
                 (loop :for interval :in exact-radii :for j :from 0
                       :do (shape-hold label i (format nil "number ~D of the radius" j) (aref radii (+ (* 6 i) j)) interval
                                       (+ tiny (case j
                                                 (1 (* (expt 2 -46) (/ radius (first numbers))))
                                                 (2 (* (expt 2 -46) (/ radius (second numbers))))
                                                 (t (* (expt 2 -47) (iv-most interval)))))
                                       record))))
              (t
               (assert (= (aref radius-reports i) ellipse:curvature-not-held))
               (incf (shape-record-not-held record))
               ;; Inside the sizes promised a radius is refused only where one of its six numbers is beyond the format.
               (when promised
                 (assert (or (some (lambda (interval) (>= (iv-most interval) (expt 2 1023))) exact-radii)
                             (< (cdr (first exact-radii)) (expt 2 -1073)))
                         () "~A, angle ~D: a radius inside the sizes promised was not given, and every number of it can be held."
                         label i))
               (assert (every #'sb-ext:float-nan-p (subseq radii (* 6 i) (* 6 (1+ i)))) ()
                       "~A, angle ~D: no radius, and a number was written." label i)))
            (cond
              ((= (aref tangent-reports i) ellipse:tangent-given)
               (incf (shape-record-given record))
               (let* ((sense (rational (aref senses i)))
                      (wx (iv* (iv sense) (first exact-tangent))) (wy (iv* (iv sense) (second exact-tangent))))
                 (shape-hold label i "the tangent's first number" (aref tangents (* 12 i)) wx (expt 2 -47) record)
                 (shape-hold label i "the tangent's second number" (aref tangents (1+ (* 12 i))) wy (expt 2 -47) record)
                 (loop :for rate :in exact-rates :for j :from 1
                       :do (let ((bound (+ tiny (* (expt 2 -46) (iv-most rate)))))
                             (shape-hold label i (format nil "derivative ~D of the tangent, first number" j)
                                         (aref tangents (+ (* 12 i) (* 2 j))) (iv-neg (iv* rate wy)) bound record)
                             (shape-hold label i (format nil "derivative ~D of the tangent, second number" j)
                                         (aref tangents (+ (* 12 i) (* 2 j) 1)) (iv* rate wx) bound record)))))
              (t
               (assert (= (aref tangent-reports i) ellipse:tangent-not-held))
               (incf (shape-record-not-held record))
               (when promised
                 (assert (some (lambda (rate) (>= (iv-most rate) (expt 2 1022))) exact-rates)
                         () "~A, angle ~D: a tangent inside the sizes promised was not given, and every rate of it can be held."
                         label i))
               (assert (every #'sb-ext:float-nan-p (subseq tangents (* 12 i) (* 12 (1+ i)))) ()
                       "~A, angle ~D: no tangent, and a number was written." label i)))))
        (values radii tangents radius-reports tangent-reports)))))

(defun shape-known-tests (record)
  (flet ((near (found wanted) (<= (abs (- found wanted)) (* 1d-15 (max 1d0 (abs wanted))))))
    ;; An ellipse of radii 5 and 2 at its two ends: the radius of curvature is b^2 / a at the end of the long axis and
    ;; a^2 / b at the end of the short one, and the tangent there is along the other axis, turning at a / b and b / a
    ;; with the angle.
    (multiple-value-bind (radii tangents)
        (shape-check "radii 5 and 2" (doubles 0d0 0d0 5d0 2d0 1d0 0d0) (doubles 0d0 (/ pi 2)) (doubles 1d0 -1d0) record)
      (assert (and (near (aref radii 0) 0.8d0) (near (aref radii 3) 0d0) (near (aref radii 6) 12.5d0)
                   (near (aref tangents 0) 0d0) (near (aref tangents 1) 1d0)
                   (near (aref tangents 6) -2.5d0) (near (aref tangents 7) 0d0)
                   (near (aref tangents 12) 1d0) (near (aref tangents 13) 0d0)
                   (near (aref tangents 18) 0d0) (near (aref tangents 19) 0.4d0))
              () "Radii 5 and 2 at the ends: ~S, ~S." radii tangents))
    ;; A pair of length 5 makes every length five times as long: the radius is 4, and the tangent is the pair's own
    ;; direction turned a quarter.
    (multiple-value-bind (radii tangents)
        (shape-check "a pair of length 5" (doubles 9d0 -7d0 5d0 2d0 3d0 4d0) (doubles 0d0) (doubles 1d0) record)
      (assert (and (near (aref radii 0) 4d0) (near (aref radii 4) 0.48d0) (near (aref radii 5) 0.64d0)
                   (near (aref tangents 0) -0.8d0) (near (aref tangents 1) 0.6d0))
              () "A pair of length 5: ~S, ~S." radii tangents))
    ;; A circle: its radius at every angle, which grows by one for one with the two radii together and does not move
    ;; with the angle; and its tangent, which turns one for one with the angle and not at all with a radius alone at
    ;; an end of an axis.
    (multiple-value-bind (radii tangents)
        (shape-check "a circle" (doubles 0d0 0d0 3d0 3d0 1d0 0d0) (doubles 0.7d0 -2d0 0d0) (doubles 1d0 1d0 1d0) record)
      (dotimes (i 3)
        (assert (and (near (aref radii (* 6 i)) 3d0) (near (+ (aref radii (+ (* 6 i) 1)) (aref radii (+ (* 6 i) 2))) 1d0)
                     (near (aref radii (+ (* 6 i) 3)) 0d0)
                     (near (aref tangents (+ (* 12 i) 6)) (- (aref tangents (+ (* 12 i) 1))))
                     (near (aref tangents (+ (* 12 i) 7)) (aref tangents (* 12 i))))
                () "A circle at angle ~D: ~S, ~S." i radii tangents))))
  ;; Radii too far apart for the radius of curvature to be held: too large at the end of the short axis, too small at
  ;; the end of the long one, where the tangent turns too fast with the angle to be held.
  (multiple-value-bind (radii tangents radius-reports tangent-reports)
      (shape-check "radii too far apart" (doubles 0d0 0d0 1d200 1d-200 1d0 0d0) (doubles 1.5d0 0d0) (doubles 1d0 1d0) record)
    (declare (ignore radii tangents))
    (assert (and (= (aref radius-reports 0) ellipse:curvature-not-held) (= (aref radius-reports 1) ellipse:curvature-not-held)
                 (= (aref tangent-reports 0) ellipse:tangent-given) (= (aref tangent-reports 1) ellipse:tangent-not-held))
            () "Radii too far apart: reports ~S and ~S." radius-reports tangent-reports))
  ;; A radius of curvature too small to hold where nothing else is: none is given.
  (multiple-value-bind (radii tangents radius-reports tangent-reports)
      (shape-check "a radius too small" (doubles 0d0 0d0 1d200 1d-100 1d0 0d0) (doubles 0d0) (doubles 1d0) record)
    (declare (ignore radii tangents tangent-reports))
    (assert (= (aref radius-reports 0) ellipse:curvature-not-held)))
  ;; A pair too long for its length to be one number: the radius of curvature, which is that many times as large,
  ;; is not held, and the tangent, which needs only the pair's direction, is given.
  (multiple-value-bind (radii tangents radius-reports tangent-reports)
      (shape-check "a pair too long" (doubles 0d0 0d0 5d0 2d0 1.5d308 1.5d308) (doubles 0.3d0) (doubles 1d0) record)
    (declare (ignore radii tangents))
    (assert (and (= (aref radius-reports 0) ellipse:curvature-not-held) (= (aref tangent-reports 0) ellipse:tangent-given))))
  (format t "CONIC-ELLIPSE-SHAPE-KNOWN-PASS~%"))

(defun shape-small-tests (record)
  "Angles whose sine is too small to be squared, or to be multiplied by anything small, with radii and pairs at the
ends of the sizes promised; and a pair of the smallest numbers there are. Inside the sizes promised an angle is
refused only where a number of its answer is beyond the format, and every number written is held to its bound."
  (let ((u least-positive-double-float) (top (expt 2d0 250)) (bottom (expt 2d0 -250)))
    (let ((angles (doubles u (* 3 u) 1d-300 -1d-300 1d-200 -1d-160 1d-9 0.3d0 (- (/ pi 2) 1d-12)))
          (senses (doubles 1d0 -1d0 1d0 1d0 -1d0 1d0 1d0 -1d0 1d0)))
      (dolist (conic (list (doubles 0d0 0d0 5d0 2d0 0.8d0 0.6d0) (doubles 0d0 0d0 2d0 5d0 0.8d0 0.6d0)
                           (doubles 0d0 0d0 top bottom (expt 2d0 240) 0d0) (doubles 0d0 0d0 bottom top 0d0 (expt 2d0 -240))
                           (doubles 0d0 0d0 top (* 0.75d0 top) 0.6d0 0.8d0) (doubles 0d0 0d0 bottom (* 0.75d0 bottom) top 0d0)
                           (doubles 0d0 0d0 top (* top (- 1d0 double-float-epsilon)) bottom bottom)
                           (doubles 0d0 0d0 1d0 (expt 2d0 -500) 3d0 -4d0) (doubles 0d0 0d0 (expt 2d0 -500) 1d0 3d0 -4d0)))
        (shape-check "the ends of the sizes promised, at angles of every size" conic angles senses record :promised t)))
    ;; A pair of the smallest numbers is beyond the sizes promised; what is written of it is still right.
    (shape-check "a pair of the smallest numbers" (doubles 0d0 0d0 5d0 2d0 (* 3 u) (* -7 u)) (doubles 0.3d0 2d0 u)
                 (doubles 1d0 -1d0 1d0) record)
    (shape-check "radii of the smallest numbers" (doubles 0d0 0d0 (* 3 u) (* 7 u) 0.8d0 0.6d0) (doubles 0.3d0 2d0 0d0)
                 (doubles 1d0 -1d0 1d0) record)))

(defun shape-family (record)
  (let ((ellipses 0)
        (angles (concatenate '(simple-array double-float (*))
                             (doubles 0d0 1d-9 (/ pi 2) pi -2.3d0 9d0 -7.5d0 0.25d0)
                             (loop :repeat 6 :collect (coerce (* (- (basis-random 2001) 1000) 1/160) 'double-float)))))
    (dolist (shape '((5d0 2d0) (2d0 5d0) (1d0 1d0) (3d0 2.999d0) (3d0 2.9999997d0) (40d0 1d0) (1d-3 7d0) (1d60 1d-60)
                     (3d-70 2d-65)))
      (dolist (pair (list (list (cos 0.7d0) (sin 0.7d0)) (list 1.2d0 0.5d0) (list -0.3d0 0.1d0) (list 0d0 -1d0)
                          (list 3d50 -4d50) (list 1d-60 2d-61)))
        (destructuring-bind (a b) shape
          (incf ellipses)
          (shape-check (format nil "radii ~S ~S, pair ~S" a b pair) (doubles 1d0 -2d0 a b (first pair) (second pair)) angles
                       (map '(simple-array double-float (*)) (lambda (angle) (if (plusp angle) 1d0 -1d0)) angles)
                       record))))
    ellipses))

(defun shape-refusal-tests ()
  (let ((conic (doubles 0d0 0d0 5d0 2d0 0.8d0 0.6d0)))
    (flet ((refused (code what &key (conic conic) (angles (doubles 0.5d0 1d0)) (senses (doubles 1d0 -1d0)) (sizes '(12 2 24 2))
                                 (only nil))
             (destructuring-bind (radii-size radius-reports-size tangents-size tangent-reports-size) sizes
               (let* ((radii (basis-sentinel radii-size)) (tangents (basis-sentinel tangents-size))
                      (radius-reports (make-array radius-reports-size :element-type '(unsigned-byte 62) :initial-element 99))
                      (tangent-reports (make-array tangent-reports-size :element-type '(unsigned-byte 62) :initial-element 99)))
                 (unless (eq only :tangent)
                   (let ((found (ec:curvature-code conic angles radii radius-reports)))
                     (assert (= found code) () "curvature-radius!, ~A: wanted status ~D and got ~D." what code found)
                     (assert (and (basis-untouched-p radii) (every (lambda (x) (= x 99)) radius-reports)) ()
                             "curvature-radius!, ~A: refused, and something was written." what)))
                 (unless (eq only :radius)
                   (let ((found (ec:tangent-code conic angles senses tangents tangent-reports)))
                     (assert (= found code) () "tangent!, ~A: wanted status ~D and got ~D." what code found)
                     (assert (and (basis-untouched-p tangents) (every (lambda (x) (= x 99)) tangent-reports)) ()
                             "tangent!, ~A: refused, and something was written." what)))))))
      (refused 1 "an ellipse of five numbers" :conic (doubles 0d0 0d0 5d0 2d0 1d0))
      (refused 1 "an ellipse of seven numbers" :conic (doubles 0d0 0d0 5d0 2d0 1d0 0d0 0d0))
      (refused 1 "an output too short" :sizes '(11 2 23 2))
      (refused 1 "an output too long" :sizes '(13 2 25 2))
      (refused 1 "reports too few" :sizes '(12 1 24 1))
      (refused 1 "reports too many" :sizes '(12 3 24 3))
      (refused 1 "a sense too few" :senses (doubles 1d0) :only :tangent)
      (refused 1 "a sense too many" :senses (doubles 1d0 -1d0 1d0) :only :tangent)
      (dolist (bad (list sb-ext:double-float-positive-infinity
                         (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
        (refused 3 "an angle that is not finite" :angles (doubles 0.5d0 bad))
        (refused 3 "a centre that is not finite" :conic (doubles bad 0d0 5d0 2d0 1d0 0d0))
        (refused 3 "a sine that is not finite" :conic (doubles 0d0 0d0 5d0 2d0 1d0 bad))
        (refused 7 "a sense that is not finite" :senses (doubles 1d0 bad) :only :tangent))
      (refused 4 "a radius of zero" :conic (doubles 0d0 0d0 5d0 0d0 1d0 0d0))
      (refused 4 "a radius below zero" :conic (doubles 0d0 0d0 -5d0 2d0 1d0 0d0))
      (refused 5 "a rotation of no direction" :conic (doubles 0d0 0d0 5d0 2d0 0d0 0d0))
      (dolist (sense '(0d0 2d0 0.5d0 -1.0000000000000002d0))
        (refused 7 "a sense that is neither 1 nor -1" :senses (doubles 1d0 sense) :only :tangent)))
    ;; No angle at all is a call with nothing to do.
    (assert (= 0 (ec:curvature-code conic (doubles) (doubles) (indices))))
    (assert (= 0 (ec:tangent-code conic (doubles) (doubles) (doubles) (indices))))
    ;; One angle: its six numbers are as many as the ellipse's, and they are not written over it.
    (let ((six (doubles 0d0 0d0 5d0 2d0 0.8d0 0.6d0)))
      (assert (= 108 (ec:curvature-code six (doubles 0.5d0) six (indices 9))))
      (assert (same-bits-p six (doubles 0d0 0d0 5d0 2d0 0.8d0 0.6d0))))
    (format t "CONIC-ELLIPSE-SHAPE-REFUSALS-PASS~%")))

(defun shape-batch-tests ()
  (let* ((conic (doubles 1d0 -2d0 5d0 2d0 (cos 0.7d0) (sin 0.7d0))) (angles (doubles 0.2d0 1.5d0 -1.4d0 9d0))
         (senses (doubles 1d0 -1d0 -1d0 1d0)) (count 4))
    (multiple-value-bind (radii radius-reports) (curvature-run conic angles)
      (multiple-value-bind (tangents tangent-reports) (tangent-run conic angles senses)
        (assert (and (every #'zerop radius-reports) (every #'zerop tangent-reports)))
        (dotimes (i count)
          (multiple-value-bind (one-radii one-report) (curvature-run conic (subseq angles i (1+ i)))
            (assert (and (same-bits-p one-radii (subseq radii (* 6 i) (* 6 (1+ i)))) (= (aref one-report 0) (aref radius-reports i)))
                    () "Angle ~D of the batch of radii differs from its own call." i))
          (multiple-value-bind (one-tangent one-report) (tangent-run conic (subseq angles i (1+ i)) (subseq senses i (1+ i)))
            (assert (and (same-bits-p one-tangent (subseq tangents (* 12 i) (* 12 (1+ i))))
                         (= (aref one-report 0) (aref tangent-reports i)))
                    () "Angle ~D of the batch of tangents differs from its own call." i)))
        ;; The other sense is the same tangent and the same derivatives with their signs changed.
        (multiple-value-bind (others) (tangent-run conic angles (map '(simple-array double-float (*)) #'- senses))
          (assert (every (lambda (one other) (= one (- other))) tangents others)))
        (let* ((tally (indices 0))
               (radius-bytes (bytes-a-call (lambda (rounds) (ec:curvature-loop conic angles radii radius-reports tally rounds))
                                           20000))
               (tangent-bytes (bytes-a-call (lambda (rounds) (ec:tangent-loop conic angles senses tangents tangent-reports tally rounds))
                                            20000)))
          (assert (= 0 radius-bytes) () "curvature-radius! allocates ~D bytes a call of ~D angles." radius-bytes count)
          (assert (= 0 tangent-bytes) () "tangent! allocates ~D bytes a call of ~D angles." tangent-bytes count)
          (assert (= 0 (aref tally 0)))
          (format t "CONIC-ELLIPSE-SHAPE-BATCH-PASS allocation: ~D and ~D bytes a call of ~D angles~%" radius-bytes
                  tangent-bytes count))))))

(defun run-ellipse-shape-tests ()
  (iv-sqrt-tests)
  (let ((record (make-shape-record)) (moved (shape-formula-tests)))
    (shape-known-tests record)
    (shape-small-tests record)
    (shape-refusal-tests)
    (let ((ellipses (shape-family record)))
      (assert (and (plusp (shape-record-given record)) (plusp (shape-record-not-held record))) ()
              "A kind of answer was never reached: ~S." record)
      (format t "CONIC-ELLIPSE-SHAPE-PASS ellipses=~D angles=~D given=~D not-held=~D formulas-moved=~D~%" ellipses
              (shape-record-angles record) (shape-record-given record) (shape-record-not-held record) moved)
      (format t "CONIC-ELLIPSE-SHAPE-BOUND worst-error=~,3F of its bound~%" (float (shape-record-ratio record) 1d0))))
  (shape-batch-tests))
