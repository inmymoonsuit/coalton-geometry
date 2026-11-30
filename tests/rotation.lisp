;;;; The rotation module against docs/rotation.md. The exponential is held to the series of the sine and the cosine
;;;; summed in rational intervals; composition, normalisation and action to rational arithmetic; and the logarithm
;;;; to the exponential, since a vector is the logarithm of a quaternion where its exact exponential is that
;;;; quaternion.

(in-package #:coalton-geometry/tests)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (sb-ext:add-package-local-nickname "ROTATION" "COALTON-GEOMETRY/ROTATION")
  (sb-ext:add-package-local-nickname "RC" "COALTON-GEOMETRY/TESTS/ROTATION-CALLERS"))

;;; ---- Exact references ------------------------------------------------------------------------

(defun iv-length (numbers)
  "An interval that holds the length of a list of rationals."
  (iv-sqrt (iv (reduce #'+ (mapcar (lambda (x) (* x x)) numbers)))))

(defun exact-exp (vector)
  "The quaternion (cos(angle / 2), sin(angle / 2) / angle times the vector) of a rational rotation vector, as four
intervals with no sign chosen, and an upper bound of the angle."
  (if (every #'zerop vector)
      (values (list (iv 1) (iv 0) (iv 0) (iv 0)) 0)
      (let* ((angle (iv-length vector)) (half (iv (/ (car angle) 2) (/ (cdr angle) 2)))
             (middle (iv-middle half)) (radius (/ (- (cdr half) (car half)) 2)))
        (multiple-value-bind (sine cosine)
            (if (< (cdr half) (expt 2 -60))
                ;; The summed series is good to 2^-150 of one, which is nothing beside a sine this small. Here the
                ;; sine of h lies between h (1 - h^2 / 6) and h, and the cosine between 1 - h^2 / 2 and 1.
                (values (iv (* (car half) (- 1 (/ (* (cdr half) (cdr half)) 6))) (cdr half))
                        (iv (- 1 (/ (* (cdr half) (cdr half)) 2)) 1))
                ;; The sine and the cosine move by no more than their argument does.
                (multiple-value-bind (sine cosine) (shape-sine-cosine middle)
                  (values (iv (- (car sine) radius) (+ (cdr sine) radius)) (iv (- (car cosine) radius) (+ (cdr cosine) radius)))))
          (let ((factor (iv/ sine angle)))
            (values (cons cosine (mapcar (lambda (x) (iv* factor (iv x))) vector)) (cdr angle)))))))

(defun exact-unit (quaternion)
  "A rational quaternion over its length, as four intervals."
  (let ((length (iv-length quaternion)))
    (mapcar (lambda (x) (iv/ (iv x) length)) quaternion)))

(defun exact-product (a b)
  (destructuring-bind (aw ax ay az) a
    (destructuring-bind (bw bx by bz) b
      (list (- (* aw bw) (* ax bx) (* ay by) (* az bz))
            (+ (* aw bx) (* bw ax) (* ay bz) (- (* az by)))
            (+ (* aw by) (* bw ay) (* az bx) (- (* ax bz)))
            (+ (* aw bz) (* bw az) (* ax by) (- (* ay bx)))))))

(defun exact-cross (a b)
  (destructuring-bind (ax ay az) a
    (destructuring-bind (bx by bz) b
      (list (- (* ay bz) (* az by)) (- (* az bx) (* ax bz)) (- (* ax by) (* ay bx))))))

(defun exact-turned (quaternion vector)
  "x + 2 w (u cross x) + 2 u cross (u cross x), exactly."
  (let* ((w (first quaternion)) (u (rest quaternion)) (first-cross (exact-cross u vector)) (second-cross (exact-cross u first-cross)))
    (mapcar (lambda (x a b) (+ x (* 2 w a) (* 2 b))) vector first-cross second-cross)))

;;; ---- Holding what is written -----------------------------------------------------------------

(defstruct rotation-record (answers 0) (not-held 0) (half-turns 0) (no-rotation 0) (ratio 0))

(defun rotation-reports (count)
  (make-array count :element-type '(unsigned-byte 62) :initial-element 99))

(defun rotation-hold (label what computed interval bound record &key either-sign)
  "One number written against an interval, or against it and its negative where the sign was not to be known."
  (assert (basis-finite-p computed) () "~A, ~A: ~S is written as given." label what computed)
  (let* ((off (shape-off computed interval))
         (off (if either-sign (min off (shape-off (- computed) interval)) off)))
    (assert (<= off bound) () "~A, ~A: ~S is off its exact value ~E by ~E, and its bound is ~E." label what computed
            (float (iv-middle interval) 1d0) (float off 1d0) (float bound 1d0))
    (when (plusp bound)
      (setf (rotation-record-ratio record) (max (rotation-record-ratio record) (/ off bound))))))

(defun half-turn-reported (label i report scalar reach record)
  "Whether the report is a half turn's. It may be one only where the exact scalar part is within REACH of nothing, and
then the quaternion written may be either of the two: every number is held up to the sign of the whole."
  (assert (or (= report rotation:rotation-given) (= report rotation:rotation-half-turn)) () "~A, ~D: report ~D." label i report)
  (when (= report rotation:rotation-half-turn)
    (assert (<= (iv-most scalar) reach) ()
            "~A, ~D: reported as a half turn, and its scalar part is ~E, beyond the reach of ~E." label i
            (float (iv-most scalar) 1d0) (float reach 1d0))
    (incf (rotation-record-half-turns record)))
  (= report rotation:rotation-half-turn))

(defun rationals-of (array from count)
  (loop :for k :from from :below (+ from count) :collect (rational (aref array k))))

(defun exp-run (vectors)
  (let* ((count (/ (length vectors) 3)) (out (basis-sentinel (* 4 count))) (reports (rotation-reports count)))
    (assert (= 0 (rc:exp-code vectors out reports)))
    (values out reports)))

(defun log-run (quaternions)
  (let* ((count (/ (length quaternions) 4)) (out (basis-sentinel (* 3 count))) (reports (rotation-reports count)))
    (assert (= 0 (rc:log-code quaternions out reports)))
    (values out reports)))

(defun compose-run (a b)
  (let* ((count (/ (length a) 4)) (out (basis-sentinel (* 4 count))) (reports (rotation-reports count)))
    (assert (= 0 (rc:compose-code a b out reports)))
    (values out reports)))

(defun normalize-run (quaternions)
  (let* ((count (/ (length quaternions) 4)) (out (basis-sentinel (* 4 count))) (reports (rotation-reports count)))
    (assert (= 0 (rc:normalize-code quaternions out reports)))
    (values out reports)))

(defun rotate-run (quaternions vectors)
  (let* ((count (/ (length vectors) 3)) (out (basis-sentinel (* 3 count))) (reports (rotation-reports count)))
    (assert (= 0 (rc:rotate-code quaternions vectors out reports)))
    (values out reports)))

(defun exp-check (label vectors record)
  "The exponential of each vector, with a scalar part not below zero: the scalar part held to its exact value within
2^-50 (1 + angle), and each number of the vector part within 2^-50 (1 + angle) of the angle, so that a small rotation
is held as closely as a large one."
  (multiple-value-bind (out reports) (exp-run vectors)
    (dotimes (i (/ (length vectors) 3))
      (incf (rotation-record-answers record))
      (multiple-value-bind (exact angle) (exact-exp (rationals-of vectors (* 3 i) 3))
        (let* ((sign (iv-sign (first exact))) (scalar-bound (* (expt 2 -50) (+ 1 angle)))
               (vector-bound (+ (expt 2 -1074) (* scalar-bound (min 1 angle))))
               (half-turn (half-turn-reported label i (aref reports i) (first exact) (* 2 scalar-bound) record)))
          (assert (and (>= (aref out (* 4 i)) 0d0) (plusp (float-sign (aref out (* 4 i))))) ()
                  "~A, vector ~D: a scalar part below zero, or minus zero." label i)
          (loop :for interval :in exact :for j :from 0
                :do (rotation-hold label (format nil "vector ~D, number ~D of its quaternion" i j) (aref out (+ (* 4 i) j))
                                   (if (minusp sign) (iv-neg interval) interval) (if (zerop j) scalar-bound vector-bound) record
                                   :either-sign half-turn)))))
    out))

(defun log-check (label quaternions record)
  "The logarithm of each quaternion: a vector of length at most a half turn whose exact exponential is the quaternion
over its length, to within 2^-49 over pi, which holds the vector to within 2^-49 of the logarithm."
  (multiple-value-bind (out reports) (log-run quaternions)
    (dotimes (i (/ (length quaternions) 4))
      (let* ((report (aref reports i)) (quaternion (rationals-of quaternions (* 4 i) 4))
             (most (reduce #'max quaternion :key #'abs)))
        (cond
          ((= report rotation:rotation-no-rotation)
           (incf (rotation-record-no-rotation record))
           (assert (and (zerop most) (every #'sb-ext:float-nan-p (subseq out (* 3 i) (* 3 (1+ i))))) ()
                   "~A, quaternion ~D: reported as no rotation." label i))
          (t
           (assert (plusp most))
           ;; The half turn's report is said of the scalar part as the call divides it, to its own rounding.
           (let ((share (/ (abs (first quaternion)) most)))
             (cond ((<= share (* (expt 2 -50) (- 1 (expt 2 -52))))
                    (assert (= report rotation:rotation-half-turn) () "~A, quaternion ~D: a half turn not reported." label i))
                   ((>= share (* (expt 2 -50) (+ 1 (expt 2 -52))))
                    (assert (= report rotation:rotation-given) () "~A, quaternion ~D: report ~D." label i report))))
           (when (= report rotation:rotation-half-turn) (incf (rotation-record-half-turns record)))
           (incf (rotation-record-answers record))
           (let* ((vector (rationals-of out (* 3 i) 3)) (exact (exact-exp vector)) (unit (exact-unit quaternion))
                  (way (if (minusp (first quaternion)) -1 1))
                  (bound (/ (expt 2 -49) 355/113))
                  (apart (lambda (sign)
                           (loop :for a :in exact :for b :in unit
                                 :sum (expt (max (abs (- (car a) (* sign way (cdr b)))) (abs (- (cdr a) (* sign way (car b))))
                                                 (abs (- (car a) (* sign way (car b)))) (abs (- (cdr a) (* sign way (cdr b)))))
                                            2))))
                  ;; At a half turn the vector may be of either quaternion.
                  (squared (if (= report rotation:rotation-half-turn) (min (funcall apart 1) (funcall apart -1)) (funcall apart 1))))
             (assert (every #'basis-finite-p (subseq out (* 3 i) (* 3 (1+ i)))))
             (assert (<= (car (iv-length vector)) (+ 31416/10000 (expt 2 -40))) ()
                     "~A, quaternion ~D: a vector longer than a half turn." label i)
             (assert (<= squared (* bound bound)) ()
                     "~A, quaternion ~D: the exponential of the vector written is ~E from the quaternion, and may be ~E." label i
                     (sqrt (float squared 1d0)) (float bound 1d0))
             (setf (rotation-record-ratio record)
                   (max (rotation-record-ratio record) (rational (sqrt (float (/ squared (* bound bound)) 1d0))))))))))
    (values out reports)))

(defun signed-hold (label i exact out width bound record &key either-sign given-sign)
  "A quaternion written against its exact numbers, with the sign that makes its scalar part not below zero: the sign
of the exact scalar part, or GIVEN-SIGN where the call takes it from its input; either, at a half turn reported."
  (let ((sign (or given-sign (cond ((plusp (iv-sign (first exact))) 1) ((minusp (iv-sign (first exact))) -1) (t 0)))))
    (assert (and (>= (aref out (* width i)) 0d0) (plusp (float-sign (aref out (* width i))))) ()
            "~A, ~D: a scalar part below zero, or minus zero." label i)
    (loop :for interval :in exact :for j :from 0
          :do (rotation-hold label (format nil "~D, number ~D" i j) (aref out (+ (* width i) j))
                             (if (minusp sign) (iv-neg interval) interval) bound record
                             :either-sign (or either-sign (and (zerop sign) (plusp j)))))))

(defun compose-check (label a b record)
  (multiple-value-bind (out reports) (compose-run a b)
    (dotimes (i (/ (length a) 4))
      (incf (rotation-record-answers record))
      (let* ((first (rationals-of a (* 4 i) 4)) (second (rationals-of b (* 4 i) 4)) (exact (mapcar #'iv (exact-product first second)))
             (bound (+ (expt 2 -1073) (* (expt 2 -50) (cdr (iv-length first)) (cdr (iv-length second)))))
             (most (reduce #'max (rest exact) :key #'iv-most)))
        ;; A half turn's report is of a scalar part within 2^-50 of the largest of the others, to their rounding.
        (signed-hold label i exact out 4 bound record
                     :either-sign (half-turn-reported label i (aref reports i) (first exact) (+ bound (* (expt 2 -49) most)) record))))
    (values out reports)))

(defun normalize-check (label quaternions record)
  (multiple-value-bind (out reports) (normalize-run quaternions)
    (dotimes (i (/ (length quaternions) 4))
      (incf (rotation-record-answers record))
      (let* ((given (rationals-of quaternions (* 4 i) 4)) (exact (exact-unit given)))
        (half-turn-reported label i (aref reports i) (first exact) (expt 2 -49) record)
        ;; The sign is the given scalar part's own, however small it is beside the rest.
        (signed-hold label i exact out 4 (+ (expt 2 -1074) (expt 2 -51)) record :given-sign (if (minusp (first given)) -1 1))))
    (values out reports)))

(defun rotate-check (label quaternions vectors record)
  (multiple-value-bind (out reports) (rotate-run quaternions vectors)
    (dotimes (i (/ (length vectors) 3))
      (assert (= (aref reports i) rotation:rotation-given))
      (incf (rotation-record-answers record))
      (let* ((quaternion (rationals-of quaternions (* 4 i) 4)) (vector (rationals-of vectors (* 3 i) 3))
             (bound (+ (expt 2 -1072)
                       (* (expt 2 -49) (cdr (iv-length vector)) (+ 1 (reduce #'+ (mapcar (lambda (x) (* x x)) quaternion)))))))
        (loop :for exact :in (exact-turned quaternion vector) :for j :from 0
              :do (rotation-hold label (format nil "vector ~D, number ~D" i j) (aref out (+ (* 3 i) j)) (iv exact) bound record))))
    out))

;;; ---- The tests -------------------------------------------------------------------------------

(defun rotation-review-tests (record)
  "The inputs the batch's reviewer found, each held to what the contract says after it."
  (flet ((near (found wanted) (<= (abs (- found wanted)) (* 1d-15 (max 1d0 (abs wanted))))))
    ;; A quarter turn about (0.6, 0.8, 0) with itself is a half turn, to the rounding of its numbers: the product's
    ;; scalar part is nothing, the report says so, and the vector part is the axis or its negative.
    (let ((quarter (doubles 0.7071067811865476d0 0.4242640687119285d0 0.5656854249492381d0 0d0)))
      (multiple-value-bind (out reports) (compose-check "a quarter turn with itself" quarter quarter record)
        (assert (and (= (aref reports 0) rotation:rotation-half-turn) (near (abs (aref out 1)) 0.6d0) (near (abs (aref out 2)) 0.8d0)))))
    (multiple-value-bind (out reports)
        (compose-check "a scalar part of -2^-104" (doubles (+ 1d0 double-float-epsilon) 1d0 0d0 0d0)
                       (doubles (- 1d0 double-float-epsilon) 1d0 0d0 0d0) record)
      (assert (and (= (aref reports 0) rotation:rotation-half-turn) (near (abs (aref out 1)) 2d0))))
    ;; A product whose scalar part is minus zero is written with zero.
    (multiple-value-bind (out reports) (compose-check "minus one and i" (doubles -1d0 0d0 0d0 0d0) (doubles 0d0 1d0 0d0 0d0) record)
      (assert (and (= (aref reports 0) rotation:rotation-half-turn) (plusp (float-sign (aref out 0))))))
    ;; Vectors whose length is within rounding of a half turn, on each side, and one of many turns whose half
    ;; angle's cosine is within the angle's own rounding of nothing.
    (let ((reports (nth-value 1 (exp-run (doubles 1.109614523049917d0 2.9391087103620483d0 0d0
                                                  -1.4148338855322724d0 0.5014515406334287d0 2.7597818446093476d0
                                                  -4.751086764835481d13 -2.5947892792664074d13 -2.219072891977296d12)))))
      (assert (equalp reports (indices 2 2 2)) () "Half turns to their rounding: reports ~S." reports))
    (exp-check "half turns to their rounding" (doubles 1.109614523049917d0 2.9391087103620483d0 0d0
                                                       -1.4148338855322724d0 0.5014515406334287d0 2.7597818446093476d0)
               record)
    ;; A scalar part below zero and too small to keep its sign once it is divided by the rest: the sign is taken
    ;; from it as given, and the vector part is turned about.
    (multiple-value-bind (out reports)
        (normalize-check "a scalar part of the smallest number, below zero"
                         (doubles (- least-positive-double-float) 4d0 0d0 0d0 -1d-200 1d150 2d150 -3d150 -0d0 1d0 0d0 0d0) record)
      (assert (and (equalp reports (indices 2 2 2)) (= (aref out 1) -1d0) (minusp (aref out 5)) (plusp (aref out 7))
                   (= (aref out 9) 1d0))
              () "Scalar parts too small to keep a sign: ~S." out))
    ;; A rotation of 10^-162 has a logarithm: the vector part is not squared away beside the scalar part.
    (multiple-value-bind (out reports) (log-check "rotations too small to square" (doubles 1d0 1d-162 0d0 0d0 1d100 1d-80 0d0 0d0
                                                                                    1d0 3d-320 -4d-320 0d0)
                                                  record)
      (assert (and (equalp reports (indices 0 0 0)) (near (aref out 0) 2d-162) (near (aref out 3) 2d-180)
                   (<= (abs (- (aref out 6) 6d-320)) 1d-322) (<= (abs (+ (aref out 7) 8d-320)) 1d-322))
              () "Rotations too small to square: ~S." out))
    ;; A vector at the top of the format under a rotation of length one is turned, not refused.
    (multiple-value-bind (out reports)
        (rotate-run (doubles 0d0 0d0 0d0 1d0 0d0 0d0 0d0 1d0 0.5d0 0.5d0 0.5d0 0.5d0)
                    (doubles 1d308 0d0 0d0 most-positive-double-float 0d0 0d0 0d0 1.5d308 -1d308))
      (assert (and (equalp reports (indices 0 0 0)) (= (aref out 0) -1d308) (= (aref out 3) (- most-positive-double-float))
                   (near (aref out 6) -1d308) (near (aref out 8) 1.5d308))
              () "Vectors at the top of the format: ~S, ~S." out reports))
    (rotate-check "vectors of 2^1010 under ordinary rotations" (doubles 0.5d0 0.5d0 -0.5d0 0.5d0 0.6d0 0d0 0.8d0 0d0)
                  (doubles (expt 2d0 1010) (* -3 (expt 2d0 1008)) (expt 2d0 1001) (* 5 (expt 2d0 1015)) 1d300 -1d290) record)
    ;; Products and vectors turned that are too small to be normal numbers are right to the last place they have.
    (compose-check "a product too small" (doubles 1d-162 0d0 0d0 0d0 3d-160 1d-161 0d0 -2d-161) (doubles 1.5d-162 0d0 0d0 0d0 1d-163 0d0 5d-162 0d0)
                   record)
    (rotate-check "a vector of the smallest numbers" (doubles 0.5d0 0d0 0.5d0 0d0 0.6d0 0d0 0d0 0.8d0)
                  (doubles least-positive-double-float 0d0 0d0 1d-320 -3d-321 5d-322) record)))

(defun rotation-known-tests (record)
  (flet ((near (found wanted) (<= (abs (- found wanted)) 1d-15)))
    ;; A quarter turn about z: the quaternion (cos 45, 0, 0, sin 45), which takes x to y.
    (let* ((quarter (/ pi 2)) (out (exp-check "a quarter turn about z" (doubles 0d0 0d0 quarter) record)))
      (assert (and (near (aref out 0) (sqrt 0.5d0)) (near (aref out 3) (sqrt 0.5d0))))
      (let ((turned (rotate-check "x turned a quarter about z" out (doubles 1d0 0d0 0d0) record)))
        (assert (and (near (aref turned 0) 0d0) (near (aref turned 1) 1d0) (near (aref turned 2) 0d0))))
      ;; A quarter turn about z after a quarter turn about x takes y to z and then leaves it: z.
      (let* ((about-x (exp-check "a quarter turn about x" (doubles quarter 0d0 0d0) record))
             (both (compose-check "z after x" out about-x record))
             (turned (rotate-check "y turned by both" both (doubles 0d0 1d0 0d0) record)))
        (assert (and (near (aref turned 0) 0d0) (near (aref turned 1) 0d0) (near (aref turned 2) 1d0))
                () "A quarter turn about x and then about z takes y to ~S." turned)))
    ;; No rotation, and three quarters of a turn, which is a quarter turn the other way and is written so.
    (let ((out (exp-check "no rotation and three quarters of a turn" (doubles 0d0 0d0 0d0 0d0 (* 1.5d0 pi) 0d0) record)))
      (assert (and (equalp (subseq out 0 4) (doubles 1d0 0d0 0d0 0d0)) (near (aref out 4) (sqrt 0.5d0))
                   (near (aref out 6) (- (sqrt 0.5d0))))))
    ;; The logarithm of a half turn about z, with its report; and of the same with a scalar part of 2^-60 either
    ;; way, which are the two vectors that are one rotation.
    (multiple-value-bind (out reports)
        (log-check "half turns" (doubles 0d0 0d0 0d0 1d0 (expt 2d0 -60) 0d0 0d0 1d0 (- (expt 2d0 -60)) 0d0 0d0 1d0
                                         0d0 0d0 0d0 0d0 1d0 0d0 0d0 0d0 3d0 0d0 4d0 0d0)
                   record)
      (assert (and (equalp reports (indices 2 2 2 3 0 0))
                   (near (aref out 2) pi) (near (aref out 5) pi) (near (aref out 8) (- pi))
                   (equalp (subseq out 12 15) (doubles 0d0 0d0 0d0))
                   (near (aref out 16) (* 2 (atan 4d0 3d0))))
              () "Half turns: ~S, ~S." out reports)))
  ;; Too large to hold: a vector whose length is above the largest double; a product of quaternions of 10^200; a
  ;; vector of 10^200 turned by a quaternion of 10^100.
  (multiple-value-bind (out reports) (exp-run (doubles 1.5d308 1.5d308 0d0 1d300 0d0 0d0))
    ;; An angle of 10^300 is known to no better than many turns, so its quaternion is of length one and is reported
    ;; as within reach of a half turn, as any angle above 2^50 is.
    (assert (and (equalp reports (indices 1 2)) (every #'sb-ext:float-nan-p (subseq out 0 4))
                 (<= (abs (- 1d0 (reduce #'+ (map 'list (lambda (x) (* x x)) (subseq out 4 8))))) 1d-15))))
  (multiple-value-bind (out reports)
      (compose-run (doubles 1d200 1d200 0d0 0d0 1d200 0d0 0d0 0d0 0d0 1d200 0d0 0d0 0d0 0d0 1d200 0d0 0d0 0d0 0d0 1d200)
                   (doubles 1d200 0d0 1d200 0d0 0d0 1d200 0d0 0d0 0d0 0d0 1d200 0d0 0d0 0d0 0d0 1d200 0d0 1d200 0d0 0d0))
    ;; The scalar part alone too large; then each of the three others alone.
    (assert (and (equalp reports (indices 1 1 1 1 1)) (every #'sb-ext:float-nan-p out))))
  (multiple-value-bind (out reports)
      (rotate-run (doubles 1d100 0d0 0d0 1d100 1d100 1d100 0d0 0d0 1d100 0d0 1d100 0d0)
                  (doubles 0d0 1d200 0d0 0d0 0d0 1d200 1d200 0d0 0d0))
    ;; Each of the three numbers alone too large.
    (assert (and (equalp reports (indices 1 1 1)) (every #'sb-ext:float-nan-p out))))
  (incf (rotation-record-not-held record) 9)
  (multiple-value-bind (out reports) (normalize-run (doubles 0d0 0d0 0d0 0d0 0d0 -3d300 0d0 4d300))
    (assert (and (equalp reports (indices 3 2)) (every #'sb-ext:float-nan-p (subseq out 0 4))
                 (equalp (subseq out 4 8) (doubles 0d0 -0.6d0 0d0 0.8d0)))))
  (rotation-review-tests record)
  (format t "ROTATION-KNOWN-PASS~%"))

(defun rotation-family (record)
  "Vectors of every size, across the start of the series and the half turn; quaternions made from them, scaled and
with either sign; products and actions."
  (flet ((number (span) (coerce (* (- (basis-random 2001) 1000) 1/1000 span) 'double-float)))
    (let* ((directions (loop :repeat 6 :collect (list (number 1) (number 1) (number 1))))
           (sizes (list (expt 2d0 -1070) (expt 2d0 -1020) (expt 2d0 -600) (* (expt 2d0 -500) 0.999d0) (expt 2d0 -500)
                        (* (expt 2d0 -500) 1.001d0) 1d-20 1d-8 1d-6 1d-5 5d-4 1d-3 0.5d0 1d0
                        3d0 3.14159d0 3.1415926535897d0 3.2d0 6d0 6.2831d0 9.4d0 31d0))
           (vectors (coerce (loop :for (x y z) :in (append directions '((1d0 0d0 0d0) (0d0 -1d0 0d0) (0d0 0d0 1d0)))
                                  :append (let ((length (sqrt (+ (* x x) (* y y) (* z z)))))
                                            (loop :for size :in sizes
                                                  :append (list (* size (/ x length)) (* size (/ y length)) (* size (/ z length))))))
                            '(simple-array double-float (*))))
           (count (/ (length vectors) 3))
           (quaternions (exp-check "the family" vectors record))
           (scaled (copy-seq quaternions)) (others (copy-seq quaternions)) (points (make-array (* 3 count) :element-type 'double-float)))
      ;; The same quaternions of other lengths and of the other sign, which are the same rotations.
      (dotimes (i count)
        (let ((scale (* (if (oddp i) -1 1) (expt 10d0 (- (mod (* 7 i) 41) 20)))))
          (dotimes (j 4) (setf (aref scaled (+ (* 4 i) j)) (* scale (aref scaled (+ (* 4 i) j)))))
          (dotimes (j 4) (setf (aref others (+ (* 4 i) j)) (aref quaternions (+ (* 4 (mod (+ i 37) count)) j))))
          (dotimes (j 3) (setf (aref points (+ (* 3 i) j)) (number 10)))))
      (let ((back (log-check "the family's quaternions" quaternions record))
            (scaled-back (log-check "the same, of other lengths and signs" scaled record)))
        ;; The logarithm of the exponential is the vector, where the vector is shorter than a half turn; and a
        ;; quaternion of another length or sign has the same logarithm.
        (dotimes (i count)
          (let ((angle (sqrt (loop :for j :below 3 :sum (expt (aref vectors (+ (* 3 i) j)) 2)))))
            (when (< angle 3.1d0)
              (dotimes (j 3)
                ;; To a part in 10^14 of the angle, however small: and one of the smallest numbers besides.
                (assert (<= (abs (- (aref back (+ (* 3 i) j)) (aref vectors (+ (* 3 i) j))))
                            (+ (* 2 least-positive-double-float) (* 1d-14 angle)))
                        ()
                        "The logarithm of the exponential of vector ~D is ~S." i (subseq back (* 3 i) (* 3 (1+ i))))))
            (when (< angle 3.14d0)
              (dotimes (j 3)
                (assert (<= (abs (- (aref back (+ (* 3 i) j)) (aref scaled-back (+ (* 3 i) j)))) 1d-13)))))))
      (normalize-check "the family, of other lengths" scaled record)
      (let* ((products (compose-check "the family's products" quaternions others record))
             (once (rotate-check "the family's actions" others points record))
             (twice (rotate-check "and again" quaternions once record))
             (together (rotate-check "the products' actions" products points record)))
        ;; Turning by b and then by a is turning by a b, and a turn keeps a length.
        (dotimes (i count)
          (dotimes (j 3)
            (assert (<= (abs (- (aref twice (+ (* 3 i) j)) (aref together (+ (* 3 i) j)))) 1d-12) ()
                    "Vector ~D turned twice is ~S, and by the product ~S." i (subseq twice (* 3 i) (* 3 (1+ i)))
                    (subseq together (* 3 i) (* 3 (1+ i)))))
          (flet ((squared (array) (loop :for j :below 3 :sum (expt (aref array (+ (* 3 i) j)) 2))))
            (assert (<= (abs (- (squared twice) (squared points))) (* 1d-13 (squared points)))))))
      ;; A quaternion and its negative turn a vector to the same numbers, bit for bit.
      (let ((negated (map '(simple-array double-float (*)) #'- quaternions)))
        (assert (same-bits-p (rotate-run quaternions points) (rotate-run negated points)))
        (assert (same-bits-p (log-run quaternions) (log-run negated))))
      count)))

(defun rotation-refusal-tests ()
  (let ((vectors (doubles 0.1d0 0.2d0 0.3d0 1d0 2d0 3d0)) (quaternions (doubles 1d0 0d0 0d0 0d0 0.5d0 0.5d0 0.5d0 0.5d0)))
    (flet ((refused (code what call sizes &rest inputs)
             (let* ((out (basis-sentinel (first sizes))) (reports (rotation-reports (second sizes)))
                    (found (apply call (append inputs (list out reports)))))
               (assert (= found code) () "~A: wanted status ~D and got ~D." what code found)
               (assert (and (basis-untouched-p out) (every (lambda (x) (= x 99)) reports)) ()
                       "~A: refused, and something was written." what))))
      (refused 1 "exp!, a vector that is not whole" #'rc:exp-code '(8 2) (doubles 0.1d0 0.2d0 0.3d0 1d0 2d0))
      (refused 1 "exp!, an output too short" #'rc:exp-code '(7 2) vectors)
      (refused 1 "exp!, an output too long" #'rc:exp-code '(9 2) vectors)
      (refused 1 "exp!, reports too few" #'rc:exp-code '(8 1) vectors)
      (refused 1 "log!, a quaternion that is not whole" #'rc:log-code '(6 2) (doubles 1d0 0d0 0d0 0d0 0.5d0 0.5d0 0.5d0))
      (refused 1 "log!, an output too long" #'rc:log-code '(7 2) quaternions)
      (refused 1 "log!, reports too many" #'rc:log-code '(6 3) quaternions)
      (refused 1 "compose!, a second factor too short" #'rc:compose-code '(8 2) quaternions (doubles 1d0 0d0 0d0 0d0))
      (refused 1 "compose!, an output too short" #'rc:compose-code '(4 2) quaternions quaternions)
      (refused 1 "compose!, reports too few" #'rc:compose-code '(8 1) quaternions quaternions)
      (refused 1 "normalize!, an output too long" #'rc:normalize-code '(12 2) quaternions)
      (refused 1 "normalize!, reports too many" #'rc:normalize-code '(8 3) quaternions)
      (refused 1 "rotate!, a vector too few" #'rc:rotate-code '(6 2) quaternions (doubles 1d0 2d0 3d0))
      (refused 1 "rotate!, an output too long" #'rc:rotate-code '(7 2) quaternions vectors)
      (refused 1 "rotate!, reports too few" #'rc:rotate-code '(6 1) quaternions vectors)
      (dolist (bad (list sb-ext:double-float-positive-infinity
                         (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
        (let ((bad-vectors (doubles 0.1d0 0.2d0 0.3d0 1d0 bad 3d0)) (bad-quaternions (doubles 1d0 0d0 0d0 0d0 0.5d0 0.5d0 bad 0.5d0)))
          (refused 2 "exp!, a number that is not finite" #'rc:exp-code '(8 2) bad-vectors)
          (refused 2 "log!, a number that is not finite" #'rc:log-code '(6 2) bad-quaternions)
          (refused 2 "compose!, a first factor that is not finite" #'rc:compose-code '(8 2) bad-quaternions quaternions)
          (refused 2 "compose!, a second factor that is not finite" #'rc:compose-code '(8 2) quaternions bad-quaternions)
          (refused 2 "normalize!, a number that is not finite" #'rc:normalize-code '(8 2) bad-quaternions)
          (refused 2 "rotate!, a quaternion that is not finite" #'rc:rotate-code '(6 2) bad-quaternions vectors)
          (refused 2 "rotate!, a vector that is not finite" #'rc:rotate-code '(6 2) quaternions bad-vectors))))
    ;; Nothing asked is a call with nothing to do.
    (assert (= 0 (rc:exp-code (doubles) (doubles) (indices))))
    (assert (= 0 (rc:log-code (doubles) (doubles) (indices))))
    (assert (= 0 (rc:compose-code (doubles) (doubles) (doubles) (indices))))
    (assert (= 0 (rc:normalize-code (doubles) (doubles) (indices))))
    (assert (= 0 (rc:rotate-code (doubles) (doubles) (doubles) (indices))))
    ;; A product is not written over a factor, nor a vector over the one it is turned from; a quaternion may be its
    ;; own square's two factors, and may be brought to length one where it stands.
    (let ((kept (copy-seq quaternions)) (kept-vectors (copy-seq vectors)))
      (assert (= 108 (rc:compose-code quaternions kept quaternions (rotation-reports 2))))
      (assert (= 108 (rc:compose-code kept quaternions quaternions (rotation-reports 2))))
      (assert (= 108 (rc:rotate-code quaternions vectors vectors (rotation-reports 2))))
      (assert (and (same-bits-p quaternions kept) (same-bits-p vectors kept-vectors)))
      (assert (same-bits-p (compose-run quaternions quaternions) (compose-run quaternions kept)))
      (let ((long (doubles 3d0 0d0 4d0 0d0 0d0 0d0 0d0 -2d0)) (reports (rotation-reports 2)))
        (assert (= 0 (rc:normalize-code long long reports)))
        (assert (and (equalp long (doubles 0.6d0 0d0 0.8d0 0d0 0d0 0d0 0d0 -1d0)) (equalp reports (indices 0 2))))))
    (format t "ROTATION-REFUSALS-PASS~%")))

(defun rotation-batch-tests ()
  (let* ((vectors (doubles 0.1d0 0.2d0 0.3d0 -2d0 1d0 0.5d0 0d0 0d0 0d0 4d0 -4d0 1d0)) (count 4)
         (quaternions (exp-run vectors)) (others (exp-run (doubles 1d0 0d0 0d0 0d0 3d0 0d0 0.2d0 0.2d0 -0.2d0 0d0 0d0 1d-5)))
         (points (doubles 1d0 2d0 3d0 -1d0 0.5d0 0d0 7d0 7d0 7d0 0d0 0d0 1d0)))
    (flet ((each (name whole width run)
             (dotimes (i count)
               (assert (same-bits-p (funcall run i) (subseq whole (* width i) (* width (1+ i)))) ()
                       "~A: number ~D of the batch differs from its own call." name i)))
           (part (array width i) (subseq array (* width i) (* width (1+ i)))))
      (each "exp!" quaternions 4 (lambda (i) (exp-run (part vectors 3 i))))
      (each "log!" (log-run quaternions) 3 (lambda (i) (log-run (part quaternions 4 i))))
      (each "compose!" (compose-run quaternions others) 4 (lambda (i) (compose-run (part quaternions 4 i) (part others 4 i))))
      (each "normalize!" (normalize-run others) 4 (lambda (i) (normalize-run (part others 4 i))))
      (each "rotate!" (rotate-run quaternions points) 3 (lambda (i) (rotate-run (part quaternions 4 i) (part points 3 i)))))
    (let* ((tally (indices 0)) (four (basis-sentinel 16)) (three (basis-sentinel 12)) (reports (rotation-reports 4))
           (bytes (list (bytes-a-call (lambda (rounds) (rc:exp-loop vectors four reports tally rounds)) 20000)
                        (bytes-a-call (lambda (rounds) (rc:log-loop quaternions three reports tally rounds)) 20000)
                        (bytes-a-call (lambda (rounds) (rc:compose-loop quaternions others four reports tally rounds)) 20000)
                        (bytes-a-call (lambda (rounds) (rc:normalize-loop others four reports tally rounds)) 20000)
                        (bytes-a-call (lambda (rounds) (rc:rotate-loop quaternions points three reports tally rounds)) 20000))))
      (assert (every #'zerop bytes) () "The five calls allocate ~S bytes a call of 4." bytes)
      (assert (= 0 (aref tally 0)))
      (format t "ROTATION-BATCH-PASS allocation: ~{~D~^, ~} bytes a call of 4~%" bytes))))

(defun run-rotation-tests ()
  (let ((record (make-rotation-record)))
    (rotation-known-tests record)
    (rotation-refusal-tests)
    (let ((count (rotation-family record)))
      (assert (and (plusp (rotation-record-answers record)) (plusp (rotation-record-half-turns record))
                   (plusp (rotation-record-no-rotation record)))
              () "A kind of answer was never reached: ~S." record)
      (format t "ROTATION-PASS rotations=~D answers=~D half-turns=~D no-rotation=~D not-held=~D~%" count
              (rotation-record-answers record) (rotation-record-half-turns record) (rotation-record-no-rotation record)
              (rotation-record-not-held record))
      (format t "ROTATION-BOUND worst-error=~,3F of its bound~%" (float (rotation-record-ratio record) 1d0))))
  (rotation-batch-tests))
