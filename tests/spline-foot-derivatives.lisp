;;;; The derivatives of a foot against docs/spline-nearest.md. What each derivative should be is formed in exact
;;;; rational arithmetic from the exact basis and the exact curve at the parameter given, which share nothing with the
;;;; module; and the formula itself is held to the exact feet of two nearby points, so that a formula that is exactly
;;;; computed and wrong does not pass.

(in-package #:coalton-geometry/tests)

(defun foot-span (rationals degree parameter)
  "The span of a parameter strictly inside the domain: the knot interval, closed on the left, that holds it."
  (loop :for s :from degree :below (- (length rationals) degree 1)
        :when (and (<= (aref rationals s) parameter) (< parameter (aref rationals (1+ s)))) :return s))

(defun exact-foot-derivatives (rationals degree dimension controls point parameter)
  "Exactly, at a rational parameter inside the domain: the derivative of the foot's parameter with respect to each
coordinate of the point, as a list; with respect to each coordinate of each control point of the span, the lowest
first, as a list; h, the derivative of the residual along the curve; and the span."
  (let* ((span (foot-span rationals degree parameter))
         (columns (loop :for c :below dimension
                        :collect (exact-curve-column rationals degree span parameter
                                                     (loop :for j :from (- span degree) :to span
                                                           :collect (aref controls (+ (* j dimension) c)))
                                                     2)))
         (gaps (loop :for column :in columns :for c :from 0 :collect (- (first column) (aref point c))))
         (slopes (mapcar #'second columns))
         (h (+ (reduce #'+ (mapcar #'* slopes slopes)) (reduce #'+ (mapcar #'* gaps (mapcar #'third columns)))))
         (values (exact-basis-row rationals degree span parameter 0))
         (rates (exact-basis-row rationals degree span parameter 1)))
    (if (zerop h)
        (values nil nil h span)
        (values (mapcar (lambda (slope) (/ slope h)) slopes)
                (loop :for value :in values :for rate :in rates
                      :append (loop :for slope :in slopes :for gap :in gaps
                                    :collect (- (/ (+ (* value slope) (* rate gap)) h))))
                h span))))

(defstruct foot-record (points 0) (given 0) (ends 0) (knots 0) (not-shown 0) (ratio 0))

(defun foot-arrays (count dimension degree)
  (list (basis-sentinel (* count dimension)) (basis-sentinel (* count (1+ degree) dimension))
        (make-array count :element-type '(unsigned-byte 62) :initial-element 99) (basis-sentinel (* 2 count))
        (make-array count :element-type '(unsigned-byte 62) :initial-element 99)))

(defun foot-check (label knots degree dimension controls points feet record)
  "Differentiate at these parameters and hold every entry given to its exact value within the bound returned for
it. Returns the reports and the derivatives with respect to the points."
  (let* ((search (nearest:make-search (basis:make-basis degree knots 2) dimension 60 4000))
         (count (/ (length points) dimension)) (width (1+ degree))
         (rationals (map 'vector #'rational knots)) (exact-controls (map 'vector #'rational controls)))
    (destructuring-bind (by-point by-controls spans bounds reports) (foot-arrays count dimension degree)
      (let ((code (nc:differentiate-code search controls points feet by-point by-controls spans bounds reports)))
        (assert (= 0 code) () "~A: differentiate! was refused with ~D." label code))
      (dotimes (i count)
        (incf (foot-record-points record))
        (let ((report (aref reports i)) (foot (aref feet i))
              (point (map 'vector #'rational (subseq points (* i dimension) (* (1+ i) dimension)))))
          (cond
            ((= report nearest:derivative-given)
             (incf (foot-record-given record))
             (multiple-value-bind (exact-point exact-controls-list h span)
                 (exact-foot-derivatives rationals degree dimension exact-controls point (rational foot))
               (assert (plusp h) () "~A, point ~D: derivatives were given, and h is exactly ~E." label i (float h 1d0))
               (assert (= span (aref spans i)) () "~A, point ~D: the span written is ~D and the parameter's is ~D." label
                       i (aref spans i) span)
               (flet ((hold (name computed exact bound)
                        (assert (and (basis-finite-p computed) (basis-finite-p bound) (>= bound 0)) ()
                                "~A, point ~D: ~A is ~S with bound ~S." label i name computed bound)
                        (let ((error (abs (- (rational computed) exact))))
                          (assert (<= error (rational bound)) ()
                                  "~A, point ~D: ~A is ~S, off its exact value ~E by ~E, and its bound is ~E." label i name
                                  computed (float exact 1d0) (float error 1d0) bound)
                          (when (plusp bound)
                            (setf (foot-record-ratio record)
                                  (max (foot-record-ratio record) (/ error (rational bound))))))))
                 (loop :for exact :in exact-point :for c :from 0
                       :do (hold "a derivative in the point" (aref by-point (+ (* i dimension) c)) exact
                                 (aref bounds (* 2 i))))
                 (loop :for exact :in exact-controls-list :for k :from 0
                       :do (hold "a derivative in a control point" (aref by-controls (+ (* i width dimension) k)) exact
                                 (aref bounds (1+ (* 2 i))))))))
            (t
             (cond ((= report nearest:derivative-at-end) (incf (foot-record-ends record)))
                   ((= report nearest:derivative-at-knot) (incf (foot-record-knots record)))
                   ((= report nearest:derivative-not-shown) (incf (foot-record-not-shown record))))
             (assert (and (every #'sb-ext:float-nan-p (subseq by-point (* i dimension) (* (1+ i) dimension)))
                          (every #'sb-ext:float-nan-p
                                 (subseq by-controls (* i width dimension) (* (1+ i) width dimension)))
                          (every #'sb-ext:float-nan-p (subseq bounds (* 2 i) (* 2 (1+ i))))
                          (zerop (aref spans i)))
                     () "~A, point ~D: report ~D, and an entry was written." label i report)))))
      (values reports by-point by-controls bounds))))

;;; ---- Answers known in advance ----------------------------------------------------------------

(defun foot-known-tests (record)
  ;; The parabola y = x^2 for x from -1 to 1. From (0, -1) the foot is the vertex, and h there is
  ;; 1 + 1 * 2 = 3: a point moved a little to the right moves the foot a third as far, and moved
  ;; up or down does not move it.
  (let ((knots (doubles -1d0 -1d0 -1d0 1d0 1d0 1d0)) (controls (doubles -1d0 1d0 0d0 -1d0 1d0 1d0)))
    (multiple-value-bind (reports by-point) (foot-check "the parabola" knots 2 2 controls (doubles 0d0 -1d0) (doubles 0d0) record)
      (assert (and (= (aref reports 0) nearest:derivative-given)
                   (<= (abs (- (aref by-point 0) 1/3)) 1d-15) (= (aref by-point 1) 0d0))
              () "From below the vertex of a parabola: report ~D, derivatives ~S." (aref reports 0) by-point))
    ;; From (0, 1/2), the centre of curvature at the vertex, h is exactly zero; from above it h is
    ;; below zero and the vertex is a greatest point. Neither has a derivative shown.
    (dolist (height '(0.5d0 0.75d0))
      (assert (= nearest:derivative-not-shown
                 (aref (foot-check "the parabola from its axis" knots 2 2 controls (doubles 0d0 height) (doubles 0d0) record)
                       0))))
    ;; An end of the domain, a parameter that is not a number, and one outside the domain.
    (assert (equalp (indices nearest:derivative-at-end nearest:derivative-at-end nearest:derivative-no-parameter
                             nearest:derivative-no-parameter nearest:derivative-no-parameter)
                    (foot-check "the parabola, parameters with no derivative" knots 2 2 controls
                                (doubles 0d0 -1d0 0d0 -1d0 0d0 -1d0 0d0 -1d0 0d0 -1d0)
                                (doubles -1d0 1d0 (- sb-ext:double-float-positive-infinity
                                                     sb-ext:double-float-positive-infinity)
                                         1.5d0 sb-ext:double-float-negative-infinity)
                                record)))
    ;; Coordinates whose squares cannot be held.
    (let ((large (expt 2d0 600)))
      (assert (= nearest:derivative-not-held
                 (aref (foot-check "a parabola too large" knots 2 2
                                   (map '(simple-array double-float (*)) (lambda (x) (* x large)) controls)
                                   (doubles 0d0 (- large)) (doubles 0d0) record)
                       0)))))
  ;; The same parabola away from the origin, seen from just inside its centre of curvature: h is
  ;; small and is the difference of two numbers that each carry the rounding of the curve, so
  ;; that the error of h is most of the error of a derivative. This is what holds the bound to
  ;; its term for h.
  (let ((given 0))
    (dolist (shift '(1000.3d0 1000000.3d0))
      (dolist (inside '(1d-3 1d-5 1d-7 1d-9))
        (let ((reports (foot-check "a parabola far from the origin, from near its centre of curvature"
                                   (doubles -1d0 -1d0 -1d0 1d0 1d0 1d0) 2 2
                                   (doubles (+ shift -1d0) (+ shift 1d0) shift (+ shift -1d0) (+ shift 1d0) (+ shift 1d0))
                                   (doubles shift (+ shift (- 0.5d0 inside))) (doubles 0.001d0) record)))
          (when (= (aref reports 0) nearest:derivative-given) (incf given)))))
    (assert (plusp given) () "Near the centre of curvature none of 8 was given."))
  ;; A quadratic with an interior knot: its second derivative has two values there, and so has
  ;; the derivative of a foot at it. A cubic with a simple knot has one, and gives it.
  (let ((reports (foot-check "a quadratic at its knot" (doubles 0d0 0d0 0d0 1d0 2d0 2d0 2d0) 2 2
                             (doubles 0d0 0d0 1d0 2d0 3d0 2d0 4d0 0d0) (doubles 2d0 5d0 2d0 5d0) (doubles 1d0 0.5d0) record)))
    (assert (equalp reports (indices nearest:derivative-at-knot nearest:derivative-given)) ()
            "A quadratic at its knot and beside it: ~S." reports))
  (let ((reports (foot-check "a cubic at its knot" (doubles 0d0 0d0 0d0 0d0 1d0 2d0 2d0 2d0 2d0) 3 2
                             (doubles 0d0 0d0 1d0 2d0 2d0 3d0 3d0 2d0 4d0 0d0) (doubles 2d0 6d0) (doubles 1d0) record)))
    (assert (equalp reports (indices nearest:derivative-given)) () "A cubic at its simple knot: ~S." reports))
  (format t "SPLINE-FOOT-KNOWN-PASS~%"))

;;; ---- The formula against the feet of nearby points -------------------------------------------

(defun foot-exact-near (rationals degree controls dimension point near)
  "The exact least point of the distance nearest in parameter to NEAR."
  (first (sort (copy-list (exact-least-points rationals degree controls dimension point (expt 2 -120)))
               #'< :key (lambda (entry) (abs (- (first entry) near))))))

(defun foot-formula-tests ()
  "The derivative is the limit of a difference of feet. With the point, and then a control point, moved by 2^-24 in
one coordinate, the exact foot moves by the derivative times that, to the second order."
  (let* ((knots #(0 0 0 0 1/3 1 1 1 1)) (degree 3) (dimension 2) (step (expt 2 -24)) (checked 0)
         (controls (vector 0 0 1 2 2 -1 3 3 5 1)) (point (vector 2 5/2))
         (base (foot-exact-near knots degree controls dimension point 1/2))
         (parameter (first base)))
    (assert (eq (third base) :foot))
    (multiple-value-bind (by-point by-controls h span)
        (exact-foot-derivatives knots degree dimension controls point parameter)
      (assert (plusp h))
      (flet ((moved (new-controls new-point expected name)
               (let* ((foot (first (foot-exact-near knots degree new-controls dimension new-point parameter)))
                      (quotient (/ (- foot parameter) step)))
                 (incf checked)
                 (assert (<= (abs (- quotient expected)) (* 1/1000 (max 1/1000 (abs expected)))) ()
                         "~A: the foot moves by ~E a unit, and the formula gives ~E." name (float quotient 1d0)
                         (float expected 1d0)))))
        (dotimes (c dimension)
          (let ((new (copy-seq point)))
            (incf (aref new c) step)
            (moved controls new (nth c by-point) (format nil "coordinate ~D of the point" c))))
        (loop :for r :from 0 :to degree
              :do (dotimes (c dimension)
                    (let ((new (copy-seq controls)) (j (+ (- span degree) r)))
                      (incf (aref new (+ (* j dimension) c)) step)
                      (moved new point (nth (+ (* r dimension) c) by-controls)
                             (format nil "coordinate ~D of control point ~D" c j)))))))
    (assert (= checked 10))
    (format t "SPLINE-FOOT-FORMULA-PASS differences=~D~%" checked)))

;;; ---- Curves of every kind the search takes ----------------------------------------------------

(defun foot-family (record)
  "The feet nearest! finds on curves of degrees 2 to 5 in one, two and three dimensions, differentiated."
  (let ((curves 0))
    (flet ((try (degree breaks multiplicities dimension offset)
             (let* ((knots (basis-knots breaks multiplicities))
                    (handle (basis:make-basis degree knots 2)) (search (nearest:make-search handle dimension 60 4000))
                    (n (basis:control-count handle))
                    (controls (let ((found (make-array (* n dimension) :element-type 'double-float)))
                                (dotimes (i (length found) found)
                                  (setf (aref found i)
                                        (coerce (+ offset (* (- (basis-random 2001) 1000) 1/97)) 'double-float)))))
                    (points (let ((found (nearest-points 5 dimension 14)))
                              (dotimes (i (length found) found) (incf (aref found i) offset))))
                    (count 5) (feet (basis-sentinel count)) (measures (basis-sentinel (* 4 count)))
                    (reports (make-array count :element-type '(unsigned-byte 62) :initial-element 99)))
               (incf curves)
               (assert (= 0 (nc:nearest-code search controls points (doubles) 1d-13 0d0 feet reports measures)))
               (foot-check (format nil "degree ~D, dimension ~D, knots ~S" degree dimension knots) knots degree dimension
                           controls points feet record))))
      (loop :for degree :from 2 :to 5
            :do (try degree '(0 1) (list (1+ degree) (1+ degree)) 2 0)
                (try degree '(0 1/4 1/2 3/4 1) (list (1+ degree) 1 1 1 (1+ degree)) 2 0)
                (try degree '(0 1/3 1) (list (1+ degree) (max 1 (- degree 2)) (1+ degree)) 3 0)
                (try degree '(-2 0 1 5) (list (1+ degree) 1 1 (1+ degree)) 1 0)
                (try degree '(0 1/2 1) (list (1+ degree) 1 (1+ degree)) 2 1000000)))
    curves))

;;; ---- Refusals, a batch and its points, allocation ---------------------------------------------

(defun foot-refusal-tests ()
  (let* ((knots (doubles 0d0 0d0 0d0 0d0 1d0 1d0 1d0 1d0)) (controls (doubles 0d0 0d0 0d0 3d0 2d0 3d0 2d0 0d0))
         (search (nearest:make-search (basis:make-basis 3 knots 2) 2 40 2000))
         (points (doubles 1d0 4d0 0d0 -1d0)) (feet (doubles 0.5d0 0.25d0)))
    (flet ((refused (code what &key (controls controls) (points points) (feet feet) (sizes '(4 16 2 4 2)))
             (destructuring-bind (by-point by-controls spans bounds reports)
                 (list (basis-sentinel (first sizes)) (basis-sentinel (second sizes))
                       (make-array (third sizes) :element-type '(unsigned-byte 62) :initial-element 99)
                       (basis-sentinel (fourth sizes))
                       (make-array (fifth sizes) :element-type '(unsigned-byte 62) :initial-element 99))
               (let ((found (nc:differentiate-code search controls points feet by-point by-controls spans bounds reports)))
                 (assert (= found code) () "~A: wanted status ~D and got ~D." what code found)
                 (assert (and (basis-untouched-p by-point) (basis-untouched-p by-controls) (basis-untouched-p bounds)
                              (every (lambda (x) (= x 99)) spans) (every (lambda (x) (= x 99)) reports))
                         () "~A: refused, and something was written." what)))))
      (refused 1 "control points one short" :controls (doubles 0d0 0d0 0d0 3d0 2d0 3d0 2d0))
      (refused 1 "points that are not whole" :points (doubles 1d0 4d0 0d0))
      (refused 1 "a parameter too few" :feet (doubles 0.5d0))
      (refused 1 "derivatives in the point too short" :sizes '(3 16 2 4 2))
      (refused 1 "derivatives in the control points too long" :sizes '(4 17 2 4 2))
      (refused 1 "spans too few" :sizes '(4 16 1 4 2))
      (refused 1 "bounds of one number a point" :sizes '(4 16 2 2 2))
      (refused 1 "reports too many" :sizes '(4 16 2 4 3))
      (dolist (bad (list sb-ext:double-float-positive-infinity
                         (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
        (refused 3 "a control point that is not finite" :controls (doubles 0d0 0d0 0d0 bad 2d0 3d0 2d0 0d0))
        (refused 3 "a point that is not finite" :points (doubles 1d0 4d0 bad -1d0)))
      ;; The sizes are asked before the values are looked at.
      (refused 1 "a size and a value both wrong" :controls (doubles 0d0 0d0 sb-ext:double-float-positive-infinity)))
    ;; No point at all: a success that writes nothing.
    (assert (= 0 (nc:differentiate-code search controls (doubles) (doubles) (doubles) (doubles) (indices) (doubles)
                                        (indices))))
    ;; An output that is an input or another output.
    (let ((four (doubles 0d0 0d0 0d0 0d0)) (two (indices 9 9)))
      (assert (= 108 (nc:differentiate-code search controls points feet points (basis-sentinel 16) (indices 9 9) four
                                            (indices 9 9))))
      (assert (= 108 (nc:differentiate-code search controls points feet four (basis-sentinel 16) (indices 9 9) four
                                            (indices 9 9))))
      (assert (= 108 (nc:differentiate-code search controls points feet (basis-sentinel 4) (basis-sentinel 16) two four
                                            two))))
    (format t "SPLINE-FOOT-REFUSALS-PASS~%")))

(defun foot-batch-tests ()
  (let* ((knots (doubles 0d0 0d0 0d0 0d0 0.3d0 0.6d0 1d0 1d0 1d0 1d0))
         (controls (doubles 0d0 0d0 1d0 2d0 2d0 -1d0 3d0 3d0 4d0 0d0 5d0 1d0))
         (search (nearest:make-search (basis:make-basis 3 knots 2) 2 40 2000))
         (points (doubles 2d0 2d0 -1d0 0d0 6d0 1d0 2.5d0 0.5d0 4d0 4d0 0d0 5d0)) (count 6)
         (feet (basis-sentinel count)) (measures (basis-sentinel (* 4 count)))
         (found (make-array count :element-type '(unsigned-byte 62) :initial-element 99)))
    (assert (= 0 (nc:nearest-code search controls points (doubles) 1d-13 0d0 feet found measures)))
    (destructuring-bind (by-point by-controls spans bounds reports) (foot-arrays count 2 3)
      (assert (= 0 (nc:differentiate-code search controls points feet by-point by-controls spans bounds reports)))
      (assert (find nearest:derivative-given reports))
      (dotimes (i count)
        (destructuring-bind (one-point one-controls one-span one-bounds one-report) (foot-arrays 1 2 3)
          (assert (= 0 (nc:differentiate-code search controls (subseq points (* 2 i) (* 2 (1+ i))) (subseq feet i (1+ i))
                                              one-point one-controls one-span one-bounds one-report)))
          (assert (and (same-bits-p one-point (subseq by-point (* 2 i) (* 2 (1+ i))))
                       (same-bits-p one-controls (subseq by-controls (* 8 i) (* 8 (1+ i))))
                       (same-bits-p one-bounds (subseq bounds (* 2 i) (* 2 (1+ i))))
                       (= (aref one-span 0) (aref spans i)) (= (aref one-report 0) (aref reports i)))
                  () "Point ~D of the batch differs from its own call." i)))
      (let* ((tally (indices 0))
             (bytes (bytes-a-call (lambda (rounds) (nc:differentiate-loop search controls points feet by-point by-controls
                                                                         spans bounds reports tally rounds))
                                  20000)))
        (assert (= 0 bytes) () "differentiate! allocates ~D bytes a call of ~D points." bytes count)
        (assert (= 0 (aref tally 0)))
        (format t "SPLINE-FOOT-BATCH-PASS allocation: ~D bytes a call of ~D points~%" bytes count)))))

(defun run-foot-derivative-tests ()
  (let ((record (make-foot-record)))
    (foot-known-tests record)
    (foot-formula-tests)
    (foot-refusal-tests)
    (let ((curves (foot-family record)))
      (assert (and (plusp (foot-record-given record)) (plusp (foot-record-ends record))
                   (plusp (foot-record-knots record)) (plusp (foot-record-not-shown record)))
              () "A kind of report was never reached: ~S." record)
      (format t "SPLINE-FOOT-DERIVATIVES-PASS curves=~D points=~D given=~D ends=~D knots=~D not-shown=~D~%" curves
              (foot-record-points record) (foot-record-given record) (foot-record-ends record)
              (foot-record-knots record) (foot-record-not-shown record))
      (format t "SPLINE-FOOT-DERIVATIVES-BOUND worst-error=~,3F of its bound~%" (float (foot-record-ratio record) 1d0))))
  (foot-batch-tests))
