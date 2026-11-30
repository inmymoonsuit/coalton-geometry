;;;; The angle of a rotation about an axis, followed, against docs/rotation.md. The share of the rotation that is
;;;; about the axis is held to rational intervals. The angle is held as the logarithm is, by the exponential: an
;;;; angle is the twist's where the cosine and the sine of its exact half are along (w, p), and the whole turns in
;;;; it are taken out with an interval of pi.

(in-package #:coalton-geometry/tests)

;;; ---- Exact references ------------------------------------------------------------------------

(defun exact-arctan-of-inverse (n bound)
  "An interval that holds the arctangent of 1 / N, narrower than BOUND: its series alternates and its terms fall, so
the sum lies between any two partial sums that follow one another."
  (let ((sum 0) (power (/ 1 n)) (k 0) (square (* n n)))
    (loop
      (let ((term (/ power (1+ (* 2 k)))))
        (when (< term bound)
          (return (if (evenp k) (iv sum (+ sum term)) (iv (- sum term) sum))))
        (if (evenp k) (incf sum term) (decf sum term))
        (setf power (/ power square))
        (incf k)))))

(defparameter *exact-pi*
  (let ((bound (expt 2 -1420)))
    (iv- (iv* (iv 16) (exact-arctan-of-inverse 5 bound)) (iv* (iv 4) (exact-arctan-of-inverse 239 bound))))
  "An interval that holds pi, narrower than 2^-1400: sixteen arctangents of a fifth less four of one in 239. It is
that narrow so that a whole number of turns as large as a double can hold is still known to far below a double's
last place.")

(defstruct twist-record (answers 0) (ill-conditioned 0) (no-twist 0) (no-rotation 0) (no-axis 0) (ratio 0))

(defun twist-run (quaternions axes held)
  (let* ((count (length held)) (out (basis-sentinel (* 2 count))) (reports (rotation-reports count)))
    (assert (= 0 (rc:twist-code quaternions axes held out reports)))
    (values out reports)))

(defun twist-hold (label i what off bound record)
  (assert (<= off bound) () "~A, ~D: ~A is off its exact value by ~E, and its bound is ~E." label i what
          (float off 1d0) (float bound 1d0))
  (setf (twist-record-ratio record) (max (twist-record-ratio record) (/ off bound))))

(defun twist-angle-off (angle w along axis-square share-square)
  "An upper bound of how far the double ANGLE is from an angle of the twist of a rotation with the rational scalar
part W, the rational ALONG that is its vector part's product with the axis, and the squares of the axis's length and
of the length of (w, p). The whole turns in the angle are taken out with the interval of pi; the half of what is left
is rounded to a rational of few places, and the sine and the cosine of that widened by the rounding and by what the
turns left unknown, since neither moves by more than its argument."
  (let* ((near (rational angle)) (turn (iv* (iv 2) *exact-pi*))
         (turns (round near (iv-middle turn)))
         (left (iv- (iv near) (iv* (iv turns) turn)))
         (half (/ (round (* (iv-middle left) (expt 2 259))) (expt 2 260)))
         (radius (+ (/ (- (cdr left) (car left)) 4) (expt 2 -260))))
    (multiple-value-bind (sine cosine) (exact-sine-cosine half)
      (let* ((sine (iv (- (car sine) radius) (+ (cdr sine) radius)))
             (cosine (iv (- (car cosine) radius) (+ (cdr cosine) radius)))
             (p (iv/ (iv along) (iv-sqrt (iv axis-square))))
             ;; The sine of the angle between the line of (cos, sin) and the line of (w, p).
             (across (iv-most (iv/ (iv- (iv* sine (iv w)) (iv* cosine p)) (iv-sqrt (iv share-square))))))
        ;; An arcsine is below x (1 + x^2) for an x below a half, and the angle is twice its half. Past that no more
        ;; is said than that two lines are never more than a quarter turn apart: an angle held so large that doubles
        ;; are turns apart has an answer that far off, and its bound allows it.
        (cond ((< across 1/2) (* 2 across (+ 1 (* across across))))
              ;; Past a half, an arcsine is still below a quarter turn of its argument.
              ((< across 1) (* across (cdr *exact-pi*)))
              (t (cdr *exact-pi*)))))))

(defun twist-check (label quaternions axes held record)
  "Every answer of a call held to docs/rotation.md: the report against what the rotation and the axis are, exactly;
the cosine of half the swing within 2^-50 and no more than one; the angle within 2^-49 over that cosine and 2^-51 of
itself of an angle of the twist; and that angle the one nearest the angle held, exactly, but within the angle's own
bound of a tie."
  (multiple-value-bind (out reports) (twist-run quaternions axes held)
    (dotimes (i (length held))
      (let* ((q (rationals-of quaternions (* 4 i) 4)) (a (rationals-of axes (* 3 i) 3)) (h (rational (aref held i)))
             (report (aref reports i)) (angle (aref out (* 2 i))) (cosine (aref out (1+ (* 2 i)))))
        (flet ((blank (wanted what)
                 (assert (= report wanted) () "~A, ~D: ~A, and the report is ~D." label i what report)
                 (assert (and (/= angle angle) (/= cosine cosine)) ()
                         "~A, ~D: ~A, and ~S and ~S are written." label i what angle cosine)))
          (cond
            ((every #'zerop q) (blank rotation:rotation-no-rotation "no rotation") (incf (twist-record-no-rotation record)))
            ((every #'zerop a) (blank rotation:rotation-no-axis "no axis") (incf (twist-record-no-axis record)))
            (t
             (let* ((w (first q)) (along (reduce #'+ (mapcar #'* (rest q) a))) (axis-square (reduce #'+ (mapcar #'* a a)))
                    (share-square (+ (* w w) (/ (* along along) axis-square)))
                    (c (iv/ (iv-sqrt (iv share-square)) (iv-length q)))
                    (least (expt 2 -26)))
               ;; The share about the axis is written whatever the report, and is never more than the whole.
               (assert (and (basis-finite-p cosine) (<= 0d0 cosine 1d0)) ()
                       "~A, ~D: the share about the axis is written as ~S." label i cosine)
               (twist-hold label i "the cosine of half the swing" (shape-off cosine c) (expt 2 -50) record)
               (cond
                 ((= report rotation:rotation-no-twist)
                  ;; Nothing about the axis, as the arithmetic has it: and exactly, no more than its reach.
                  (assert (<= (car c) (expt 2 -49)) ()
                          "~A, ~D: reported as no twist, and the share about the axis is ~E." label i (float (car c) 1d0))
                  (assert (and (/= angle angle) (= cosine 0d0)) () "~A, ~D: no twist, and ~S and ~S are written." label i angle cosine)
                  (incf (twist-record-no-twist record)))
                 (t
                  (cond ((= report rotation:rotation-given)
                         (assert (>= (cdr c) (* least (- 1 (expt 2 -45)))) ()
                                 "~A, ~D: the share about the axis is ~E, and the angle is reported as given." label i (float (cdr c) 1d0))
                         (incf (twist-record-answers record)))
                        (t
                         (assert (= report rotation:rotation-ill-conditioned) () "~A, ~D: report ~D." label i report)
                         (assert (<= (car c) (* least (+ 1 (expt 2 -45)))) ()
                                 "~A, ~D: the share about the axis is ~E, and the angle is reported as ill-conditioned." label i (float (car c) 1d0))
                         (incf (twist-record-ill-conditioned record))))
                  (assert (basis-finite-p angle) () "~A, ~D: ~S is written as an angle." label i angle)
                  ;; Where the share about the axis is within the arithmetic's reach of nothing, the angle is one of
                  ;; a line that is not known, and nothing is asked of it but that it is a number.
                  (when (> (car c) (expt 2 -49))
                    (let* ((first-part (/ (expt 2 -49) (car c)))
                           (bound (+ first-part (* (expt 2 -51) (abs (rational angle)))))
                           (off (twist-angle-off angle w along axis-square share-square)))
                      (twist-hold label i "the angle" off bound record)
                      ;; The angle written is OFF at most from a candidate, so that candidate is no farther from the
                      ;; angle held than this; and it is the nearest where that is a half turn at most. Past 2^52
                      ;; turns doubles are turns apart, and the bound is all there is.
                      (assert (<= (- (abs (- (rational angle) h)) off)
                                  (+ (cdr *exact-pi*) (if (< (abs h) (expt 2 54)) first-part bound)))
                              ()
                              "~A, ~D: the angle ~S is not the twist's nearest the angle held, ~S: it is ~E from it." label i angle
                              (aref held i) (float (abs (- (rational angle) h)) 1d0))))))))))))
    (values out reports)))

(defun twist-bits (mantissa exponent)
  "The double with the 53 places MANTISSA, a whole number from 2^52, and the exponent of its first place."
  (scale-float (coerce mantissa 'double-float) (- exponent 52)))

(defun twist-cases (label record &rest cases)
  "Cases of a quaternion, an axis and an angle held, as lists of numbers, checked as one call."
  (flet ((gather (place)
           (coerce (loop :for case :in cases
                         :append (mapcar (lambda (x) (coerce x 'double-float)) (let ((part (funcall place case))) (if (listp part) part (list part)))))
                   '(simple-array double-float (*)))))
    (twist-check label (gather #'first) (gather #'second) (gather #'third) record)))

;;; ---- What is known ---------------------------------------------------------------------------

(defun twist-known-tests (record)
  (let ((u least-positive-double-float) (top most-positive-double-float) (half-turn (coerce pi 'double-float)))
    ;; No swing: a rotation about the axis alone, whose angle is the rotation's own.
    (multiple-value-bind (out reports)
        (twist-cases "about the axis alone" record
                     '((1 0 0 0) (0 0 1) 0) '((1 0 0 1) (0 0 1) 0) '((1 0 0 -1) (0 0 5) 0) '((3 0 0 4) (0 0 1) 0)
                     '((-3 0 0 4) (0 0 1) 0) '((-3 0 0 -4) (0 0 1) 0) '((3 0 0 -4) (0 0 1) 0)
                     '((0.5 0.5 1 1) (1 2 2) 0) '((0.5 -0.5 -1 -1) (1 2 2) 100) '((0.5 0.5 1 1) (-1 -2 -2) -100))
      (assert (every #'zerop reports))
      (assert (and (= 0d0 (aref out 0)) (= 1d0 (aref out 1))) () "No rotation about an axis: ~S." (subseq out 0 2))
      (assert (and (= (/ half-turn 2) (aref out 2)) (= (- (/ half-turn 2)) (aref out 4)))
              () "A quarter turn each way: ~S and ~S." (aref out 2) (aref out 4))
      (loop :for i :below 10 :do (assert (<= (abs (- 1d0 (aref out (1+ (* 2 i))))) 1d-15))))
    ;; A twist of exactly a half turn: of the two angles a whole turn apart, the one on the side of the angle held.
    (multiple-value-bind (out reports)
        (twist-cases "a half turn about the axis" record
                     '((0 0 0 1) (0 0 1) 3) '((0 0 0 1) (0 0 1) -3) '((0 0 0 -1) (0 0 2) 3) '((0 0 0 1) (0 0 1) 0)
                     '((0 0 0 1) (0 0 1) 10) '((0 1 2 2) (1 2 2) -10))
      (assert (every #'zerop reports))
      (assert (and (= half-turn (aref out 0)) (= (- half-turn) (aref out 2)) (= half-turn (aref out 4))
                   (= half-turn (abs (aref out 6))))
              () "A half turn about the axis: ~S." out)
      (assert (and (< (abs (- (aref out 8) (* 3 half-turn))) 1d-14) (< (abs (+ (aref out 10) (* 3 half-turn))) 1d-14))))
    ;; A quaternion and its negative, and one of another length, are one rotation.
    (let ((out (twist-cases "a quaternion and its negative" record
                            '((0.3d0 -0.4d0 0.5d0 0.6d0) (1 2 2) 0.2d0) '((-0.3d0 0.4d0 -0.5d0 -0.6d0) (1 2 2) 0.2d0)
                            '((3d200 -4d200 5d200 6d200) (1d-200 2d-200 2d-200) 0.2d0)
                            '((-0.3d0 0.4d0 -0.5d0 -0.6d0) (1 2 2) -40) '((0.3d0 -0.4d0 0.5d0 0.6d0) (1 2 2) -40))))
      (assert (and (<= (abs (- (aref out 0) (aref out 2))) 1d-15) (<= (abs (- (aref out 0) (aref out 4))) 1d-15)
                   (<= (abs (- (aref out 6) (aref out 8))) 1d-14) (= (aref out 1) (aref out 3)))
              () "A quaternion and its negative: ~S." out))
    ;; The swing a hair short of a half turn, on both sides of 2^-26: with the axis the third, the quaternion
    ;; (0.6 e, 1, 0, 0.8 e) has e / sqrt(1 + e^2) of itself about the axis.
    (multiple-value-bind (out reports)
        (apply #'twist-cases "a swing short of a half turn" record
               (loop :for e :in (list (expt 2d0 -25) (* (expt 2d0 -26) (+ 1 (expt 2d0 -20))) (expt 2d0 -26)
                                      (* (expt 2d0 -26) (- 1 (expt 2d0 -20))) (expt 2d0 -27) 0d0 u)
                     :collect (list (list (* 0.6d0 e) 1 0 (* 0.8d0 e)) '(0 0 1) 1)))
      ;; Above 2^-26 given; at it and below, written and reported as ill-conditioned; nothing about the axis at all,
      ;; no twist; and the smallest numbers there are about it, whose squares are nothing, still an angle.
      (assert (equalp reports (indices 0 0 4 4 4 5 4)) () "On both sides of 2^-26: reports ~S." reports)
      (assert (and (= (aref out 12) (/ half-turn 2)) (= (aref out 13) 0d0)) () "The smallest share there is: ~S." (subseq out 12)))
    ;; Beside a tie, the candidate nearest the angle held and not the other: about no rotation the candidates are
    ;; the whole turns themselves. The first is the tie as near as doubles come to it at a small size, and the rest
    ;; are at sizes where a quotient rounded takes the wrong one. Each answer is past the angle held.
    (multiple-value-bind (out reports)
        (apply #'twist-cases "beside a tie" record
               (loop :for held :in (list (twist-bits #x1ab41b09886fea 5) (twist-bits #x1c6bf5269c3db4 49)
                                         (twist-bits #x104c62a945e95a 52) (- (twist-bits #x19f4877bef58bc 42)))
                     :collect (list '(1 0 0 0) '(0 0 1) held)))
      (assert (every #'zerop reports))
      (assert (and (= (aref out 0) (* 18 half-turn)) (> (aref out 2) 1000000000853942.5d0) (> (aref out 4) 4587586257807706d0)
                   (> (aref out 6) -7134508940246.184d0))
              () "Beside a tie: ~S." out))
    (twist-cases "beside a tie, a rotation of no special kind" record
                 (list (list (twist-bits #x10c96d60d87e84 -1) (twist-bits #x143ed037e68564 -2) (twist-bits #x1caa682c0bffb0 -2)
                             (- (twist-bits #x1d372eefdd60c2 -1)))
                       (list (twist-bits #x1617e859098750 -3) (- (twist-bits #x18e5369cd0fcf8 -2)) (- (twist-bits #x1372a1c5bbf8de -1)))
                       (twist-bits #x1c6bf5269545b9 49)))
    ;; The share about the axis is never more than the whole, where a rounding would have it so: a rotation about
    ;; its axis alone, and one within a rounding of it.
    (let ((out (twist-cases "no swing, where a rounding passes one" record
                            (list (list 0 (twist-bits #x1174414fc24b24 -1) (twist-bits #x1001611f372d6e -1) (- (twist-bits #x14f1a3dedcffd6 -1)))
                                  (list (twist-bits #x1174414fc24b24 -1) (twist-bits #x1001611f372d6e -1) (- (twist-bits #x14f1a3dedcffd6 -1)))
                                  0)
                            (list (list (twist-bits #x11d54325874b37 -11) (twist-bits #x19d34484d3d124 -2) (- (twist-bits #x1e439a04e7bae0 -5))
                                        (twist-bits #x152f956be1f3fe -1))
                                  (list (twist-bits #x15da3469090698 -1) (- (twist-bits #x199bba42ecfb94 -4)) (twist-bits #x11ed3b407aacda 0))
                                  0))))
      (assert (and (= 1d0 (aref out 1)) (= 1d0 (aref out 3))) () "No swing: the share about the axis is written as ~S and ~S." (aref out 1) (aref out 3)))
    (multiple-value-bind (out reports)
        (twist-cases "turned right over" record '((0 1 0 0) (0 0 1) 0) '((0 1 1 0) (0 0 3) 2) '((0 2 -1 0) (1 2 2) 0))
      (assert (equalp reports (indices 5 5 5)))
      (assert (loop :for i :below 3 :always (= 0d0 (aref out (1+ (* 2 i)))))))
    ;; Among the smallest numbers there are, and the largest.
    (multiple-value-bind (out reports)
        (twist-cases "the smallest numbers and the largest" record
                     (list (list u 0 0 0) (list 0 0 u) 0) (list (list u 0 0 u) (list 0 0 u) 0)
                     (list (list u u (- u) u) (list u 0 0) 0) (list (list 0 0 0 u) (list u u u) 0)
                     (list (list 1 0 0 u) (list 0 0 1) 0) (list (list 1 0 0 (expt 2d0 -600)) (list 0 0 u) 0)
                     (list (list u u u u) (list u u (- u)) 7) (list (list (* 3 u) 0 (* 4 u) 0) (list 0 (* 5 u) 0) 0)
                     (list (list top top (- top) top) (list top top top) 0) (list (list top 0 0 u) (list 0 0 top) 0)
                     (list (list top 0 0 top) (list u 0 top) -9) (list (list u 0 0 top) (list top top top) 0)
                     (list (list 1d300 0 0 1d-300) (list 0 0 1) 0) (list (list 1d-300 0 0 1d300) (list 0 0 1d-300) 0)
                     (list (list top top top top) (list u u u) 0))
      (assert (every #'zerop reports) () "Among the smallest numbers and the largest: reports ~S." reports)
      (assert (and (= 0d0 (aref out 0)) (= 1d0 (aref out 1)) (= (/ half-turn 2) (aref out 2)) (= 1d0 (aref out 3))))
      (assert (= (* 2 u) (aref out 8)) () "A twist of the smallest size there is: ~S." (aref out 8))
      (assert (= (expt 2d0 -599) (aref out 10))))
    ;; Nothing to turn, and nothing to turn about. A zero of either sign is a zero.
    (multiple-value-bind (out reports)
        (twist-cases "no rotation and no axis" record
                     '((0 0 0 0) (0 0 1) 0) '((1 0 0 0) (0 0 0) 0) '((0 0 0 0) (0 0 0) 0) '((-0d0 0 -0d0 0) (1 1 1) 0)
                     '((1 2 3 4) (0 -0d0 0) 5) '((1 0 0 1) (0 0 1) 0))
      (declare (ignore out))
      (assert (equalp reports (indices 3 6 3 3 6 0))))
    ;; An angle held many turns off: the answer is within a half turn of it, as far as a double tells angles apart.
    (multiple-value-bind (out reports)
        (apply #'twist-cases "an angle held far off" record
               (loop :for held :in (list 1d3 -1d3 12345.678d0 1d9 1d15 -1d15 (expt 2d0 52) (* 6 (expt 2d0 52)) (expt 2d0 60)
                                         1d100 -1d300 (expt 2d0 1022))
                     :collect (list '(0.3 -0.4 0.5 0.6) '(1 2 2) held)))
      (assert (every #'zerop reports))
      (assert (<= (abs (- (aref out 8) 1d15)) 3.3d0)))
    ;; At the top of the format too: the angle nearest the largest number there is, is a number.
    (multiple-value-bind (out reports)
        (apply #'twist-cases "an angle held at the top of the format" record
               (loop :for q :in '((0.3 -0.4 0.5 0.6) (1 0 0 1) (1 0 0 -1) (0 0 0 1) (1 0 0 0) (3 0 0 4) (3 0 0 -4))
                     :append (list (list q '(0 0 1) top) (list q '(0 0 1) (- top)))))
      (assert (every #'zerop reports) () "An angle held at the top of the format: reports ~S." reports)
      (assert (loop :for i :below 14 :always (= (abs (aref out (* 2 i))) top)) () "At the top of the format: ~S." out))
    (format t "ROTATION-TWIST-KNOWN-PASS~%")))

;;; ---- The meaning: a swing after a twist of a known angle -----------------------------------

(defun twist-meaning-tests (record)
  "A rotation built as a swing after a twist of a known angle, the product formed exactly, gives that angle back, and
the cosine of half the swing's. The axes are of whole numbers with whole lengths, and each swing's axis is across its
twist's exactly."
  (let ((count 0))
    (loop :for (axis length across) :in '(((0 0 1) 1 (1 0 0)) ((1 2 2) 3 (2 -1 0)) ((-3 0 4) 5 (0 1 0)) ((2 3 6) 7 (3 -2 0)))
          :do (let ((unit (/ 1 (rational (sqrt (coerce (reduce #'+ (mapcar #'* across across)) 'double-float))))))
                (dolist (theta '(-3d0 -1d0 0d0 1d-9 0.7d0 2.5d0 3.1d0))
                  (dolist (sigma (list 0d0 0.5d0 -2d0 3d0 (- pi 1d-3) (- pi 1d-6) (+ pi 1d-5)))
                    (dolist (twist-first '(t nil))
                      (let* ((twist (cons (rational (cos (/ theta 2)))
                                          (mapcar (lambda (x) (* (rational (sin (/ theta 2))) (/ x length))) axis)))
                             (swing (cons (rational (cos (/ sigma 2)))
                                          (mapcar (lambda (x) (* (rational (sin (/ sigma 2))) unit x)) across)))
                             (product (if twist-first (exact-product swing twist) (exact-product twist swing)))
                             (quaternion (coerce (mapcar (lambda (x) (coerce x 'double-float)) product) '(simple-array double-float (*))))
                             (axes (coerce (mapcar (lambda (x) (coerce x 'double-float)) axis) '(simple-array double-float (*))))
                             (share (abs (cos (/ sigma 2)))))
                        (multiple-value-bind (out reports) (twist-check "a swing and a twist" quaternion axes (doubles (+ theta 0.3d0)) record)
                          (assert (= 0 (aref reports 0)))
                          (assert (<= (abs (- (aref out 0) theta)) (+ (expt 2d0 -48) (/ (expt 2d0 -49) share))) ()
                                  "A twist of ~S about ~S and a swing of ~S: the angle written is ~S." theta axis sigma (aref out 0))
                          (assert (<= (abs (- (aref out 1) share)) 1d-15) ()
                                  "A swing of ~S: the cosine of its half is written as ~S." sigma (aref out 1))
                          (incf count))))))))
    (format t "ROTATION-TWIST-MEANING-PASS rotations=~D~%" count)))

;;; ---- Followed ----------------------------------------------------------------------------------

(defun twist-followed-tests ()
  "A hinge about (1, 2, 2) turned through more than ten turns each way in steps below a half turn, each answer given
back as the next call's angle held, is at every step at the angle it was turned to: alone, and under a swing."
  (let ((axis (doubles 1d0 2d0 2d0)) (steps 0))
    (dolist (swing (list nil (exp-run (doubles 0.8d0 -0.4d0 0d0)) (exp-run (doubles -2d0 1d0 0d0))))
      (let ((held 0d0))
        (flet ((turn-to (theta)
                 (let* ((quaternion (exp-run (doubles (/ theta 3) (* 2 (/ theta 3)) (* 2 (/ theta 3)))))
                        (quaternion (if swing (compose-run swing quaternion) quaternion)))
                   (multiple-value-bind (out reports) (twist-run quaternion axis (doubles held))
                     (assert (= 0 (aref reports 0)))
                     (assert (<= (abs (- (aref out 0) theta)) 1d-12) ()
                             "The hinge turned to ~S from ~S: the angle written is ~S." theta held (aref out 0))
                     (setf held (aref out 0))
                     (incf steps)))))
          (loop :for n :from 0 :to 80 :do (turn-to (* 0.9d0 n)))
          (loop :for n :from 80 :downto -80 :do (turn-to (* 0.9d0 n)))
          (loop :for n :from -80 :to 0 :do (turn-to (* 0.9d0 n)))
          (assert (<= (abs held) 1d-12)))))
    (format t "ROTATION-TWIST-FOLLOWED-PASS steps=~D~%" steps)))

;;; ---- Beside a tie ---------------------------------------------------------------------------------

(defun twist-tie-tests (record)
  "Angles held beside a tie, many turns out. About no rotation the candidates are the whole turns and the ties the odd
half turns. From 5 10^14 turns up, where doubles are a half apart, the ties are taken that have a double within a
twentieth of them on one side or the other, ten of each side; and the angle written is the turn on that side, which
twist-check holds it to. A whole turn is not a double, and what it is beyond its double is a tenth of a radian over
that many turns: the count of turns is right only where that is taken too."
  (let ((below '()) (above '()) (pi-middle (iv-middle *exact-pi*)))
    (loop :for turns :from (* 5 (expt 10 14))
          :until (and (>= (length below) 10) (>= (length above) 10))
          :do (let* ((tie (* (1+ (* 2 turns)) pi-middle)) (near (coerce tie 'double-float)) (off (- (rational near) tie)))
                (when (< 1/1000 (abs off) 1/20)
                  (if (minusp off)
                      (when (< (length below) 10) (push near below))
                      (when (< (length above) 10) (push near above))))))
    (flet ((run (label angles sign)
             (multiple-value-bind (out reports)
                 (apply #'twist-cases label record
                        (loop :for held :in angles
                              :append (list (list '(1 0 0 0) '(0 0 1) (* sign held)) (list '(0 0 0 -3) '(0 0 2) (* sign held)))))
               (assert (every #'zerop reports))
               out)))
      (let ((under (run "under a tie" below 1)) (over (run "over a tie" above 1))
            (under-back (run "under a tie, the other way" below -1)) (over-back (run "over a tie, the other way" above -1)))
        ;; About no rotation the turn below a tie is under the angle held and the turn above it over; and the same
        ;; the other way round.
        (loop :for held :in below :for k :from 0 :by 4
              :do (assert (and (< (aref under k) held) (> (aref under-back k) (- held))) () "Under a tie at ~S: ~S." held (aref under k)))
        (loop :for held :in above :for k :from 0 :by 4
              :do (assert (and (> (aref over k) held) (< (aref over-back k) (- held))) () "Over a tie at ~S: ~S." held (aref over k)))))
    (format t "ROTATION-TWIST-TIES-PASS ties=~D~%" (* 4 (+ (length below) (length above))))))

;;; ---- A family ------------------------------------------------------------------------------------

(defun twist-family (record)
  "Quaternions, axes and angles held of every size and sign, and quaternions with little of themselves about the
axis, down through 2^-26 of it."
  (flet ((number (span) (coerce (* (- (basis-random 2001) 1000) 1/1000 span) 'double-float)))
    (let ((quaternions '()) (axes '()) (held '()) (count 0)
          (sizes (list least-positive-double-float (expt 2d0 -1070) (expt 2d0 -1022) 1d-300 1d-150 1d-20 1d-3 1d0 7d0 1d10 1d150
                       1d300 (expt 2d0 1020)))
          (spans (list 0d0 1d0 10d0 1d3 1d9 1d15 1d30)))
      (flet ((add (quaternion axis angle)
               (setf quaternions (append quaternion quaternions) axes (append axis axes))
               (push angle held)
               (incf count)))
        (dolist (size sizes)
          (dolist (reach (list least-positive-double-float 1d-200 1d0 1d200 (expt 2d0 1020)))
            (dotimes (n 3)
              (add (list (* size (number 1)) (* size (number 1)) (* size (number 1)) (* size (number 1)))
                   (list (* reach (number 1)) (* reach (number 1)) (* reach (number 1)))
                   (number (nth (mod (+ n count) (length spans)) spans))))))
        ;; Little of the rotation about the axis: a share e of the numbers along it, and the rest across.
        (dolist (e (list 1d-3 1d-7 (* 1.5d0 (expt 2d0 -26)) (* 1.01d0 (expt 2d0 -26)) (* 0.99d0 (expt 2d0 -26))
                         (* 0.7d0 (expt 2d0 -26)) 1d-10 1d-300))
          (dotimes (n 6)
            (add (list (* e (number 1)) (number 1) (number 1) (* e (number 1))) (list 0d0 0d0 (number 5)) (number 10))
            (add (list (* e (number 1)) (* e (number 1)) (number 1) (number 1)) (list (number 5) 0d0 0d0) (number 10))))
        ;; Angles held so large that a count of turns from a quotient is a turn off beside a tie: 10^15 and a little,
        ;; and every size from 2^43 to 2^52.
        (dotimes (n 60)
          (add (list (number 1) (number 1) (number 1) (number 1)) (list (number 1) (number 1) (number 1))
               (+ 1d15 (coerce (basis-random 1000000) 'double-float))))
        (loop :for power :from 43 :to 52
              :do (dotimes (n 30)
                    (add (list (number 1) (number 1) (number 1) (number 1)) (list (number 1) (number 1) (number 1))
                         (* (expt 2d0 power) (+ 1 (/ (basis-random 100000) 100000d0)) (if (oddp n) -1 1))))))
      (twist-check "the family" (coerce quaternions '(simple-array double-float (*)))
                   (coerce axes '(simple-array double-float (*))) (coerce held '(simple-array double-float (*))) record)
      count)))

;;; ---- Refusals --------------------------------------------------------------------------------

(defun twist-refusal-tests ()
  (let ((quaternions (doubles 1d0 0d0 0d0 0d0 0.5d0 0.5d0 0.5d0 0.5d0)) (axes (doubles 0d0 0d0 1d0 1d0 2d0 2d0))
        (held (doubles 0d0 1d0)))
    (flet ((refused (code what quaternions axes held out-size reports-size)
             (let* ((out (basis-sentinel out-size)) (reports (rotation-reports reports-size))
                    (found (rc:twist-code quaternions axes held out reports)))
               (assert (= found code) () "~A: wanted status ~D and got ~D." what code found)
               (assert (and (basis-untouched-p out) (every (lambda (x) (= x 99)) reports)) ()
                       "~A: refused, and something was written." what))))
      (refused 1 "a quaternion that is not whole" (doubles 1d0 0d0 0d0 0d0 0.5d0 0.5d0 0.5d0) axes held 4 2)
      (refused 1 "a quaternion too many" (doubles 1d0 0d0 0d0 0d0 0.5d0 0.5d0 0.5d0 0.5d0 1d0 0d0 0d0 0d0) axes held 4 2)
      (refused 1 "an axis that is not whole" quaternions (doubles 0d0 0d0 1d0 1d0 2d0) held 4 2)
      (refused 1 "an axis too many" quaternions (doubles 0d0 0d0 1d0 1d0 2d0 2d0 0d0 0d0 1d0) held 4 2)
      (refused 1 "an angle held too many" quaternions axes (doubles 0d0 1d0 2d0) 4 2)
      (refused 1 "an angle held too few" quaternions axes (doubles 0d0) 4 2)
      (refused 1 "an output too short" quaternions axes held 3 2)
      (refused 1 "an output too long" quaternions axes held 5 2)
      (refused 1 "an output of one number a rotation" quaternions axes held 2 2)
      (refused 1 "reports too few" quaternions axes held 4 1)
      (refused 1 "reports too many" quaternions axes held 4 3)
      (dolist (bad (list sb-ext:double-float-positive-infinity sb-ext:double-float-negative-infinity
                         (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
        (refused 2 "a quaternion that is not finite" (doubles 1d0 0d0 0d0 0d0 0.5d0 0.5d0 bad 0.5d0) axes held 4 2)
        (refused 2 "an axis that is not finite" quaternions (doubles 0d0 0d0 1d0 1d0 2d0 bad) held 4 2)
        (refused 2 "an angle held that is not finite" quaternions axes (doubles bad 1d0) 4 2)
        ;; A size that is wrong is said before a number that is not finite.
        (refused 1 "a wrong size and a number that is not finite" quaternions axes (doubles bad 1d0) 4 3)))
    (assert (= 0 (rc:twist-code (doubles) (doubles) (doubles) (doubles) (indices))))
    ;; The inputs are read and not written.
    (let ((q (copy-seq quaternions)) (a (copy-seq axes)) (h (copy-seq held)))
      (twist-run quaternions axes held)
      (assert (and (same-bits-p q quaternions) (same-bits-p a axes) (same-bits-p h held))))
    (format t "ROTATION-TWIST-REFUSALS-PASS~%")))

(defun twist-batch-tests ()
  (let* ((quaternions (doubles 0.3d0 -0.4d0 0.5d0 0.6d0 0d0 1d0 0d0 0d0 0d0 0d0 0d0 0d0 -2d0 1d0 0.5d0 7d0))
         (axes (doubles 1d0 2d0 2d0 0d0 0d0 1d0 0d0 1d0 0d0 0d0 0d0 0d0)) (held (doubles 0d0 1d0 2d0 -50d0)) (count 4))
    (multiple-value-bind (whole whole-reports) (twist-run quaternions axes held)
      (assert (equalp whole-reports (indices 0 5 3 6)))
      (dotimes (i count)
        (multiple-value-bind (one report)
            (twist-run (subseq quaternions (* 4 i) (* 4 (1+ i))) (subseq axes (* 3 i) (* 3 (1+ i))) (subseq held i (1+ i)))
          (assert (and (same-bits-p one (subseq whole (* 2 i) (* 2 (1+ i)))) (= (aref report 0) (aref whole-reports i))) ()
                  "twist!: number ~D of the batch differs from its own call." i))))
    (let* ((tally (indices 0)) (out (basis-sentinel 8)) (reports (rotation-reports 4))
           (bytes (bytes-a-call (lambda (rounds) (rc:twist-loop quaternions axes held out reports tally rounds)) 20000)))
      (assert (zerop bytes) () "twist! allocates ~S bytes a call of 4." bytes)
      (assert (= 0 (aref tally 0)))
      (format t "ROTATION-TWIST-BATCH-PASS allocation: ~D bytes a call of 4~%" bytes))))

(defun run-rotation-twist-tests ()
  (let ((record (make-twist-record)))
    (twist-known-tests record)
    (twist-meaning-tests record)
    (twist-followed-tests)
    (twist-tie-tests record)
    (twist-refusal-tests)
    (let ((count (twist-family record)))
      (assert (and (plusp (twist-record-answers record)) (plusp (twist-record-no-twist record))
                   (plusp (twist-record-ill-conditioned record))
                   (plusp (twist-record-no-rotation record)) (plusp (twist-record-no-axis record)))
              () "A kind of answer was never reached: ~S answers, ~S no twist, ~S no rotation, ~S no axis."
              (twist-record-answers record) (twist-record-no-twist record) (twist-record-no-rotation record)
              (twist-record-no-axis record))
      (format t "ROTATION-TWIST-PASS family=~D answers=~D ill-conditioned=~D no-twist=~D no-rotation=~D no-axis=~D~%" count
              (twist-record-answers record) (twist-record-ill-conditioned record) (twist-record-no-twist record) (twist-record-no-rotation record)
              (twist-record-no-axis record))
      (format t "ROTATION-TWIST-BOUND worst-error=~,3F of its bound~%" (float (twist-record-ratio record) 1d0))))
  (twist-batch-tests))
