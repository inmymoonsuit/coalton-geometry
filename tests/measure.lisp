;;;; The distances of the measure module against docs/measure.md. Every input is a rational number, and so is every
;;;; foot and nearest point; a distance is the root of a rational, enclosed in an interval. A difference of two
;;;; points is taken as the doubles give it, as the contract states its promises, and everything after it exactly.

(in-package #:coalton-geometry/tests)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (sb-ext:add-package-local-nickname "MEASURE" "COALTON-GEOMETRY/MEASURE")
  (sb-ext:add-package-local-nickname "MC" "COALTON-GEOMETRY/TESTS/MEASURE-CALLERS"))

;;; ---- Holding what is written -----------------------------------------------------------------

(defstruct measure-record (answers 0) (not-held 0) (no-direction 0) (no-gradient 0) (parallel 0) (along-axis 0)
  (ratios (make-hash-table :test 'equal)))

(defparameter *half-least* (expt 2 -1075) "Half the smallest number there is: what a rounding among them may cost.")

(defun measure-hold (label i kind computed exact bound record)
  "One number written against its exact value, a rational or an interval, within BOUND; the worst of a KIND is kept."
  (assert (basis-finite-p computed) () "~A, ~D, ~A: ~S is written as given." label i kind computed)
  (let ((off (shape-off computed (if (consp exact) exact (iv exact)))))
    (assert (<= off bound) () "~A, ~D, ~A: ~S is off its exact value ~E by ~E, and its bound is ~E." label i kind computed
            (float (if (consp exact) (iv-middle exact) exact) 1d0) (float off 1d0) (float bound 1d0))
    ;; Among the smallest numbers a rounding of half of one is most of any bound, and is kept apart, so that the
    ;; worst of a kind says how much room its bound has at sizes where numbers have their places.
    (when (plusp bound)
      (let ((kind (if (> bound (* 1024 *half-least*)) kind "among the smallest numbers, any")))
        (setf (gethash kind (measure-record-ratios record)) (max (gethash kind (measure-record-ratios record) 0) (/ off bound)))))))

(defun measure-nans-p (out base from to)
  (loop :for k :from from :below to :always (/= (aref out (+ base k)) (aref out (+ base k)))))

(defun measure-blank (label i out base width report wanted what)
  (assert (= report wanted) () "~A, ~D: ~A, and the report is ~D." label i what report)
  (assert (measure-nans-p out base 0 width) () "~A, ~D: ~A, and ~S is written." label i what (subseq out base (+ base width))))

(defun doubles-of (array from count)
  (loop :for k :from from :below (+ from count) :collect (aref array k)))

(defun exact-dot (a b) (reduce #'+ (mapcar #'* a b)))

(defun past-the-top-p (&rest numbers)
  "Whether a number among these exact ones is past the top of the format, as the arithmetic rounds it: within a part
in 2^50 of the largest number there is, or beyond."
  (some (lambda (x) (>= (abs (if (consp x) (iv-most x) x)) (* (expt 2 1024) (- 1 (expt 2 -50))))) numbers))

(defun half-a-place (written)
  "Half the last place of a double as written, or more: what one rounding of it may cost."
  (* (expt 2 -53) (abs (rational written))))

(defun measure-run (call width inputs count)
  (let ((out (basis-sentinel (* width count))) (reports (rotation-reports count)))
    (assert (= 0 (apply call (append inputs (list out reports)))))
    (values out reports)))

;;; ---- Between two points ----------------------------------------------------------------------

(defun distance-check (label first second record)
  "The distance within 2^-51 of itself and half the smallest number, of the length of the difference as the doubles
give it; each number of the unit vector within 2^-51."
  (let ((count (/ (length first) 3)))
    (multiple-value-bind (out reports) (measure-run #'mc:distance-code 4 (list first second) count)
      (dotimes (i count)
        (let* ((difference (mapcar #'- (doubles-of second (* 3 i) 3) (doubles-of first (* 3 i) 3)))
               (report (aref reports i)) (base (* 4 i)))
          (cond
            ((notevery #'basis-finite-p difference)
             (measure-blank label i out base 4 report measure:measure-not-held "a difference too large")
             (incf (measure-record-not-held record)))
            ((every #'zerop difference)
             (assert (and (= report measure:measure-no-gradient) (= 0d0 (aref out base)) (measure-nans-p out base 1 4)) ()
                     "~A, ~D: two points that are one, and ~S with report ~D." label i (subseq out base (+ base 4)) report)
             (incf (measure-record-no-gradient record)))
            (t
             (let* ((exact (mapcar #'rational difference)) (long (iv-length exact)))
               (cond
                 ((= report measure:measure-not-held)
                  (assert (past-the-top-p long) () "~A, ~D: not held, and the distance is ~E." label i (float (cdr long) 1d0))
                  (assert (measure-nans-p out base 0 4))
                  (incf (measure-record-not-held record)))
                 (t
                  (assert (= report measure:measure-given) () "~A, ~D: report ~D." label i report)
                  (incf (measure-record-answers record))
                  (measure-hold label i "distance" (aref out base) long (+ *half-least* (* (expt 2 -51) (cdr long))) record)
                  (loop :for x :in exact :for j :from 1
                        :do (measure-hold label i "distance, unit vector" (aref out (+ base j)) (iv/ (iv x) long) (expt 2 -51) record)))))))))
      (values out reports))))

;;; ---- From a point to a line ------------------------------------------------------------------

(defun exact-foot-on-line (offset point direction)
  "For an offset of a point from a line's point, exactly: the foot, the part of the offset across the line, and the
parameter of the foot in units of the direction."
  (let ((step (/ (exact-dot offset direction) (exact-dot direction direction))))
    (values (mapcar (lambda (p v) (+ p (* step v))) point direction)
            (mapcar (lambda (r v) (- r (* step v))) offset direction)
            step)))

(defun point-line-check (label points lines record)
  "The distance within 2^-50 of the offset's length; the foot within that and a rounding of itself; the unit vector
within 2^-50 of the offset's length over the distance."
  (let ((count (/ (length points) 3)))
    (multiple-value-bind (out reports) (measure-run #'mc:point-line-code 7 (list points lines) count)
      (dotimes (i count)
        (let* ((point (doubles-of lines (* 6 i) 3)) (direction (rationals-of lines (+ (* 6 i) 3) 3))
               (offset (mapcar #'- (doubles-of points (* 3 i) 3) point))
               (report (aref reports i)) (base (* 7 i)))
          (cond
            ((every #'zerop direction)
             (measure-blank label i out base 7 report measure:measure-no-direction "no direction")
             (incf (measure-record-no-direction record)))
            ((notevery #'basis-finite-p offset)
             (measure-blank label i out base 7 report measure:measure-not-held "an offset too large")
             (incf (measure-record-not-held record)))
            (t
             (let* ((offset (mapcar #'rational offset)) (point (mapcar #'rational point)) (reach (iv-length offset))
                    (slack (* (expt 2 -50) (cdr reach))))
               (multiple-value-bind (foot across) (exact-foot-on-line offset point direction)
                 (let ((distance (iv-length across)))
                   (flet ((hold-foot ()
                            (loop :for f :in foot :for j :from 1
                                  :do (measure-hold label i "point-line, foot" (aref out (+ base j)) f
                                                    (+ *half-least* slack (half-a-place (aref out (+ base j)))) record))))
                     (cond
                       ((= report measure:measure-not-held)
                        (assert (apply #'past-the-top-p distance foot) () "~A, ~D: not held, and every number of the answer can be." label i)
                        (assert (measure-nans-p out base 0 7))
                        (incf (measure-record-not-held record)))
                       ((= report measure:measure-no-gradient)
                        ;; On the line, to the arithmetic: the distance is no more than its own bound.
                        (assert (<= (cdr distance) slack) () "~A, ~D: no gradient, and the distance is ~E." label i (float (cdr distance) 1d0))
                        (assert (and (= 0d0 (aref out base)) (measure-nans-p out base 4 7)))
                        (hold-foot)
                        (incf (measure-record-no-gradient record)))
                       (t
                        (assert (= report measure:measure-given) () "~A, ~D: report ~D." label i report)
                        (incf (measure-record-answers record))
                        (measure-hold label i "point-line, distance" (aref out base) distance (+ *half-least* slack) record)
                        (hold-foot)
                        (loop :for j :from 4 :below 7
                              :do (assert (<= (abs (aref out (+ base j))) (+ 1 (expt 2d0 -50))) ()
                                          "~A, ~D: ~S is written in a unit vector." label i (aref out (+ base j))))
                        ;; Where the distance is within the bound of nothing the direction off the line is not
                        ;; known, and nothing is asked of it but that it is a unit vector's.
                        (when (> (car distance) slack)
                          (loop :for a :in across :for j :from 4
                                :do (measure-hold label i "point-line, unit vector" (aref out (+ base j)) (iv/ (iv a) distance)
                                                  (/ slack (car distance)) record)))))))))))))
      (values out reports))))

;;; ---- From a point to a plane -----------------------------------------------------------------

(defun point-plane-check (label points planes record)
  "The signed distance within 2^-50 of the offset's length; the foot within that and a rounding of the point's own
number; each number of the unit normal within 2^-51."
  (let ((count (/ (length points) 3)))
    (multiple-value-bind (out reports) (measure-run #'mc:point-plane-code 7 (list points planes) count)
      (dotimes (i count)
        (let* ((point (doubles-of points (* 3 i) 3)) (normal (rationals-of planes (+ (* 6 i) 3) 3))
               (offset (mapcar #'- point (doubles-of planes (* 6 i) 3)))
               (report (aref reports i)) (base (* 7 i)))
          (cond
            ((every #'zerop normal)
             (measure-blank label i out base 7 report measure:measure-no-direction "no normal")
             (incf (measure-record-no-direction record)))
            ((notevery #'basis-finite-p offset)
             (measure-blank label i out base 7 report measure:measure-not-held "an offset too large")
             (incf (measure-record-not-held record)))
            (t
             (let* ((offset (mapcar #'rational offset)) (point (mapcar #'rational point)) (reach (iv-length offset))
                    (slack (* (expt 2 -50) (cdr reach))) (long (iv-length normal))
                    (signed (iv/ (iv (exact-dot offset normal)) long))
                    (step (/ (exact-dot offset normal) (exact-dot normal normal)))
                    (foot (mapcar (lambda (x n) (- x (* step n))) point normal)))
               (cond
                 ((= report measure:measure-not-held)
                  (assert (apply #'past-the-top-p signed foot) () "~A, ~D: not held, and every number of the answer can be." label i)
                  (assert (measure-nans-p out base 0 7))
                  (incf (measure-record-not-held record)))
                 (t
                  (assert (= report measure:measure-given) () "~A, ~D: report ~D." label i report)
                  (incf (measure-record-answers record))
                  (measure-hold label i "point-plane, signed distance" (aref out base) signed (+ *half-least* slack) record)
                  (loop :for f :in foot :for j :from 1
                        :do (measure-hold label i "point-plane, foot" (aref out (+ base j)) f
                                          (+ *half-least* slack (half-a-place (aref out (+ base j)))) record))
                  (loop :for n :in normal :for j :from 4
                        :do (measure-hold label i "point-plane, unit normal" (aref out (+ base j)) (iv/ (iv n) long) (expt 2 -51) record)))))))))
      (values out reports))))

;;; ---- Between two lines -----------------------------------------------------------------------

(defun line-line-check (label first second parallel record)
  "The sine of the angle between the lines within 2^-50. Where it is above the tolerance: the distance within 2^-49
of the length between the lines' points over the sine, and each nearest point within 2^-48 of that length over the
square of the sine, and a rounding of itself. Where it is not: the first line's point, bit for bit, its foot on the
second line and its distance from it, as point-line! promises them."
  (let ((count (/ (length first) 6)))
    (multiple-value-bind (out reports) (measure-run (lambda (a b out reports) (mc:line-line-code a b parallel out reports)) 8
                                                    (list first second) count)
      (dotimes (i count)
        (let* ((p1 (doubles-of first (* 6 i) 3)) (v1 (rationals-of first (+ (* 6 i) 3) 3))
               (p2 (doubles-of second (* 6 i) 3)) (v2 (rationals-of second (+ (* 6 i) 3) 3))
               (between (mapcar #'- p2 p1)) (report (aref reports i)) (base (* 8 i)))
          (cond
            ((or (every #'zerop v1) (every #'zerop v2))
             (measure-blank label i out base 8 report measure:measure-no-direction "no direction")
             (incf (measure-record-no-direction record)))
            ((notevery #'basis-finite-p between)
             (measure-blank label i out base 8 report measure:measure-not-held "points too far apart")
             (incf (measure-record-not-held record)))
            (t
             (let* ((w (mapcar #'rational between)) (p1r (mapcar #'rational p1)) (p2r (mapcar #'rational p2))
                    (reach (iv-length w)) (n (exact-cross v1 v2)) (nn (exact-dot n n))
                    (sine (iv/ (iv-sqrt (iv nn)) (iv* (iv-length v1) (iv-length v2))))
                    (tolerance (rational parallel)))
               (flet ((hold-point (kind from exact bound)
                        (loop :for c :in exact :for j :from from
                              :do (measure-hold label i kind (aref out (+ base j)) c
                                                (+ *half-least* bound (half-a-place (aref out (+ base j)))) record))))
                 (cond
                   ((= report measure:measure-parallel)
                    (assert (<= (car sine) (+ tolerance (expt 2 -50))) ()
                            "~A, ~D: reported parallel, and the sine is ~E against ~E." label i (float (car sine) 1d0) parallel)
                    (incf (measure-record-parallel record))
                    (measure-hold label i "line-line, sine" (aref out (+ base 7)) sine (expt 2 -50) record)
                    (assert (equalp (doubles-of out (+ base 1) 3) p1) () "~A, ~D: parallel, and the first point is ~S." label i
                            (doubles-of out (+ base 1) 3))
                    (multiple-value-bind (foot across) (exact-foot-on-line (mapcar #'- w) p2r v2)
                      (let ((slack (* (expt 2 -50) (cdr reach))))
                        (measure-hold label i "line-line, parallel distance" (aref out base) (iv-length across) (+ *half-least* slack) record)
                        (hold-point "line-line, parallel foot" 4 foot slack))))
                   ((= report measure:measure-not-held)
                    ;; A number of the answer is past the top of the format: of the answer for lines taken as
                    ;; parallel, or of the answer for lines that are not; or the lines are so near parallel that the
                    ;; promise itself is wider than the format, which a sine below 2^-1023 makes it.
                    (assert (or (multiple-value-bind (foot across) (exact-foot-on-line (mapcar #'- w) p2r v2)
                                  (apply #'past-the-top-p (iv-length across) foot))
                                (and (plusp nn)
                                     (or (>= (/ (cdr reach) (* (car sine) (car sine))) (expt 2 960))
                                         (apply #'past-the-top-p (iv/ (iv (abs (exact-dot w n))) (iv-sqrt (iv nn)))
                                                (append (mapcar (lambda (p v) (+ p (* (/ (exact-dot (exact-cross w v2) n) nn) v))) p1r v1)
                                                        (mapcar (lambda (p v) (+ p (* (/ (exact-dot (exact-cross w v1) n) nn) v))) p2r v2))))))
                            () "~A, ~D: not held, and every number of the answer can be." label i)
                    (assert (measure-nans-p out base 0 8))
                    (incf (measure-record-not-held record)))
                   (t
                    (assert (= report measure:measure-given) () "~A, ~D: report ~D." label i report)
                    (assert (>= (cdr sine) (- tolerance (expt 2 -50))) ()
                            "~A, ~D: given, and the sine is ~E against a tolerance of ~E." label i (float (cdr sine) 1d0) parallel)
                    (assert (plusp nn) () "~A, ~D: given, and the lines are parallel exactly." label i)
                    (incf (measure-record-answers record))
                    (measure-hold label i "line-line, sine" (aref out (+ base 7)) sine (expt 2 -50) record)
                    ;; The bounds are in the sine as written, which is all a caller has of it.
                    (let* ((written (rational (aref out (+ base 7))))
                           (over-sine (/ (cdr reach) written))
                           (distance (iv/ (iv (abs (exact-dot w n))) (iv-sqrt (iv nn))))
                           (t1 (/ (exact-dot (exact-cross w v2) n) nn)) (t2 (/ (exact-dot (exact-cross w v1) n) nn)))
                      (measure-hold label i "line-line, distance" (aref out base) distance
                                    (+ *half-least* (* (expt 2 -49) over-sine)) record)
                      (hold-point "line-line, nearest point" 1 (mapcar (lambda (p v) (+ p (* t1 v))) p1r v1)
                                  (* (expt 2 -48) (/ over-sine written)))
                      (hold-point "line-line, nearest point" 4 (mapcar (lambda (p v) (+ p (* t2 v))) p2r v2)
                                  (* (expt 2 -48) (/ over-sine written))))))))))))
      (values out reports))))

;;; ---- Cases as lists ------------------------------------------------------------------------------

(defun measure-array (parts)
  (coerce (loop :for part :in parts :append (mapcar (lambda (x) (coerce x 'double-float)) part)) '(simple-array double-float (*))))

(defun distance-cases (label record &rest cases)
  (distance-check label (measure-array (mapcar #'first cases)) (measure-array (mapcar #'second cases)) record))

(defun point-line-cases (label record &rest cases)
  "Cases of a point, a line's point and its direction."
  (point-line-check label (measure-array (mapcar #'first cases))
                    (measure-array (mapcar (lambda (case) (append (second case) (third case))) cases)) record))

(defun point-plane-cases (label record &rest cases)
  (point-plane-check label (measure-array (mapcar #'first cases))
                     (measure-array (mapcar (lambda (case) (append (second case) (third case))) cases)) record))

(defun line-line-cases (label record parallel &rest cases)
  "Cases of a first line's point and direction and a second's."
  (line-line-check label (measure-array (mapcar (lambda (case) (append (first case) (second case))) cases))
                   (measure-array (mapcar (lambda (case) (append (third case) (fourth case))) cases)) parallel record))

;;; ---- What is known ---------------------------------------------------------------------------

(defun measure-known-tests (record)
  (let ((u least-positive-double-float) (top most-positive-double-float))
    ;; Between two points.
    (multiple-value-bind (out reports)
        (distance-cases "points" record
                        '((0 0 0) (3 4 0)) '((1 1 1) (1 1 1)) (list (list 0 0 0) (list u 0 0)) (list (list 0 0 0) (list u u 0))
                        (list (list u 0 0) (list 0 0 0)) (list (list 0 0 0) (list top 0 0)) (list (list 0 0 0) (list top top top))
                        (list (list (- top) 0 0) (list top 0 0)) (list (list top top top) (list top top top))
                        '((-0d0 0 0) (0 -0d0 0)) (list (list 1d300 -1d300 0) (list -1d300 1d300 1d-300))
                        (list (list 1d16 0 0) (list (+ 1d16 2) 2 -1)))
      (assert (equalp reports (indices 0 3 0 0 0 0 1 1 3 3 0 0)) () "Between two points: reports ~S." reports)
      (assert (equalp (subseq out 0 4) (doubles 5d0 0.6d0 0.8d0 0d0)) () "Three and four: ~S." (subseq out 0 4))
      (assert (and (= u (aref out 8)) (= 1d0 (aref out 9)) (= u (aref out 12)) (= -1d0 (aref out 17)) (= top (aref out 20)))
              () "The smallest and the largest: ~S." out))
    ;; From a point to a line.
    (multiple-value-bind (out reports)
        (point-line-cases "a point and a line" record
                          '((1 2 0) (0 0 0) (1 0 0)) '((1 2 0) (0 0 0) (-7 0 0)) '((5 0 0) (0 0 0) (1 0 0)) '((0 0 0) (0 0 0) (1 2 3))
                          '((1 2 3) (0 0 0) (0 0 0)) '((3 4 12) (0 0 0) (0 0 5))
                          (list (list 0 u 0) (list 0 0 0) (list u 0 0)) (list (list u u 0) (list 0 0 0) (list top 0 0))
                          (list (list top top 0) (list 0 0 0) (list u u 0)) (list (list top 0 0) (list 0 0 0) (list 0 u 0))
                          (list (list top top top) (list 0 0 0) (list 1 0 0)) (list (list top 0 0) (list (- top) 0 0) (list 1 1 0))
                          '((1d16 1 0) (0 0 0) (1 0 0)) '((1d16 1 0) (1d16 0 0) (3 0 0)) '((1 1 1) (0 0 0) (1d-200 1d-200 1d-200)))
      (assert (equalp reports (indices 0 0 3 3 2 0 0 0 0 0 1 1 0 0 0)) () "A point and a line: reports ~S." reports)
      (assert (equalp (subseq out 0 7) (doubles 2d0 1d0 0d0 0d0 0d0 1d0 0d0)) () "Two above the first axis: ~S." (subseq out 0 7))
      (assert (equalp (subseq out 14 18) (doubles 0d0 5d0 0d0 0d0)))
      (assert (equalp (subseq out 35 42) (doubles 5d0 0d0 0d0 12d0 0.6d0 0.8d0 0d0)) () "A foot above the line's point: ~S." (subseq out 35 42))
      (assert (and (= u (aref out 42)) (= 1d0 (aref out 47))) () "One of the smallest numbers from a line: ~S." (subseq out 42 49))
      (assert (and (= 1d0 (aref out 84)) (= 1d16 (aref out 85))) () "Far along a line and one off it: ~S." (subseq out 84 91)))
    ;; A foot on the far side of nothing from the line's own point, each near the top of the format: the offset
    ;; between them is past it, and the foot and the distance are not. And a point among the smallest numbers
    ;; whose distance from its line is below half of one: written as nothing, and given, with its unit vector.
    (let ((high (* 1.5d0 (expt 2d0 1022))) (low (- (expt 2d0 1023))))
      (multiple-value-bind (out reports)
          (point-line-cases "a foot across nothing from the line's point" record
                            (list (list high high 0) (list low low 0) (list 2 1 0))
                            (list (list (* 4 u) u 0) (list 0 0 0) (list 3 1 0)))
        (assert (equalp reports (indices 0 0)) () "A foot across nothing: reports ~S." reports)
        (assert (and (= 0d0 (aref out 7)) (< 0.3d0 (aref out 11) 0.32d0) (< -0.95d0 (aref out 12) -0.94d0)) ()
                "Below half the smallest number from a line: ~S." (subseq out 7 14)))
      (multiple-value-bind (out reports)
          (line-line-cases "nearest points across nothing from the lines' points" record 0d0
                           (list (list low 0 0) (list 1 0 0) (list high low 0) (list 1 1 0))
                           (list (list high high 0) (list 2 1 0) (list low low 0) (list 2 1 0))
                           ;; A rounding from parallel among the smallest numbers: the way along the line is past
                           ;; the top of the format, and the promise is wider than it.
                           (list (list 0 0 0) (list 1 u 0) (list 0 (* 4 u) 0) (list 1 0 0))
                           ;; One point for both lines, with zeros of either sign: the points written are it.
                           '((0 -0d0 0) (1 2 2) (0 -0d0 -0d0) (2 4 4)))
        (assert (equalp reports (indices 0 4 1 4)) () "Nearest points across nothing: reports ~S." reports)
        (assert (same-bits-p (subseq out 28 31) (doubles 0d0 -0d0 -0d0)) () "The second line's own point: ~S." (subseq out 28 31))))
    ;; From a point to a plane.
    (multiple-value-bind (out reports)
        (point-plane-cases "a point and a plane" record
                           '((1 2 3) (0 0 0) (0 0 1)) '((1 2 3) (0 0 0) (0 0 -4)) '((1 2 0) (9 9 0) (0 0 1)) '((2 2 2) (2 2 2) (1 1 1))
                           '((1 2 3) (0 0 0) (0 0 0)) (list (list 0 0 u) (list 0 0 0) (list 0 0 u))
                           (list (list u u u) (list 0 0 0) (list top top top)) (list (list top 0 0) (list 0 0 0) (list u 0 0))
                           (list (list top top top) (list 0 0 0) (list 1 1 1)) (list (list top 0 0) (list (- top) 0 0) (list 1 0 0))
                           '((3 4 0) (0 0 0) (3 4 0))
                           ;; A signed distance past the top of the format, from a point whose foot is not.
                           (list (list (* 0.75d0 top) (* 0.75d0 top) (* 0.75d0 top)) (list 0 0 0) (list 1 1 1)))
      (assert (equalp reports (indices 0 0 0 0 2 0 0 0 1 1 0 1)) () "A point and a plane: reports ~S." reports)
      (assert (equalp (subseq out 0 7) (doubles 3d0 1d0 2d0 0d0 0d0 0d0 1d0)) () "Three above a plane: ~S." (subseq out 0 7))
      (assert (equalp (subseq out 7 14) (doubles -3d0 1d0 2d0 0d0 0d0 0d0 -1d0)) () "Three below it, by its normal: ~S." (subseq out 7 14))
      (assert (and (= 0d0 (aref out 14)) (= 0d0 (aref out 21))))
      (assert (and (= u (aref out 35)) (= top (aref out 49))))
      (assert (equalp (subseq out 70 77) (doubles 5d0 0d0 0d0 0d0 0.6d0 0.8d0 0d0)) () "Five from a plane through nothing: ~S." (subseq out 70 77)))
    ;; Between two lines: skew, meeting, parallel, and one line twice.
    (multiple-value-bind (out reports)
        (line-line-cases "two lines" record 0d0
                         '((0 0 0) (1 0 0) (0 0 1) (0 1 0)) '((0 0 0) (2 0 0) (1 1 0) (0 -3 0)) '((0 0 0) (1 2 3) (0 0 5) (2 4 6))
                         '((1 2 3) (1 1 0) (1 2 3) (1 -1 0)) '((1 2 3) (1 1 1) (1 2 3) (-2 -2 -2)) '((0 0 0) (0 0 0) (1 1 1) (1 0 0))
                         '((0 0 0) (1 0 0) (1 1 1) (0 0 0)) '((5 0 0) (1 0 0) (0 3 4) (1 0 0))
                         (list (list 0 0 0) (list u 0 0) (list 0 0 u) (list 0 u 0)) (list (list 0 0 0) (list top 0 0) (list 0 0 top) (list 0 top 0))
                         (list (list (- top) 0 0) (list 1 0 0) (list top 0 0) (list 0 1 0))
                         '((7 1 0) (1 0 0) (-2 0 3) (0 1 0))
                         ;; Lines whose nearest points are held and whose distance is past the top of the format; and
                         ;; lines of a plane that meet farther away than there are numbers.
                         (list (list 0 0 0) (list 1 -1 0) (list (* 0.75d0 top) (* 0.75d0 top) (* 0.75d0 top)) (list 1 1 -2))
                         '((0 0 0) (1 0 0) (0 1d200 0) (1 1d-200 0)))
      (assert (equalp reports (indices 0 0 4 0 4 2 2 4 0 0 1 0 1 1)) () "Two lines: reports ~S." reports)
      (assert (equalp (subseq out 0 8) (doubles 1d0 0d0 0d0 0d0 0d0 0d0 1d0 1d0)) () "Skew lines one apart: ~S." (subseq out 0 8))
      (assert (equalp (subseq out 8 16) (doubles 0d0 1d0 0d0 0d0 1d0 0d0 0d0 1d0)) () "Lines that meet: ~S." (subseq out 8 16))
      (assert (and (= 0d0 (aref out 23)) (= 0d0 (aref out 39)) (= 5d0 (aref out 56))
                   (equalp (subseq out 57 63) (doubles 5d0 0d0 0d0 5d0 3d0 4d0)))
              () "Parallel lines: ~S." out)
      (assert (and (= u (aref out 64)) (= top (aref out 72))))
      (assert (equalp (subseq out 88 95) (doubles 3d0 -2d0 1d0 0d0 -2d0 1d0 3d0)) () "Skew lines three apart: ~S." (subseq out 88 95)))
    ;; A tolerance takes lines within it as parallel, and none beyond it.
    (flet ((angled (sine) (list '(0 0 0) '(1 0 0) '(0 0 2) (list (sqrt (- 1 (* sine sine))) sine 0))))
      (multiple-value-bind (out reports)
          (line-line-cases "lines within a tolerance" record 1d-3 (angled 1d-2) (angled 2d-3) (angled 5d-4) (angled 1d-9) (angled 0d0))
        (assert (equalp reports (indices 0 0 4 4 4)) () "Within a tolerance: reports ~S." reports)
        (assert (and (= 2d0 (aref out 0)) (= 2d0 (aref out 16)) (= 2d0 (aref out 32)))))
      (multiple-value-bind (out reports) (line-line-cases "lines nearly parallel, and no tolerance" record 0d0 (angled 1d-9) (angled 1d-200))
        (declare (ignore out))
        (assert (equalp reports (indices 0 0)) () "With no tolerance: reports ~S." reports)))
    (format t "MEASURE-KNOWN-PASS~%")))

;;; ---- The meaning of each gradient ------------------------------------------------------------

(defun measure-meaning-tests ()
  "Each gradient written is what its measure moves by: in exact arithmetic, the measure of the point moved a little is
the measure and the gradient times the move, to the second order of the move over the distance."
  (let ((count 0)
        (moves (list (list (expt 2 -40) 0 0) (list 0 (- (expt 2 -41)) (expt 2 -40)) (list (expt 2 -42) (expt 2 -40) (- (expt 2 -41))))))
    (flet ((moved (point move) (mapcar #'+ point move))
           (agree (what before after gradient move distance)
             ;; AFTER less BEFORE is the gradient times the move, within the move squared over the distance and a
             ;; part in 2^45 of the move.
             (let* ((size (cdr (iv-length move)))
                    (claimed (exact-dot (mapcar #'rational gradient) move))
                    (change (iv- after before))
                    (room (+ (/ (* size size) distance) (* (expt 2 -45) size))))
               (assert (<= (max (abs (- (car change) claimed)) (abs (- (cdr change) claimed))) room) ()
                       "~A: the measure moves by ~E and its gradient says ~E." what (float (iv-middle change) 1d0) (float claimed 1d0))
               (incf count))))
      (dolist (case '(((1 2 3) (4 -1 2)) ((0 0 0) (3 4 12)) ((0.5d0 0.25d0 -1) (0.5d0 2 7))))
        (let* ((a (mapcar #'rational (first case))) (b (mapcar #'rational (second case)))
               (out (measure-run #'mc:distance-code 4 (list (measure-array (list a)) (measure-array (list b))) 1))
               (gradient (doubles-of out 1 3)))
          (dolist (move moves)
            (agree "distance!, the second point" (iv-length (mapcar #'- b a)) (iv-length (mapcar #'- (moved b move) a)) gradient move 1)
            (agree "distance!, the first point" (iv-length (mapcar #'- b a)) (iv-length (mapcar #'- b (moved a move)))
                   (mapcar #'- gradient) move 1))))
      (dolist (case '(((1 2 3) (0 0 0) (1 1 0)) ((4 -1 2) (1 1 1) (0 2 -3)) ((0 5 0) (7 0 0) (1 0 0))))
        (destructuring-bind (x p v) (mapcar (lambda (part) (mapcar #'rational part)) case)
          (flet ((far (point) (iv-length (nth-value 1 (exact-foot-on-line (mapcar #'- point p) p v)))))
            (let* ((out (measure-run #'mc:point-line-code 7 (list (measure-array (list x)) (measure-array (list (append p v)))) 1))
                   (gradient (doubles-of out 4 3)))
              (dolist (move moves)
                (agree "point-line!" (far x) (far (moved x move)) gradient move 1))))))
      (dolist (case '(((1 2 3) (0 0 0) (1 1 0)) ((4 -1 2) (1 1 1) (0 2 -3)) ((0 5 0) (7 0 0) (1 0 0))))
        (destructuring-bind (x p n) (mapcar (lambda (part) (mapcar #'rational part)) case)
          (flet ((signed (point) (iv/ (iv (exact-dot (mapcar #'- point p) n)) (iv-length n))))
            (let* ((out (measure-run #'mc:point-plane-code 7 (list (measure-array (list x)) (measure-array (list (append p n)))) 1))
                   (gradient (doubles-of out 4 3)))
              (dolist (move moves)
                (agree "point-plane!" (signed x) (signed (moved x move)) gradient move 1)))))))
    (format t "MEASURE-MEANING-PASS comparisons=~D~%" count)))

;;; ---- Families --------------------------------------------------------------------------------

(defun measure-number (span) (coerce (* (- (basis-random 2001) 1000) 1/1000 span) 'double-float))

(defun measure-triple (span &optional flat)
  (list (measure-number span) (measure-number span) (if flat 0d0 (measure-number span))))

(defun measure-family (record flat)
  "Points, lines and planes of every size, and points a hair apart far from where they are measured from. With FLAT,
every third number given is zero, and every third number written is held to be zero too."
  (let ((sizes (list least-positive-double-float (expt 2d0 -1070) (expt 2d0 -1022) 1d-300 1d-150 1d-20 1d-3 1d0 7d0 1d10 1d150
                     1d300 (expt 2d0 1020)))
        (count 0))
    (flet ((flat-places (label out width places)
             (when flat
               (loop :for i :below (/ (length out) width)
                     :do (dolist (place places)
                           (let ((x (aref out (+ (* width i) place))))
                             (assert (or (/= x x) (zerop x)) () "~A: in the plane, the third number written at place ~D is ~S." label place x)))))))
      (let ((a '()) (b '()) (lines '()) (seconds '()))
        (dolist (size sizes)
          (dolist (reach sizes)
            (dotimes (n 2)
              (let ((origin (measure-triple size flat)))
                (push origin a)
                ;; A point at another size; then one a hair from the first, far from nothing.
                (push (if (zerop n) (measure-triple reach flat) (mapcar (lambda (x d) (+ x (* x 1d-9 d))) origin (measure-triple 1d0 flat))) b)
                (push (append (measure-triple size flat) (measure-triple reach flat)) lines)
                (push (append (measure-triple reach flat) (measure-triple size flat)) seconds)
                (incf count)))))
        (let ((a (measure-array a)) (b (measure-array b)) (lines (measure-array lines)) (seconds (measure-array seconds)))
          (flat-places "distance!" (distance-check "the family" a b record) 4 '(3))
          (flat-places "point-line!" (point-line-check "the family" b lines record) 7 '(3 6))
          (flat-places "point-plane!" (point-plane-check "the family" b lines record) 7 '(3 6))
          (flat-places "line-line!" (line-line-check "the family" lines seconds 0d0 record) 8 '(3 6))
          (flat-places "line-line!" (line-line-check "the family, with a tolerance" lines seconds 0.25d0 record) 8 '(3 6))))
      ;; Points near their lines and planes beside how far they are along them, and lines nearly parallel.
      (let ((points '()) (lines '()) (firsts '()) (seconds '()))
        (dolist (off (list 1d0 1d-3 1d-7 1d-12 1d-15 0d0))
          (dotimes (n 12)
            (let* ((direction (measure-triple 1d0 flat)) (base (measure-triple 10d0 flat)) (along (measure-number 100d0))
                   (across (measure-triple off flat)))
              (push (mapcar (lambda (p v c) (+ p (* along v) c)) base direction across) points)
              (push (append base direction) lines)
              (push (append base direction) firsts)
              (push (append (measure-triple 10d0 flat) (mapcar #'+ direction across)) seconds)
              (incf count))))
        (let ((points (measure-array points)) (lines (measure-array lines)) (firsts (measure-array firsts)) (seconds (measure-array seconds)))
          (flat-places "point-line!" (point-line-check "near a line" points lines record) 7 '(3 6))
          (flat-places "point-plane!" (point-plane-check "near a plane" points lines record) 7 '(3 6))
          (flat-places "line-line!" (line-line-check "nearly parallel" firsts seconds 0d0 record) 8 '(3 6))
          (flat-places "line-line!" (line-line-check "nearly parallel, with a tolerance" firsts seconds 1d-6 record) 8 '(3 6)))))
    count))

;;; ---- Refusals --------------------------------------------------------------------------------

(defun measure-refusal-tests ()
  (let ((points (doubles 1d0 2d0 3d0 4d0 5d0 6d0)) (others (doubles 0d0 0d0 1d0 2d0 2d0 2d0))
        (lines (doubles 0d0 0d0 0d0 1d0 0d0 0d0 1d0 1d0 1d0 0d0 1d0 0d0))
        (more (doubles 0d0 0d0 1d0 0d0 1d0 0d0 5d0 5d0 5d0 0d0 0d0 1d0)))
    (flet ((refused (code what call out-size reports-size &rest inputs)
             (let* ((out (basis-sentinel out-size)) (reports (rotation-reports reports-size))
                    (found (apply call (append inputs (list out reports)))))
               (assert (= found code) () "~A: wanted status ~D and got ~D." what code found)
               (assert (and (basis-untouched-p out) (every (lambda (x) (= x 99)) reports)) ()
                       "~A: refused, and something was written." what)))
           (two (parallel) (lambda (a b out reports) (mc:line-line-code a b parallel out reports))))
      (refused 1 "distance!, a point that is not whole" #'mc:distance-code 8 2 (doubles 1d0 2d0 3d0 4d0 5d0) others)
      (refused 1 "distance!, a second point too few" #'mc:distance-code 8 2 points (doubles 0d0 0d0 1d0))
      (refused 1 "distance!, an output too short" #'mc:distance-code 7 2 points others)
      (refused 1 "distance!, an output too long" #'mc:distance-code 9 2 points others)
      (refused 1 "distance!, a second point too many" #'mc:distance-code 8 2 points (doubles 0d0 0d0 1d0 2d0 2d0 2d0 3d0 3d0 3d0))
      (refused 1 "distance!, an output of three a pair" #'mc:distance-code 6 2 points others)
      (refused 1 "distance!, reports too many" #'mc:distance-code 8 3 points others)
      (refused 1 "point-line!, a line that is not whole" #'mc:point-line-code 14 2 points (subseq lines 0 11))
      (refused 1 "point-line!, a line too many" #'mc:point-line-code 7 1 (subseq points 0 3) lines)
      (refused 1 "point-line!, an output too long" #'mc:point-line-code 15 2 points lines)
      (refused 1 "point-line!, reports too few" #'mc:point-line-code 14 1 points lines)
      (refused 1 "point-plane!, a plane too few" #'mc:point-plane-code 14 2 points (subseq lines 0 6))
      (refused 1 "point-plane!, a plane too many" #'mc:point-plane-code 7 1 (subseq points 0 3) lines)
      (refused 1 "point-plane!, an output too short" #'mc:point-plane-code 13 2 points lines)
      (refused 1 "point-plane!, reports too many" #'mc:point-plane-code 14 3 points lines)
      (refused 1 "line-line!, a line that is not whole" (two 0d0) 16 2 (subseq lines 0 11) more)
      (refused 1 "line-line!, a second line too few" (two 0d0) 16 2 lines (subseq more 0 6))
      (refused 1 "line-line!, a second line too many" (two 0d0) 8 1 (subseq lines 0 6) more)
      (refused 1 "line-line!, an output too long" (two 0d0) 17 2 lines more)
      (refused 1 "line-line!, reports too few" (two 0d0) 16 1 lines more)
      (dolist (bad (list sb-ext:double-float-positive-infinity sb-ext:double-float-negative-infinity
                         (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
        (let ((bad-points (doubles 1d0 2d0 3d0 4d0 bad 6d0)) (bad-lines (copy-seq lines)))
          (setf (aref bad-lines 10) bad)
          (refused 2 "distance!, a first point that is not finite" #'mc:distance-code 8 2 bad-points others)
          (refused 2 "distance!, a second point that is not finite" #'mc:distance-code 8 2 points bad-points)
          (refused 2 "point-line!, a point that is not finite" #'mc:point-line-code 14 2 bad-points lines)
          (refused 2 "point-line!, a line that is not finite" #'mc:point-line-code 14 2 points bad-lines)
          (refused 2 "point-plane!, a point that is not finite" #'mc:point-plane-code 14 2 bad-points lines)
          (refused 2 "point-plane!, a plane that is not finite" #'mc:point-plane-code 14 2 points bad-lines)
          (refused 2 "line-line!, a first line that is not finite" (two 0d0) 16 2 bad-lines more)
          (refused 2 "line-line!, a second line that is not finite" (two 0d0) 16 2 lines bad-lines)
          ;; A tolerance that is no tolerance: said after a size and after a number of an array.
          (refused 3 "line-line!, a tolerance that is not finite" (two bad) 16 2 lines more)
          (refused 2 "line-line!, a line and a tolerance that are not finite" (two bad) 16 2 bad-lines more)
          (refused 1 "line-line!, a wrong size and a tolerance that is not finite" (two bad) 15 2 lines more)))
      (refused 3 "line-line!, a tolerance below nothing" (two -1d-300) 16 2 lines more)
      (refused 3 "line-line!, a tolerance of minus one" (two -1d0) 16 2 lines more))
    ;; A tolerance of nothing of either sign, and one above any sine, are tolerances.
    (assert (= 0 (mc:line-line-code lines more -0d0 (basis-sentinel 16) (rotation-reports 2))))
    (let ((reports (rotation-reports 2)))
      (assert (= 0 (mc:line-line-code lines more 7d0 (basis-sentinel 16) reports)))
      (assert (equalp reports (indices 4 4))))
    ;; Nothing asked is a call with nothing to do.
    (assert (= 0 (mc:distance-code (doubles) (doubles) (doubles) (indices))))
    (assert (= 0 (mc:point-line-code (doubles) (doubles) (doubles) (indices))))
    (assert (= 0 (mc:point-plane-code (doubles) (doubles) (doubles) (indices))))
    (assert (= 0 (mc:line-line-code (doubles) (doubles) 0d0 (doubles) (indices))))
    ;; The inputs are read and not written; a set of points measured from itself is nothing from itself, and a
    ;; set of lines from itself.
    (let ((kept (copy-seq points)) (kept-lines (copy-seq lines)))
      (let ((out (basis-sentinel 8)) (reports (rotation-reports 2)))
        (assert (= 0 (mc:distance-code points points out reports)))
        (assert (and (equalp reports (indices 3 3)) (= 0d0 (aref out 0)) (= 0d0 (aref out 4)))))
      (let ((out (basis-sentinel 16)) (reports (rotation-reports 2)))
        (assert (= 0 (mc:line-line-code lines lines 0d0 out reports)))
        (assert (and (equalp reports (indices 4 4)) (= 0d0 (aref out 0)) (= 0d0 (aref out 8)))))
      (measure-run #'mc:point-line-code 7 (list points lines) 2)
      (measure-run #'mc:point-plane-code 7 (list points lines) 2)
      (assert (and (same-bits-p kept points) (same-bits-p kept-lines lines))))
    (format t "MEASURE-REFUSALS-PASS~%")))

(defun measure-batch-tests ()
  (let* ((points (doubles 1d0 2d0 3d0 0d0 0d0 0d0 4d0 -1d0 2d0 1d0 1d0 1d0)) (others (doubles 0d0 0d0 0d0 0d0 0d0 0d0 1d0 1d0 1d0 5d0 1d0 1d0))
         (lines (doubles 0d0 0d0 0d0 1d0 1d0 0d0 0d0 0d0 0d0 0d0 0d0 0d0 1d0 1d0 1d0 0d0 2d0 -3d0 1d0 1d0 1d0 2d0 0d0 0d0))
         (more (doubles 0d0 0d0 1d0 0d0 1d0 0d0 5d0 5d0 5d0 0d0 0d0 1d0 2d0 0d0 0d0 0d0 4d0 -6d0 0d0 7d0 0d0 1d0 0d0 0d0)) (count 4))
    (flet ((each (name whole whole-reports width run)
             (dotimes (i count)
               (multiple-value-bind (one report) (funcall run i)
                 (assert (and (same-bits-p one (subseq whole (* width i) (* width (1+ i)))) (= (aref report 0) (aref whole-reports i))) ()
                         "~A: number ~D of the batch differs from its own call." name i))))
           (part (array width i) (subseq array (* width i) (* width (1+ i))))
           (two (a b out reports) (mc:line-line-code a b 0d0 out reports)))
      (multiple-value-bind (whole reports) (measure-run #'mc:distance-code 4 (list points others) count)
        (assert (equalp reports (indices 0 3 0 0)))
        (each "distance!" whole reports 4 (lambda (i) (measure-run #'mc:distance-code 4 (list (part points 3 i) (part others 3 i)) 1))))
      (multiple-value-bind (whole reports) (measure-run #'mc:point-line-code 7 (list points lines) count)
        (assert (equalp reports (indices 0 2 0 3)))
        (each "point-line!" whole reports 7 (lambda (i) (measure-run #'mc:point-line-code 7 (list (part points 3 i) (part lines 6 i)) 1))))
      (multiple-value-bind (whole reports) (measure-run #'mc:point-plane-code 7 (list points lines) count)
        (assert (equalp reports (indices 0 2 0 0)))
        (each "point-plane!" whole reports 7 (lambda (i) (measure-run #'mc:point-plane-code 7 (list (part points 3 i) (part lines 6 i)) 1))))
      (multiple-value-bind (whole reports) (measure-run #'two 8 (list lines more) count)
        (assert (equalp reports (indices 0 2 4 4)))
        (each "line-line!" whole reports 8 (lambda (i) (measure-run #'two 8 (list (part lines 6 i) (part more 6 i)) 1)))))
    (let* ((tally (indices 0)) (four (basis-sentinel 16)) (seven (basis-sentinel 28)) (eight (basis-sentinel 32)) (reports (rotation-reports 4))
           (bytes (list (bytes-a-call (lambda (rounds) (mc:distance-loop points others four reports tally rounds)) 20000)
                        (bytes-a-call (lambda (rounds) (mc:point-line-loop points lines seven reports tally rounds)) 20000)
                        (bytes-a-call (lambda (rounds) (mc:point-plane-loop points lines seven reports tally rounds)) 20000)
                        (bytes-a-call (lambda (rounds) (mc:line-line-loop lines more 0d0 eight reports tally rounds)) 20000))))
      (assert (every #'zerop bytes) () "The four calls allocate ~S bytes a call of 4." bytes)
      (assert (= 0 (aref tally 0)))
      (format t "MEASURE-BATCH-PASS allocation: ~{~D~^, ~} bytes a call of 4~%" bytes))))

(defun run-measure-tests ()
  (let ((record (make-measure-record)))
    (measure-known-tests record)
    (measure-meaning-tests)
    (measure-refusal-tests)
    (let ((count (measure-family record nil)))
      (format t "MEASURE-FAMILY-PASS problems=~D~%" count))
    (let ((count (measure-family record t)))
      (format t "MEASURE-PLANE-PASS problems=~D~%" count))
    (assert (and (plusp (measure-record-answers record)) (plusp (measure-record-not-held record))
                 (plusp (measure-record-no-direction record)) (plusp (measure-record-no-gradient record))
                 (plusp (measure-record-parallel record)))
            () "A kind of answer was never reached: ~S answers, ~S not held, ~S no direction, ~S no gradient, ~S parallel."
            (measure-record-answers record) (measure-record-not-held record) (measure-record-no-direction record)
            (measure-record-no-gradient record) (measure-record-parallel record))
    (format t "MEASURE-PASS answers=~D not-held=~D no-direction=~D no-gradient=~D parallel=~D~%"
            (measure-record-answers record) (measure-record-not-held record) (measure-record-no-direction record)
            (measure-record-no-gradient record) (measure-record-parallel record))
    (let ((kinds (sort (loop :for kind :being :the :hash-keys :of (measure-record-ratios record) :collect kind) #'string<)))
      (dolist (kind kinds)
        (format t "MEASURE-BOUND ~A: worst-error=~,3F of its bound~%" kind (float (gethash kind (measure-record-ratios record)) 1d0)))))
  (measure-batch-tests))
