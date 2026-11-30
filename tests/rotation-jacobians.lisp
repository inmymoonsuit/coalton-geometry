;;;; The Jacobians of the rotation module against docs/rotation.md. Each matrix is held to its formula in rational
;;;; intervals; each Jacobian is held to the thing it is the derivative of, the exponential of a vector moved a
;;;; little, in the same exact arithmetic; and each inverse to the matrix it inverts.

(in-package #:coalton-geometry/tests)

;;; ---- Exact references ------------------------------------------------------------------------

(defun exact-jacobian-coefficients (vector)
  "For a rational rotation vector that is not nothing, as intervals: its unit vector, three; its angle t; and
A = (1 - cos t) / t, B = 1 - sin t / t, C = 1 - (t / 2) cot(t / 2), and m = (t / 2)^2 / sin^2(t / 2). Below 2^-20
the summed series of the sine and the cosine are too coarse beside the differences, and two terms of each
coefficient's own series are used, with the third as the width."
  (let* ((angle (iv-length vector)) (unit (mapcar (lambda (x) (iv/ (iv x) angle)) vector))
         (low (car angle)) (high (cdr angle)))
    (if (< high (expt 2 -20))
        (values unit angle
                ;; Two terms of each series, and the third as the width: t/2 - t^3/24 + t^5/720, t^2/6 - t^4/120 +
                ;; t^6/5040, and t^2/12 + t^4/720 + t^6/30240 and more, all below t^6/30000.
                (iv (- (/ low 2) (/ (expt high 3) 24)) (+ (- (/ high 2) (/ (expt low 3) 24)) (/ (expt high 5) 720)))
                (iv (- (/ (* low low) 6) (/ (expt high 4) 120)) (+ (- (/ (* high high) 6) (/ (expt low 4) 120)) (/ (expt high 6) 5040)))
                (iv (+ (/ (* low low) 12) (/ (expt low 4) 720)) (+ (/ (* high high) 12) (/ (expt high 4) 720) (/ (expt high 6) 30000)))
                (iv 1 (+ 1 (* high high))))
        (flet ((sine-cosine (x)
                 ;; The sine and the cosine over an interval: at its middle, and no further off than its radius.
                 (let ((middle (iv-middle x)) (radius (/ (- (cdr x) (car x)) 2)))
                   (multiple-value-bind (sine cosine) (shape-sine-cosine middle)
                     (values (iv (- (car sine) radius) (+ (cdr sine) radius))
                             (iv (- (car cosine) radius) (+ (cdr cosine) radius)))))))
          (let ((half (iv (/ low 2) (/ high 2))) (one (iv 1)))
            (multiple-value-bind (sine cosine) (sine-cosine angle)
              (multiple-value-bind (half-sine half-cosine) (sine-cosine half)
                (let ((wide (iv/ half half-sine)))
                  (values unit angle
                          (iv/ (iv- one cosine) angle)
                          (iv- one (iv/ sine angle))
                          (iv- one (iv* wide half-cosine))
                          (iv* wide wide))))))))))

(defun exact-skew-and-square (unit first second)
  "I + first [n] + second [n]^2 as nine intervals, a row after a row."
  (destructuring-bind (nx ny nz) unit
    (let ((one (iv 1)))
      (flet ((diagonal (p q) (iv- one (iv* second (iv+ (iv* p p) (iv* q q)))))
             (off (p q r sign) (if (plusp sign)
                                   (iv+ (iv* second (iv* p q)) (iv* first r))
                                   (iv- (iv* second (iv* p q)) (iv* first r)))))
        (list (diagonal ny nz) (off nx ny nz -1) (off nx nz ny 1)
              (off nx ny nz 1) (diagonal nx nz) (off ny nz nx -1)
              (off nx nz ny -1) (off ny nz nx 1) (diagonal nx ny))))))

(defun exact-jacobian (vector side inverse)
  "The Jacobian of the exponential at a rational vector on the side given, 0 for the right, or its inverse, as nine
intervals; and the angle's upper end and m's."
  (if (every #'zerop vector)
      (values (mapcar #'iv '(1 0 0 0 1 0 0 0 1)) 0 1)
      (multiple-value-bind (unit angle a b c wide) (exact-jacobian-coefficients vector)
        (let ((way (if (= side 0) 1 -1)))
          (values (if inverse
                      (exact-skew-and-square unit (iv* (iv (/ way 2)) angle) c)
                      (exact-skew-and-square unit (iv* (iv (- way)) a) b))
                  (cdr angle) (cdr wide))))))

(defun iv-quaternion-product (a b)
  (destructuring-bind (aw ax ay az) a
    (destructuring-bind (bw bx by bz) b
      (list (iv- (iv- (iv- (iv* aw bw) (iv* ax bx)) (iv* ay by)) (iv* az bz))
            (iv- (iv+ (iv+ (iv* aw bx) (iv* bw ax)) (iv* ay bz)) (iv* az by))
            (iv- (iv+ (iv+ (iv* aw by) (iv* bw ay)) (iv* az bx)) (iv* ax bz))
            (iv- (iv+ (iv+ (iv* aw bz) (iv* bw az)) (iv* ax by)) (iv* ay bx))))))

;;; ---- Holding what is written -----------------------------------------------------------------

(defstruct jacobian-record (matrices 0) (near-whole-turn 0) (not-held 0) (ratio 0) (meanings 0))

(defun jacobian-run (vectors side inverse)
  (let* ((count (/ (length vectors) 3)) (out (basis-sentinel (* 9 count))) (reports (rotation-reports count))
         (code (if inverse (rc:inverse-code vectors side out reports) (rc:jacobian-code vectors side out reports))))
    (assert (= 0 code) () "A Jacobian was refused with ~D." code)
    (values out reports)))

(defun matrix-run (quaternions)
  (let* ((count (/ (length quaternions) 4)) (out (basis-sentinel (* 9 count))) (reports (rotation-reports count)))
    (assert (= 0 (rc:matrix-code quaternions out reports)))
    (values out reports)))

(defun jacobian-check (label vectors record)
  "The four matrices of each vector, each number held to its exact value within the bound the contract gives:
2^-46 (1 + angle) min(1, angle) for a Jacobian, and 2^-52 besides for a number of its diagonal, which is near one, so
that the part of it that is not the identity is held to as many places at a small angle as at a large one; and that
times m for an inverse, with its report of a whole turn where
m is above 2^20."
  (dolist (side '(0 1))
    (dolist (inverse '(nil t))
      (multiple-value-bind (out reports) (jacobian-run vectors side inverse)
        (dotimes (i (/ (length vectors) 3))
          (multiple-value-bind (exact angle wide) (exact-jacobian (rationals-of vectors (* 3 i) 3) side inverse)
            (let ((report (aref reports i))
                  ;; Relative to the angle, and for a number of the diagonal the rounding of a number near one besides.
                  ;; For an inverse the whole of the bound, the smallest number's unit with it, is m times as wide.
                  (bound (* (+ (expt 2 -1074) (* (expt 2 -46) (+ 1 angle) (min 1 angle))) (if inverse wide 1)))
                  (floor (* (expt 2 -52) (if inverse wide 1))))
              (cond
                ((= report rotation:rotation-not-held)
                 (incf (jacobian-record-not-held record))
                 (assert (every #'sb-ext:float-nan-p (subseq out (* 9 i) (* 9 (1+ i))))))
                (t
                 (incf (jacobian-record-matrices record))
                 (cond ((not inverse) (assert (= report rotation:rotation-given) () "~A, vector ~D: report ~D." label i report))
                       ((> wide (* (expt 2 20) (+ 1 (expt 2 -30))))
                        (assert (= report rotation:rotation-ill-conditioned) ()
                                "~A, vector ~D: near a whole turn, m is ~E, and the report is ~D." label i (float wide 1d0) report))
                       ((< wide (* (expt 2 20) (- 1 (expt 2 -30))))
                        (assert (= report rotation:rotation-given) () "~A, vector ~D: report ~D." label i report)))
                 (when (= report rotation:rotation-ill-conditioned) (incf (jacobian-record-near-whole-turn record)))
                 (loop :for interval :in exact :for j :from 0
                       :do (let* ((computed (aref out (+ (* 9 i) (* 3 (mod j 3)) (floor j 3)))) (off (shape-off computed interval))
                                  (bound (if (member j '(0 4 8)) (+ bound floor) bound)))
                             (assert (basis-finite-p computed))
                             (assert (<= off bound) ()
                                     "~A, vector ~D, side ~D, inverse ~A, number ~D: ~S is off its exact value ~E by ~E, and its bound is ~E."
                                     label i side inverse j computed (float (iv-middle interval) 1d0) (float off 1d0)
                                     (float bound 1d0))
                             (setf (jacobian-record-ratio record) (max (jacobian-record-ratio record) (/ off bound))))))))))))))

(defun jacobian-meaning-tests (record)
  "A formula evaluated exactly can be the wrong formula. Each Jacobian written is held to what it is the derivative
of, in exact arithmetic: for a vector v and a rational d of about 2^-40, the exponential of v + d against the
exponential of v composed with the exponential of J d, on the side of J, to the second order in d."
  (let ((vectors (doubles 0.3d0 -0.2d0 0.5d0 1d0 2d0 -0.5d0 -2.5d0 0.5d0 1.25d0 0.001d0 0.002d0 -0.003d0 0d0 0d0 3d0))
        (steps (list (list (expt 2 -40) 0 0) (list 0 (- (expt 2 -40)) 0) (list (expt 2 -41) (expt 2 -40) (- (expt 2 -42))))))
    (dolist (side '(0 1))
      (let ((matrices (jacobian-run vectors side nil)))
        (dotimes (i (/ (length vectors) 3))
          (let ((v (rationals-of vectors (* 3 i) 3)) (j (rationals-of matrices (* 9 i) 9)))
            (dolist (d steps)
              (let* ((moved (exact-exp (mapcar #'+ v d)))
                     (turned (loop :for row :below 3 :collect (loop :for column :below 3 :sum (* (nth (+ (* 3 column) row) j) (nth column d)))))
                     (base (exact-exp v)) (small (exact-exp turned))
                     (product (if (= side 0) (iv-quaternion-product base small) (iv-quaternion-product small base))))
                (incf (jacobian-record-meanings record))
                (loop :for a :in moved :for b :in product :for k :from 0
                      :do (assert (<= (max (abs (- (car a) (cdr b))) (abs (- (cdr a) (car b)))) (expt 10 -21)) ()
                                  "Vector ~D, side ~D, step ~S: number ~D of the exponential moved is ~E from the exponential composed."
                                  i side d k (float (- (iv-middle a) (iv-middle b)) 1d0)))))))))
    ;; An inverse times the matrix it inverts is the identity.
    (dolist (side '(0 1))
      (let ((matrices (jacobian-run vectors side nil)) (inverses (jacobian-run vectors side t)))
        (dotimes (i (/ (length vectors) 3))
          (let ((j (rationals-of matrices (* 9 i) 9)) (k (rationals-of inverses (* 9 i) 9)))
            (dotimes (row 3)
              (dotimes (column 3)
                (let ((entry (loop :for m :below 3 :sum (* (nth (+ (* 3 m) row) k) (nth (+ (* 3 column) m) j)))))
                  (incf (jacobian-record-meanings record))
                  (assert (<= (abs (- entry (if (= row column) 1 0))) (expt 10 -13)) ()
                          "Vector ~D, side ~D: an inverse times its matrix has ~E at row ~D, column ~D." i side
                          (float entry 1d0) row column))))))))))

(defun matrix-tests (record)
  "The matrix of a quaternion against its formula in rational arithmetic, within 2^-50 of one and the square of the
quaternion's length, and six of the smallest numbers; against rotate!, which it is the matrix of; and the Jacobians of
composition and of action the contract says it gives."
  (flet ((number (span) (coerce (* (- (basis-random 2001) 1000) 1/1000 span) 'double-float)))
    (let* ((quaternions (coerce (append (list 1d0 0d0 0d0 0d0 0d0 0d0 0d0 1d0 0.5d0 0.5d0 -0.5d0 0.5d0 3d0 0d0 -4d0 0d0
                                              1d-160 2d-160 0d0 -3d-161 (sqrt 0.5d0) 0d0 0d0 (sqrt 0.5d0))
                                        (loop :repeat 40 :collect (number 2)))
                                '(simple-array double-float (*))))
           (count (/ (length quaternions) 4)))
      (multiple-value-bind (out reports) (matrix-run quaternions)
        (assert (every #'zerop reports))
        (dotimes (i count)
          (destructuring-bind (w x y z) (rationals-of quaternions (* 4 i) 4)
            (let ((exact (list (- 1 (* 2 (+ (* y y) (* z z)))) (* 2 (- (* x y) (* w z))) (* 2 (+ (* x z) (* w y)))
                               (* 2 (+ (* x y) (* w z))) (- 1 (* 2 (+ (* x x) (* z z)))) (* 2 (- (* y z) (* w x)))
                               (* 2 (- (* x z) (* w y))) (* 2 (+ (* y z) (* w x))) (- 1 (* 2 (+ (* x x) (* y y))))))
                  (bound (+ (* 6 (expt 2 -1074)) (* (expt 2 -50) (+ 1 (* w w) (* x x) (* y y) (* z z))))))
              (incf (jacobian-record-matrices record))
              (loop :for number :in exact :for j :from 0
                    :do (let ((off (abs (- (rational (aref out (+ (* 9 i) (* 3 (mod j 3)) (floor j 3)))) number))))
                          (assert (<= off bound) () "Quaternion ~D, number ~D of its matrix: off by ~E, and its bound is ~E." i j
                                  (float off 1d0) (float bound 1d0))
                          (setf (jacobian-record-ratio record) (max (jacobian-record-ratio record) (/ off bound))))))))
        ;; A quarter turn about z takes x to y: the matrix's first column, its first three numbers, is (0, 1, 0).
        (let ((base (* 9 5)))
          (assert (and (<= (abs (aref out base)) 1d-15) (<= (abs (- (aref out (+ base 1)) 1d0)) 1d-15)
                       (<= (abs (aref out (+ base 2))) 1d-15))))
        ;; The matrix times a vector is the vector rotate! writes.
        (let* ((points (coerce (loop :repeat (* 3 count) :collect (number 5)) '(simple-array double-float (*))))
               (turned (rotate-run quaternions points)))
          (dotimes (i count)
            (dotimes (row 3)
              (let ((by-matrix (loop :for column :below 3 :sum (* (aref out (+ (* 9 i) (* 3 column) row)) (aref points (+ (* 3 i) column)))))
                    (size (+ 1d-300 (loop :for column :below 3 :sum (abs (* (aref out (+ (* 9 i) (* 3 column) row)) (aref points (+ (* 3 i) column))))))))
                (assert (<= (abs (- by-matrix (aref turned (+ (* 3 i) row)))) (* 1d-13 size)) ()
                        "Quaternion ~D: its matrix and rotate! differ in row ~D." i row)))))))
    ;; The Jacobians of composition and of action, by the exponential of a small rotation on the right: a b with a
    ;; moved by d is a b moved by R(b)^T d, and R(q) x with q moved by d moves by -R(q) [x] d.
    (let* ((a (exp-run (doubles 0.3d0 -0.2d0 0.5d0))) (b (exp-run (doubles -1d0 0.4d0 0.25d0))) (d (doubles 1d-6 -2d-6 1.5d-6))
           (small (exp-run d)) (rb (matrix-run b))
           (moved (compose-run (compose-run a small) b))
           (carried (coerce (loop :for row :below 3 :collect (loop :for column :below 3 :sum (* (aref rb (+ (* 3 row) column)) (aref d column))))
                            '(simple-array double-float (*))))
           (expected (compose-run (compose-run a b) (exp-run carried))))
      (dotimes (k 4)
        (assert (<= (abs (- (aref moved k) (aref expected k))) 1d-11) ()
                "A product with its first factor moved: ~S, and by the matrix of the second ~S." moved expected))
      (let* ((x (doubles 2d0 -1d0 0.5d0)) (ra (matrix-run a)) (before (rotate-run a x)) (after (rotate-run (compose-run a small) x))
             (cross (list (- (* (aref x 1) (aref d 2)) (* (aref x 2) (aref d 1))) (- (* (aref x 2) (aref d 0)) (* (aref x 0) (aref d 2)))
                          (- (* (aref x 0) (aref d 1)) (* (aref x 1) (aref d 0))))))
        ;; -R [x] d = R (d cross x) = -R (x cross d).
        (dotimes (row 3)
          (let ((change (- (loop :for column :below 3 :sum (* (aref ra (+ (* 3 column) row)) (nth column cross))))))
            (assert (<= (abs (- (- (aref after row) (aref before row)) change)) 1d-10) ()
                    "A vector turned with its rotation moved: row ~D moves by ~S, and the formula gives ~S." row
                    (- (aref after row) (aref before row)) change)))))
    (incf (jacobian-record-meanings record) 7)))

(defun jacobian-known-tests (record)
  (flet ((near (found wanted) (<= (abs (- found wanted)) 1d-15)))
    ;; At no rotation every one of the four is the identity, exactly.
    (dolist (side '(0 1))
      (dolist (inverse '(nil t))
        (assert (equalp (jacobian-run (doubles 0d0 0d0 0d0) side inverse) (doubles 1d0 0d0 0d0 0d0 1d0 0d0 0d0 0d0 1d0)))))
    ;; A half turn about z: A = 2 / pi, B = 1, so the Jacobian on the right has the rows (0, 2/pi, 0), (-2/pi, 0, 0),
    ;; (0, 0, 1), which by columns is 0, -2/pi, 0, then 2/pi, 0, 0, then 0, 0, 1; and the one on the left is its
    ;; transpose.
    (let ((right (jacobian-run (doubles 0d0 0d0 pi) 0 nil)) (left (jacobian-run (doubles 0d0 0d0 pi) 1 nil)) (a (/ 2 pi)))
      (assert (and (near (aref right 0) 0d0) (near (aref right 3) a) (near (aref right 1) (- a)) (near (aref right 8) 1d0)) ()
              "The Jacobian of a half turn about z: ~S." right)
      (dotimes (row 3) (dotimes (column 3) (assert (= (aref right (+ (* 3 row) column)) (aref left (+ (* 3 column) row))))))))
  (jacobian-check "ordinary vectors" (doubles 0.3d0 -0.2d0 0.5d0 1d0 2d0 -0.5d0 0d0 0d0 3d0 -4d0 3d0 1d0) record)
  ;; Toward a whole turn, where the inverse has none: ill-conditioned from where m passes 2^20, and still within its
  ;; bound.
  (multiple-value-bind (out reports) (jacobian-run (doubles 0d0 0d0 6d0 0d0 6.2d0 0d0 6.2831d0 0d0 0d0 0d0 0d0 6.2831853d0) 0 t)
    (declare (ignore out))
    (assert (equalp reports (indices 0 0 4 4)) () "Toward a whole turn: reports ~S." reports))
  (jacobian-check "toward a whole turn" (doubles 0d0 0d0 6d0 0d0 6.28d0 0d0 6.2831d0 0d0 0d0 0d0 0d0 6.2831853d0 3.7d0 3.7d0 3.6d0) record)
  ;; A vector too long for its length to be one number. Its Jacobian is still a matrix of ordinary numbers, n n^T to
  ;; far beyond a double's last place, and is given; its inverse rests on the angle itself and is not held.
  (dolist (side '(0 1))
    (multiple-value-bind (out reports) (jacobian-run (doubles 1.5d308 1.5d308 0d0 5d-324 most-positive-double-float 1.0378986153331002d308) side nil)
      (assert (and (equalp reports (indices 0 0))
                   (every (lambda (found wanted) (<= (abs (- found wanted)) 1d-15)) (subseq out 0 9)
                          (doubles 0.5d0 0.5d0 0d0 0.5d0 0.5d0 0d0 0d0 0d0 0d0))
                   (<= (abs (- (aref out 13) 0.75d0)) 1d-3))
              () "A vector too long for its length: ~S, ~S." out reports)))
  (multiple-value-bind (out reports) (jacobian-run (doubles 1.5d308 1.5d308 0d0) 0 t)
    (assert (and (equalp reports (indices 1)) (every #'sb-ext:float-nan-p out))))
  (incf (jacobian-record-not-held record))
  ;; The vectors whose length is the smallest number there is, half of which is nothing: every one of the four is
  ;; the identity to the one place such a number has, and is a matrix of numbers.
  (let ((d least-positive-double-float))
    (jacobian-check "vectors of the smallest number" (doubles d 0d0 0d0 0d0 (- d) 0d0 d d 0d0 0d0 (- d) d -0d0 0d0 d
                                                             (* 2 d) 0d0 0d0 d d d (* 2 d) (* 3 d) (* 4 d))
                    record))
  ;; An inverse whose largest number is nine tenths of the largest double: half the angle over its sine is beyond
  ;; the format, and half the angle times the cotangent is not.
  (multiple-value-bind (out reports) (jacobian-run (doubles 0d0 0d0 1.7518681352427867d308) 0 t)
    (assert (and (equalp reports (indices 4)) (every #'basis-finite-p out)
                 (<= (abs (- (/ (reduce #'max out :key #'abs) most-positive-double-float) 0.9019d0)) 1d-3))
            () "An inverse near the top of the format: ~S, ~S." out reports))
  ;; A large angle that is no whole turn: 705 half turns and a little, where the sine of half of it is all but one.
  ;; The inverse is ill-conditioned there too, by the angle alone, and says so.
  (multiple-value-bind (out reports) (jacobian-run (doubles 0d0 2214.844128371627d0 0d0 0d0 600d0 0d0) 0 t)
    (declare (ignore out))
    (assert (equalp reports (indices 4 0)) () "A large angle: reports ~S." reports))
  ;; Angles near the top of the format: half of one over its sine passes the top wherever that sine is below a half
  ;; or so, and the inverse is then not held; elsewhere it is written, and reported as near a whole turn, which at
  ;; such an angle is all that can be said.
  (multiple-value-bind (out reports)
      (jacobian-run (coerce (loop :for size :in '(1.0d308 1.1d308 1.2d308 1.3d308 1.4d308 1.5d308 1.6d308 1.7d308)
                                  :append (list 0d0 size 0d0))
                            '(simple-array double-float (*)))
                    0 t)
    (let ((not-held (count 1 reports)))
      (assert (and (plusp not-held) (every (lambda (report) (member report '(1 4))) reports)) ()
              "Angles near the top of the format: reports ~S." reports)
      (dotimes (i 8)
        (when (= 1 (aref reports i)) (assert (every #'sb-ext:float-nan-p (subseq out (* 9 i) (* 9 (1+ i)))))))
      (incf (jacobian-record-not-held record) not-held)))
  (format t "ROTATION-JACOBIANS-KNOWN-PASS~%"))

(defun jacobian-family (record)
  "Nine directions at lengths from the smallest numbers there are, across the angle of one where the series hand
over, to 31 radians."
  (flet ((number (span) (coerce (* (- (basis-random 2001) 1000) 1/1000 span) 'double-float)))
    (let* ((directions (append (loop :repeat 6 :collect (list (number 1) (number 1) (number 1))) '((1d0 0d0 0d0) (0d0 -1d0 0d0) (0d0 0d0 1d0))))
           (sizes (list (expt 2d0 -1070) (expt 2d0 -600) 1d-20 1d-8 (expt 2d0 -20) 1d-5 1d-3 0.1d0 0.5d0 0.999999d0 1d0 1.000001d0 1.5d0
                        3d0 3.14159d0 3.2d0 5d0 6d0 6.5d0 9.4d0 12.5d0 13d0 31d0))
           (vectors (coerce (loop :for (x y z) :in directions
                                  :append (let ((length (sqrt (+ (* x x) (* y y) (* z z)))))
                                            (loop :for size :in sizes
                                                  :append (list (* size (/ x length)) (* size (/ y length)) (* size (/ z length))))))
                            '(simple-array double-float (*)))))
      (jacobian-check "the family" vectors record)
      (/ (length vectors) 3))))

(defun jacobian-refusal-tests ()
  (let ((vectors (doubles 0.1d0 0.2d0 0.3d0 1d0 2d0 3d0)) (quaternions (doubles 1d0 0d0 0d0 0d0 0.5d0 0.5d0 0.5d0 0.5d0)))
    (flet ((refused (code what call sizes &rest inputs)
             (let* ((out (basis-sentinel (first sizes))) (reports (rotation-reports (second sizes)))
                    (found (apply call (append inputs (list out reports)))))
               (assert (= found code) () "~A: wanted status ~D and got ~D." what code found)
               (assert (and (basis-untouched-p out) (every (lambda (x) (= x 99)) reports)) ()
                       "~A: refused, and something was written." what))))
      (dolist (call (list #'rc:jacobian-code #'rc:inverse-code))
        (refused 1 "a vector that is not whole" call '(18 2) (doubles 0.1d0 0.2d0 0.3d0 1d0 2d0) 0)
        (refused 1 "an output too short" call '(17 2) vectors 0)
        (refused 1 "an output too long" call '(19 2) vectors 1)
        (refused 1 "reports too few" call '(18 1) vectors 0)
        (refused 1 "reports too many" call '(18 3) vectors 1)
        (refused 3 "a side that is neither" call '(18 2) vectors 2)
        (refused 3 "a side that is neither, and large" call '(18 2) vectors 99)
        (dolist (bad (list sb-ext:double-float-positive-infinity
                           (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
          (refused 2 "a number that is not finite" call '(18 2) (doubles 0.1d0 0.2d0 0.3d0 1d0 bad 3d0) 0)
          ;; A number that is not finite is said before a side that is neither.
          (refused 2 "a number that is not finite and a side that is neither" call '(18 2) (doubles 0.1d0 0.2d0 0.3d0 1d0 bad 3d0) 2))
        (assert (= 0 (funcall call (doubles) 0 (doubles) (indices)))))
      (refused 1 "matrix!, a quaternion that is not whole" #'rc:matrix-code '(18 2) (doubles 1d0 0d0 0d0 0d0 0.5d0 0.5d0 0.5d0))
      (refused 1 "matrix!, an output too long" #'rc:matrix-code '(19 2) quaternions)
      (refused 1 "matrix!, reports too few" #'rc:matrix-code '(18 1) quaternions)
      (refused 2 "matrix!, a number that is not finite" #'rc:matrix-code '(18 2)
               (doubles 1d0 0d0 0d0 0d0 0.5d0 sb-ext:double-float-positive-infinity 0.5d0 0.5d0))
      (assert (= 0 (rc:matrix-code (doubles) (doubles) (indices)))))
    ;; A matrix too large to hold.
    (multiple-value-bind (out reports) (matrix-run (doubles 1d200 1d200 0d0 0d0 1d0 0d0 0d0 0d0))
      (assert (and (equalp reports (indices 1 0)) (every #'sb-ext:float-nan-p (subseq out 0 9))
                   (equalp (subseq out 9 18) (doubles 1d0 0d0 0d0 0d0 1d0 0d0 0d0 0d0 1d0)))))
    (format t "ROTATION-JACOBIANS-REFUSALS-PASS~%")))

(defun jacobian-batch-tests ()
  (let* ((vectors (doubles 0.1d0 0.2d0 0.3d0 -2d0 1d0 0.5d0 0d0 0d0 0d0 4d0 -4d0 1d0)) (count 4)
         (quaternions (exp-run vectors)))
    (dolist (side '(0 1))
      (dolist (inverse '(nil t))
        (let ((whole (jacobian-run vectors side inverse)))
          (dotimes (i count)
            (assert (same-bits-p (jacobian-run (subseq vectors (* 3 i) (* 3 (1+ i))) side inverse) (subseq whole (* 9 i) (* 9 (1+ i))))
                    () "A Jacobian of the batch differs from its own call.")))))
    (let ((whole (matrix-run quaternions)))
      (dotimes (i count)
        (assert (same-bits-p (matrix-run (subseq quaternions (* 4 i) (* 4 (1+ i)))) (subseq whole (* 9 i) (* 9 (1+ i)))))))
    (let* ((tally (indices 0)) (nine (basis-sentinel 36)) (reports (rotation-reports 4))
           (bytes (list (bytes-a-call (lambda (rounds) (rc:jacobian-loop vectors 0 nine reports tally rounds)) 20000)
                        (bytes-a-call (lambda (rounds) (rc:inverse-loop vectors 1 nine reports tally rounds)) 20000)
                        (bytes-a-call (lambda (rounds) (rc:matrix-loop quaternions nine reports tally rounds)) 20000))))
      (assert (every #'zerop bytes) () "The three calls allocate ~S bytes a call of 4." bytes)
      (assert (= 0 (aref tally 0)))
      (format t "ROTATION-JACOBIANS-BATCH-PASS allocation: ~{~D~^, ~} bytes a call of 4~%" bytes))))

(defun run-rotation-jacobian-tests ()
  (let ((record (make-jacobian-record)))
    (jacobian-known-tests record)
    (jacobian-meaning-tests record)
    (matrix-tests record)
    (jacobian-refusal-tests)
    (let ((count (jacobian-family record)))
      (assert (and (plusp (jacobian-record-matrices record)) (plusp (jacobian-record-near-whole-turn record))
                   (plusp (jacobian-record-not-held record)))
              () "A kind of answer was never reached: ~S." record)
      (format t "ROTATION-JACOBIANS-PASS vectors=~D matrices=~D ill-conditioned=~D not-held=~D meanings=~D~%" count
              (jacobian-record-matrices record) (jacobian-record-near-whole-turn record) (jacobian-record-not-held record)
              (jacobian-record-meanings record))
      (format t "ROTATION-JACOBIANS-BOUND worst-error=~,3F of its bound~%" (float (jacobian-record-ratio record) 1d0))))
  (jacobian-batch-tests))
