;;;; The derivatives of a foot's angle against docs/conic-ellipse.md. Each is held to the same formula in rational
;;;; intervals, with the sine and cosine of the angle summed from their series; and the formulas themselves are held
;;;; to what they are the derivatives of, the angle of the foot the other calls find when one number is moved a
;;;; little.

(in-package #:coalton-geometry/tests)

(defun iv/ (a b)
  "The quotient of two intervals, the second of one sign."
  (assert (/= 0 (iv-sign b)))
  (let ((quotients (list (/ (car a) (car b)) (/ (car a) (cdr b)) (/ (cdr a) (car b)) (/ (cdr a) (cdr b)))))
    (cons (reduce #'min quotients) (reduce #'max quotients))))

(defun iv-neg (a) (cons (- (cdr a)) (- (car a))))

(defun exact-angle-derivatives (conic point angle)
  "The eight derivatives of a foot's angle at a rational angle, as intervals, or NIL where the slope of the equation
is not of one sign: in the point, the centre, the two radii, the cosine and the sine."
  (let* ((a (iv (rational (aref conic 2)))) (b (iv (rational (aref conic 3))))
         (c (iv (rational (aref conic 4)))) (s (iv (rational (aref conic 5))))
         (px (iv (- (rational (aref point 0)) (rational (aref conic 0)))))
         (py (iv (- (rational (aref point 1)) (rational (aref conic 1)))))
         (x0 (iv+ (iv* c px) (iv* s py))) (y0 (iv- (iv* c py) (iv* s px)))
         (k (iv+ (iv* c c) (iv* s s))) (square (iv- (iv* a a) (iv* b b))) (two (iv 2)))
    (multiple-value-bind (sine cosine) (exact-sine-cosine angle)
      (let* ((both (iv* sine cosine))
             (slope (iv- (iv- (iv* (iv* k square) (iv- (iv* cosine cosine) (iv* sine sine))) (iv* (iv* a x0) cosine))
                         (iv* (iv* b y0) sine)))
             (in-x (iv-neg (iv+ (iv* (iv* a c) sine) (iv* (iv* b s) cosine))))
             (in-y (iv- (iv* (iv* b c) cosine) (iv* (iv* a s) sine))))
        (and (/= 0 (iv-sign slope))
             (mapcar (lambda (numerator) (iv-neg (iv/ numerator slope)))
                     (list in-x in-y (iv-neg in-x) (iv-neg in-y)
                           (iv- (iv* (iv* (iv* two k) a) both) (iv* x0 sine))
                           (iv- (iv* y0 cosine) (iv* (iv* (iv* two k) b) both))
                           (iv+ (iv- (iv* (iv* (iv* two c) square) both) (iv* (iv* a px) sine)) (iv* (iv* b py) cosine))
                           (iv- (iv- (iv* (iv* (iv* two s) square) both) (iv* (iv* a py) sine))
                                (iv* (iv* b px) cosine)))))))))

(defstruct angle-record (points 0) (given 0) (not-shown 0) (ratio 0) (moved 0))

(defun angle-run (search conic points angles)
  (let* ((count (/ (length points) 2)) (out (basis-sentinel (* 8 count))) (bounds (basis-sentinel (* 8 count)))
         (reports (make-array count :element-type '(unsigned-byte 62) :initial-element 99))
         (code (ec:derivatives-code search conic points angles out bounds reports)))
    (assert (= 0 code) () "foot-derivatives! was refused with ~D." code)
    (values out bounds reports)))

(defun angle-check (label conic points angles record &key (search (ellipse:make-feet-search 44 600)))
  "Differentiate, and hold each derivative given to its exact value within the bound written for it."
  (multiple-value-bind (out bounds reports) (angle-run search conic points angles)
    (dotimes (i (/ (length points) 2))
      (incf (angle-record-points record))
      (cond
        ((= (aref reports i) ellipse:derivative-given)
         (incf (angle-record-given record))
         (let ((exact (exact-angle-derivatives conic (subseq points (* 2 i) (* 2 (1+ i))) (rational (aref angles i)))))
           (assert exact () "~A, point ~D: derivatives were given where the slope is not of one sign." label i)
           (loop :for interval :in exact :for j :from 0
                 :do (let* ((computed (aref out (+ (* 8 i) j))) (bound (aref bounds (+ (* 8 i) j)))
                            (off (max (abs (- (rational computed) (car interval)))
                                      (abs (- (rational computed) (cdr interval))))))
                       (assert (and (basis-finite-p computed) (basis-finite-p bound) (>= bound 0)))
                       (assert (<= off (rational bound)) ()
                               "~A, point ~D, derivative ~D: ~S is off its exact value ~E by ~E, and its bound is ~E." label i
                               j computed (float (car interval) 1d0) (float off 1d0) bound)
                       (when (plusp bound)
                         (setf (angle-record-ratio record) (max (angle-record-ratio record) (/ off (rational bound)))))))))
        (t
         (when (= (aref reports i) ellipse:derivative-not-shown) (incf (angle-record-not-shown record)))
         (assert (and (every #'sb-ext:float-nan-p (subseq out (* 8 i) (* 8 (1+ i))))
                      (every #'sb-ext:float-nan-p (subseq bounds (* 8 i) (* 8 (1+ i)))))
                 () "~A, point ~D: report ~D, and a number was written." label i (aref reports i)))))
    (values out reports)))

(defun angle-moved-tests (record)
  "The formulas against the feet. Each of the eight numbers is moved by 2^-22, the foot followed from where it was,
and the angle moves by the derivative times that, to the second order."
  (let ((search (ellipse:make-feet-search 44 600)) (step (expt 2d0 -22)))
    (dolist (state (list (list (doubles 0.5d0 -0.25d0 5d0 2d0 (cos 0.4d0) (sin 0.4d0)) (doubles 6d0 3d0))
                         (list (doubles 0d0 0d0 2d0 3.5d0 0.6d0 0.8d0) (doubles 0.3d0 0.4d0))
                         (list (doubles 1d0 1d0 3d0 3d0 1d0 0d0) (doubles 4d0 5d0))))
      (destructuring-bind (conic point) state
        (multiple-value-bind (feet marks) (ellipse-run search conic point 0d0 0d0)
          (dotimes (j (aref marks 0))
            (let ((angle (aref feet (* 5 j))) (kind (aref marks (+ 4 j))))
              (multiple-value-bind (out reports) (angle-check "a foot differentiated" conic point (doubles angle) record :search search)
                (when (= (aref reports 0) ellipse:derivative-given)
                  ;; The eight numbers, in the order of the derivatives: the point, the centre, the radii, the pair.
                  (loop :for (which index) :in '((:point 0) (:point 1) (:conic 0) (:conic 1) (:conic 2) (:conic 3)
                                                 (:conic 4) (:conic 5))
                        :for place :from 0
                        :do (let ((moved-conic (copy-seq conic)) (moved-point (copy-seq point)))
                              (if (eq which :point) (incf (aref moved-point index) step) (incf (aref moved-conic index) step))
                              (multiple-value-bind (held held-reports)
                                  (held-run search moved-conic moved-point (doubles angle) (indices kind) 0d0)
                                (when (= (aref held-reports 0) ellipse:held-foot)
                                  (let ((quotient (/ (- (aref held 0) angle) step)) (derivative (aref out place)))
                                    (incf (angle-record-moved record))
                                    (assert (<= (abs (- quotient derivative)) (* 1d-3 (max 1d-3 (abs derivative)))) ()
                                            "Number ~D moved: the angle moves by ~S a unit, and the formula gives ~S."
                                            place quotient derivative)))))))))))))))

(defun angle-known-tests (record)
  ;; A circle of radius 2 about the origin: the angle of a point's nearest foot is the point's own direction, and
  ;; from (3, 4) its derivatives in the point are (-4, 3) / 25. A circle's angle does not depend on its radii
  ;; when both are moved together, so the derivatives in the two radii are equal and opposite.
  (let ((round (doubles 0d0 0d0 2d0 2d0 1d0 0d0)) (angle (atan 4d0 3d0)))
    (multiple-value-bind (out reports) (angle-check "a circle" round (doubles 3d0 4d0) (doubles angle) record)
      (assert (and (= (aref reports 0) ellipse:derivative-given)
                   (<= (abs (- (aref out 0) -0.16d0)) 1d-15) (<= (abs (- (aref out 1) 0.12d0)) 1d-15)
                   (<= (abs (+ (aref out 2) (aref out 0))) 1d-16) (<= (abs (+ (aref out 3) (aref out 1))) 1d-16)
                   (<= (abs (+ (aref out 4) (aref out 5))) 1d-15))
              () "A circle from (3, 4): ~S." out)))
  ;; On the evolute's cusp at 21/5, at the angle of the three feet that are one: the slope is zero, and nothing is
  ;; shown. Radii too large to hold.
  (multiple-value-bind (out reports)
      (angle-check "a cusp of the evolute" (doubles 0d0 0d0 5d0 2d0 1d0 0d0) (doubles 4.2d0 0d0) (doubles 0d0) record)
    (declare (ignore out))
    (assert (= (aref reports 0) ellipse:derivative-not-shown)))
  (multiple-value-bind (out reports)
      (angle-check "radii too large" (doubles 0d0 0d0 1d200 1d199 1d0 0d0) (doubles 1d0 1d0) (doubles 0.3d0) record)
    (declare (ignore out))
    (assert (= (aref reports 0) ellipse:derivative-not-held)))
  ;; Beside the cusp, at angles where the slope as computed is not zero and is within its error of it: not shown.
  ;; The slope there is near -31.5 times the square of the angle, and its error near 1.5e-13.
  (multiple-value-bind (out reports)
      (angle-check "beside a cusp of the evolute" (doubles 0d0 0d0 5d0 2d0 1d0 0d0) (doubles 4.2d0 0d0 4.2d0 0d0)
                   (doubles 3d-8 -2d-8) record)
    (declare (ignore out))
    (assert (every (lambda (report) (= report ellipse:derivative-not-shown)) reports)))
  (flet ((every-foot (label conic points)
           (multiple-value-bind (feet marks) (ellipse-run (ellipse:make-feet-search 44 600) conic points 0d0 0d0)
             (let ((given 0))
               (dotimes (i (/ (length points) 2) given)
                 (dotimes (j (aref marks (* 8 i)))
                   (multiple-value-bind (out reports)
                       (angle-check label conic (subseq points (* 2 i) (* 2 (1+ i))) (doubles (aref feet (+ (* 20 i) (* 5 j))))
                                    record)
                     (declare (ignore out))
                     (when (= (aref reports 0) ellipse:derivative-given) (incf given)))))))))
    ;; A cosine and a sine of no one angle: the length of the pair is in the derivatives in the radii.
    (assert (>= (every-foot "a pair of no one angle" (doubles 1d0 2d0 5d0 2d0 1.2d0 0.5d0) (doubles 7d0 4d0 1.2d0 2.1d0)) 4))
    (assert (>= (every-foot "a short pair" (doubles 1d0 2d0 5d0 2d0 -0.3d0 0.1d0) (doubles 3d0 1d0 1.1d0 2.05d0)) 4))
    ;; A long flat ellipse seen from far along its short axis, where the rounding of the point turned back is most
    ;; of the error of the derivatives in the radii.
    (assert (>= (every-foot "a flat ellipse seen from far along its short axis" (doubles 0d0 0d0 1000d0 1d-3 0.6d0 0.8d0)
                            (doubles -8d7 6d7 -80000003d0 60000005d0 79999999d0 -60000002d0))
                4))
    ;; Just inside the evolute, where two feet are about to become one: the slope at each is small, the difference
    ;; of terms a thousand times its size, and its own error is most of the error of a derivative.
    (let ((given 0))
      (dolist (angle '(0.4d0 0.8d0 1.2d0 -0.7d0 2.2d0))
        (dolist (inside '(1d-4 1d-6 1d-8))
          (incf given (every-foot "just inside the evolute" (doubles 0d0 0d0 5d0 2d0 1d0 0d0)
                                  (doubles (* (- 1d0 inside) 4.2d0 (expt (cos angle) 3))
                                           (* (- 1d0 inside) -10.5d0 (expt (sin angle) 3)))))))
      (assert (>= given 30) () "Just inside the evolute ~D feet were differentiated." given)))
  ;; Angles whose sine is too small to be a normal number.
  (angle-check "a foot's angle of 10^-300 and of the smallest number" (doubles 0d0 0d0 5d0 2d0 1d0 0d0)
               (doubles 9d0 1d-300 9d0 0d0) (doubles 1d-300 least-positive-double-float) record)
  (format t "CONIC-ELLIPSE-DERIVATIVES-KNOWN-PASS~%"))

(defun angle-family (record)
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
                    (dotimes (j (aref marks (* 8 i)))
                      (angle-check (format nil "radii ~S ~S, rotation ~S, foot ~D of point ~D" a b rotation j i) conic
                                   (subseq points (* 2 i) (* 2 (1+ i))) (doubles (aref feet (+ (* 20 i) (* 5 j)))) record
                                   :search search))))))))))
    ellipses))

(defun angle-refusal-tests ()
  (let ((search (ellipse:make-feet-search 44 600)) (conic (ellipse-of 0d0 0d0 5d0 2d0 0.3d0)) (points (doubles 6d0 3d0 1d0 1d0)))
    (flet ((refused (code what &key (conic conic) (points points) (angles (doubles 0.5d0 1d0)) (sizes '(16 16 2)))
             (let* ((out (basis-sentinel (first sizes))) (bounds (basis-sentinel (second sizes)))
                    (reports (make-array (third sizes) :element-type '(unsigned-byte 62) :initial-element 99))
                    (found (ec:derivatives-code search conic points angles out bounds reports)))
               (assert (= found code) () "~A: wanted status ~D and got ~D." what code found)
               (assert (and (basis-untouched-p out) (basis-untouched-p bounds) (every (lambda (x) (= x 99)) reports)) ()
                       "~A: refused, and something was written." what))))
      (refused 1 "an ellipse of five numbers" :conic (doubles 0d0 0d0 5d0 2d0 1d0))
      (refused 1 "points that are not whole" :points (doubles 6d0 3d0 1d0))
      (refused 1 "an angle too few" :angles (doubles 0.5d0))
      (refused 1 "an angle too many" :angles (doubles 0.5d0 1d0 2d0))
      (refused 1 "derivatives too short" :sizes '(15 16 2))
      (refused 1 "bounds too long" :sizes '(16 17 2))
      (refused 1 "reports too many" :sizes '(16 16 3))
      (dolist (bad (list sb-ext:double-float-positive-infinity
                         (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
        (refused 3 "a point that is not finite" :points (doubles 6d0 3d0 bad 1d0))
        (refused 3 "an angle that is not finite" :angles (doubles 0.5d0 bad))
        (refused 3 "a number of the ellipse that is not finite" :conic (doubles 0d0 bad 5d0 2d0 1d0 0d0)))
      (refused 4 "a radius of zero" :conic (doubles 0d0 0d0 0d0 2d0 1d0 0d0))
      (refused 5 "a rotation of no direction" :conic (doubles 0d0 0d0 5d0 2d0 0d0 0d0)))
    (assert (= 0 (ec:derivatives-code search conic (doubles) (doubles) (doubles) (doubles) (indices))))
    (let ((eight (basis-sentinel 8)))
      (assert (= 108 (ec:derivatives-code search conic (doubles 6d0 3d0) (doubles 0.5d0) eight eight (indices 9)))))
    (format t "CONIC-ELLIPSE-DERIVATIVES-REFUSALS-PASS~%")))

(defun angle-batch-tests ()
  (let* ((search (ellipse:make-feet-search 44 600)) (conic (ellipse-of 1d0 -2d0 5d0 2d0 0.7d0))
         (points (doubles 6d0 3d0 1d0 -2d0 1.1d0 -1.9d0 -4d0 0d0)) (angles (doubles 0.2d0 1.5d0 -1.4d0 9d0)) (count 4))
    (multiple-value-bind (out bounds reports) (angle-run search conic points angles)
      (assert (find ellipse:derivative-given reports))
      (dotimes (i count)
        (multiple-value-bind (one-out one-bounds one-report)
            (angle-run search conic (subseq points (* 2 i) (* 2 (1+ i))) (subseq angles i (1+ i)))
          (assert (and (same-bits-p one-out (subseq out (* 8 i) (* 8 (1+ i))))
                       (same-bits-p one-bounds (subseq bounds (* 8 i) (* 8 (1+ i))))
                       (= (aref one-report 0) (aref reports i)))
                  () "Point ~D of the batch differs from its own call." i)))
      (let* ((tally (indices 0))
             (bytes (bytes-a-call (lambda (rounds) (ec:derivatives-loop search conic points angles out bounds reports tally rounds))
                                  20000)))
        (assert (= 0 bytes) () "foot-derivatives! allocates ~D bytes a call of ~D points." bytes count)
        (assert (= 0 (aref tally 0)))
        (format t "CONIC-ELLIPSE-DERIVATIVES-BATCH-PASS allocation: ~D bytes a call of ~D points~%" bytes count)))))

(defun run-angle-derivative-tests ()
  (let ((record (make-angle-record)))
    (angle-known-tests record)
    (angle-moved-tests record)
    (angle-refusal-tests)
    (let ((ellipses (angle-family record)))
      (assert (and (plusp (angle-record-given record)) (plusp (angle-record-not-shown record))
                   (>= (angle-record-moved record) 40))
              () "A kind of answer was never reached: ~S." record)
      (format t "CONIC-ELLIPSE-DERIVATIVES-PASS ellipses=~D feet=~D given=~D not-shown=~D numbers-moved=~D~%" ellipses
              (angle-record-points record) (angle-record-given record) (angle-record-not-shown record)
              (angle-record-moved record))
      (format t "CONIC-ELLIPSE-DERIVATIVES-BOUND worst-error=~,3F of its bound~%" (float (angle-record-ratio record) 1d0))))
  (angle-batch-tests))
