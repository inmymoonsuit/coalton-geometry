;;;; The shape of a plane curve at a clamped end, against docs/spline-curve.md: the direction in which it leaves the
;;;; end and its signed curvature there, with their derivatives in the three control points at the end. Each number is
;;;; held to its formula in rational intervals; the formula of the curvature is held to the curve's own first and
;;;; second derivatives at the end, which evaluate! gives; and the formulas of the derivatives are held, in exact
;;;; arithmetic, to the quantities they are the derivatives of.

(in-package #:coalton-geometry/tests)

(defun end-points (degree count controls end)
  "The three control points from the end, each a list of two, the third NIL for a curve of degree one."
  (flet ((point (k)
           (let ((index (if (= end 0) k (- count 1 k))))
             (list (elt controls (* 2 index)) (elt controls (1+ (* 2 index)))))))
    (list (point 0) (point 1) (if (= degree 1) nil (point 2)))))

(defun exact-end-weight (degree knots end)
  "((p - 1) / p) (d1 / d2) for rational knots clamped at the end."
  (let* ((p degree) (last (1- (length knots))))
    (if (= p 1)
        0
        (* (/ (- p 1) p)
           (if (= end 0)
               (/ (- (elt knots (+ p 1)) (elt knots p)) (- (elt knots (+ p 2)) (elt knots p)))
               (/ (- (elt knots (- last p)) (elt knots (- last p 1))) (- (elt knots (- last p)) (elt knots (- last p 2)))))))))

(defun exact-end-shape (weight points)
  "For three rational control points from the end and the weight of the curvature, as intervals: the seventeen numbers
end-shape! writes; and the length of the first leg, and of the second."
  (destructuring-bind ((x0 y0) (x1 y1) third) points
    (let* ((l1x (- x1 x0)) (l1y (- y1 y0))
           (l2x (if third (- (first third) x1) 0)) (l2y (if third (- (second third) y1) 0))
           (length (iv-sqrt (iv (+ (* l1x l1x) (* l1y l1y))))) (second-length (iv-sqrt (iv (+ (* l2x l2x) (* l2y l2y)))))
           (wx (iv/ (iv l1x) length)) (wy (iv/ (iv l1y) length))
           (ax (iv/ (iv-neg wy) length)) (ay (iv/ wx length))
           (cross (- (* l1x l2y) (* l1y l2x)))
           (cube (iv* length (iv* length length))) (square (iv* length length))
           (c (iv weight))
           (curvature (iv/ (iv* c (iv cross)) cube))
           (fifth (iv* cube square))
           (end-x (iv* c (iv+ (iv/ (iv (- l2y)) cube) (iv/ (iv (* 3 cross l1x)) fifth))))
           (end-y (iv* c (iv+ (iv/ (iv l2x) cube) (iv/ (iv (* 3 cross l1y)) fifth))))
           (third-x (iv* c (iv/ (iv (- l1y)) cube))) (third-y (iv* c (iv/ (iv l1x) cube))))
      (values (list wx wy curvature
                    (iv* wy ax) (iv-neg (iv* wx ax)) (iv* wy ay) (iv-neg (iv* wx ay))
                    (iv-neg (iv* wy ax)) (iv* wx ax) (iv-neg (iv* wy ay)) (iv* wx ay)
                    end-x end-y (iv-neg (iv+ end-x third-x)) (iv-neg (iv+ end-y third-y)) third-x third-y)
              length second-length))))

(defun end-formula-tests ()
  "The formulas of the derivatives against what they are the derivatives of, in exact arithmetic: each coordinate of
the three control points is moved by 2^-40 each way, and the direction and the curvature move by their derivatives
times that, to the second order."
  (let ((step (expt 2 -40)) (moved 0))
    (dolist (points '(((0 0) (1 0) (2 1)) ((3 -2) (1/2 5) (-4 1)) ((1 1) (1 4) (1 9)) ((0 0) (1/100 3) (7 7))))
      (dolist (weight '(1/2 2/9 1))
        (let ((exact (exact-end-shape weight points)))
          (dotimes (which 3)
            (dotimes (axis 2)
              (flet ((at (sign)
                       (let ((other (mapcar #'copy-list points)))
                         (incf (nth axis (nth which other)) (* sign step))
                         (exact-end-shape weight other)))
                     (near (what found formula)
                       (assert (<= (abs (- found formula)) (+ (* (expt 10 -9) (abs formula)) (expt 10 -12))) ()
                               "Control points ~S, point ~D, axis ~D, ~A: it moves by ~F a unit, and the formula gives ~F."
                               points which axis what (float found 1d0) (float formula 1d0))
                       (incf moved)))
                (let ((up (at 1)) (down (at -1)))
                  (flet ((slope (place) (/ (- (iv-middle (nth place up)) (iv-middle (nth place down))) (* 2 step))))
                    ;; The direction does not move with the third point: its derivatives there are not written.
                    (near "the direction's first number" (slope 0)
                          (if (< which 2) (iv-middle (nth (+ 3 (* 4 which) (* 2 axis)) exact)) 0))
                    (near "the direction's second number" (slope 1)
                          (if (< which 2) (iv-middle (nth (+ 4 (* 4 which) (* 2 axis)) exact)) 0))
                    (near "the curvature" (slope 2) (iv-middle (nth (+ 11 (* 2 which) axis) exact)))))))))))
    (assert (= moved (* 4 3 3 2 3)))
    moved))

(defstruct end-record (ends 0) (given 0) (no-direction 0) (not-held 0) (ratio 0) (against-the-curve 0))

(defun end-run (handle controls ends)
  (let* ((count (length ends)) (out (basis-sentinel (* 17 count)))
         (reports (make-array count :element-type '(unsigned-byte 62) :initial-element 99))
         (code (cc:end-code handle controls ends out reports)))
    (assert (= 0 code) () "end-shape! was refused with ~D." code)
    (values out reports)))

(defun end-check (label degree knots controls record)
  "Both ends of one curve: each number given held to its exact value within the bound the contract gives for it."
  (let* ((handle (basis:make-basis degree knots 2)) (count (/ (length controls) 2)) (tiny (expt 2 -1060))
         (rational-knots (map 'list #'rational knots)) (rational-controls (map 'list #'rational controls)))
    (multiple-value-bind (out reports) (end-run handle controls (indices 0 1))
      (dotimes (end 2)
        (incf (end-record-ends record))
        (let ((points (end-points degree count rational-controls end)) (report (aref reports end)) (base (* 17 end)))
          (cond
            ((= report curve:end-given)
             (incf (end-record-given record))
             (let ((weight (exact-end-weight degree rational-knots end)))
               (multiple-value-bind (exact length second-length) (exact-end-shape weight points)
                 (let* ((l (car length)) (l2 (cdr second-length))
                        (bounds (append (list (expt 2 -48) (expt 2 -48) (+ tiny (/ (* (expt 2 -47) weight l2) (* l l))))
                                        (make-list 8 :initial-element (+ tiny (/ (expt 2 -48) l)))
                                        (make-list 4 :initial-element (+ tiny (/ (* (expt 2 -46) weight (+ (/ l2 l) 1)) (* l l))))
                                        (make-list 2 :initial-element (+ tiny (/ (* (expt 2 -47) weight) (* l l)))))))
                   (loop :for interval :in exact :for bound :in bounds :for j :from 0
                         :do (let* ((computed (aref out (+ base j))) (off (shape-off computed interval)))
                               (assert (basis-finite-p computed))
                               (assert (<= off bound) ()
                                       "~A, end ~D, number ~D: ~S is off its exact value ~E by ~E, and its bound is ~E." label end
                                       j computed (float (iv-middle interval) 1d0) (float off 1d0) (float bound 1d0))
                               (when (plusp bound)
                                 (setf (end-record-ratio record) (max (end-record-ratio record) (/ off bound))))))))))
            (t
             (assert (every #'sb-ext:float-nan-p (subseq out base (+ base 17))) ()
                     "~A, end ~D: report ~D, and a number was written." label end report)
             (cond ((= report curve:end-no-direction)
                    (incf (end-record-no-direction record))
                    (assert (equal (first points) (second points)) () "~A, end ~D: no direction, and the first leg is not nothing."
                            label end))
                   (t (assert (= report curve:end-not-held))
                      (incf (end-record-not-held record))))))))
      (values out reports handle))))

(defun end-against-the-curve (label degree knots controls record)
  "The direction and the curvature against the curve's own first and second derivatives at each end, which evaluate!
gives: the direction is the first derivative's, turned about at the last end, where the curve is traversed the other
way and its curvature has the other sign. Those derivatives are sums over the control points, good to a part in
10^16 of the largest coordinate; so only an end whose first leg is more than a hundredth of that is compared."
  (multiple-value-bind (out reports handle) (end-check label degree knots controls record)
    (let ((rows (basis-sentinel (* 3 (1+ degree)))) (curve-out (basis-sentinel 6)))
      (dotimes (end 2)
        (when (and (= (aref reports end) curve:end-given)
                   (let ((leg (if (= end 0)
                                  (max (abs (- (aref controls 2) (aref controls 0))) (abs (- (aref controls 3) (aref controls 1))))
                                  (let ((n (length controls)))
                                    (max (abs (- (aref controls (- n 4)) (aref controls (- n 2))))
                                         (abs (- (aref controls (- n 3)) (aref controls (- n 1)))))))))
                     (> (* 100 leg) (reduce #'max controls :key #'abs))))
          (let ((parameter (if (= end 0) (basis:domain-start handle) (basis:domain-end handle))) (way (if (= end 0) 1d0 -1d0)))
            (assert (= 0 (cc:evaluate-code handle controls 2 parameter 2 rows curve-out)))
            (let* ((dx (aref curve-out 2)) (dy (aref curve-out 3)) (ex (aref curve-out 4)) (ey (aref curve-out 5))
                   (speed (sqrt (+ (* dx dx) (* dy dy))))
                   (curvature (* way (/ (- (* dx ey) (* dy ex)) (expt speed 3))))
                   (base (* 17 end)))
              (incf (end-record-against-the-curve record))
              (assert (and (<= (abs (- (aref out base) (* way (/ dx speed)))) 1d-12)
                           (<= (abs (- (aref out (1+ base)) (* way (/ dy speed)))) 1d-12)
                           (<= (abs (- (aref out (+ base 2)) curvature)) (* 1d-7 (max 1d-3 (abs curvature)))))
                      () "~A, end ~D: direction (~S, ~S) and curvature ~S, and the curve's derivatives give (~S, ~S) and ~S."
                      label end (aref out base) (aref out (1+ base)) (aref out (+ base 2)) (* way (/ dx speed))
                      (* way (/ dy speed)) curvature))))))
    (values out reports)))

(defun end-known-tests (record)
  (flet ((near (found wanted) (<= (abs (- found wanted)) (* 1d-15 (max 1d0 (abs wanted))))))
    ;; A quadratic of one span with control points (0, 0), (1, 0), (1, 1): it leaves the first along x, and its
    ;; curvature there is (1 / 2) (L1 x L2) / |L1|^3 = 1 / 2, to the left. From the last end it leaves along -y, with
    ;; the curve to its right.
    (multiple-value-bind (out reports)
        (end-against-the-curve "a quarter turn" 2 (doubles 0d0 0d0 0d0 1d0 1d0 1d0) (doubles 0d0 0d0 1d0 0d0 1d0 1d0) record)
      (assert (and (every #'zerop reports)
                   (near (aref out 0) 1d0) (near (aref out 1) 0d0) (near (aref out 2) 0.5d0)
                   (near (aref out 17) 0d0) (near (aref out 18) -1d0) (near (aref out 19) -0.5d0))
              () "A quarter turn: ~S." out))
    ;; A curve of degree one: its legs, with no curvature, and two control points are enough.
    (multiple-value-bind (out reports)
        (end-against-the-curve "one leg" 1 (doubles 0d0 0d0 1d0 1d0) (doubles 1d0 2d0 4d0 6d0) record)
      (assert (and (every #'zerop reports) (near (aref out 0) 0.6d0) (near (aref out 1) 0.8d0) (= 0d0 (aref out 2))
                   (near (aref out 17) -0.6d0) (every #'zerop (subseq out 11 17)))
              () "One leg: ~S." out))
    ;; Three control points in a line: no curvature, and it turns as the third leaves the line.
    (multiple-value-bind (out reports)
        (end-against-the-curve "a straight end" 3 (doubles 0d0 0d0 0d0 0d0 1d0 1d0 1d0 1d0)
                               (doubles 0d0 0d0 2d0 0d0 5d0 0d0 6d0 3d0) record)
      (assert (and (every #'zerop reports) (= 0d0 (aref out 2)) (near (aref out 15) 0d0) (near (aref out 16) (/ 2d0 3d0 4d0)))
              () "A straight end: ~S." out)))
  ;; The first two control points one point: no direction at that end, and the other end has its own.
  (multiple-value-bind (out reports)
      (end-check "a first leg of no length" 2 (doubles 0d0 0d0 0d0 1d0 1d0 1d0) (doubles 3d0 4d0 3d0 4d0 1d0 1d0) record)
    (declare (ignore out))
    (assert (and (= (aref reports 0) curve:end-no-direction) (= (aref reports 1) curve:end-given))))
  ;; Control points at opposite ends of the format, and a curvature too large to hold.
  (multiple-value-bind (out reports)
      (end-check "a leg too long" 2 (doubles 0d0 0d0 0d0 1d0 1d0 1d0) (doubles 1.5d308 0d0 -1.5d308 0d0 0d0 1d0) record)
    (declare (ignore out))
    (assert (= (aref reports 0) curve:end-not-held)))
  (multiple-value-bind (out reports)
      (end-check "a first leg too short for its curvature" 2 (doubles 0d0 0d0 0d0 1d0 1d0 1d0)
                 (doubles 0d0 0d0 1d-200 0d0 0d0 1d0) record)
    (declare (ignore out))
    (assert (= (aref reports 0) curve:end-not-held)))
  ;; Where a number on the way is too small to be a normal one and the answer is not. A second leg 2^-1050 of the
  ;; first: the turn over the first leg's length is too small, and the curvature, that times the weight over the
  ;; length, is an ordinary number. Legs of the smallest numbers there are, whose length is no double.
  (let ((u least-positive-double-float))
    (multiple-value-bind (out reports)
        (end-check "a second leg far shorter than the first" 2 (doubles 0d0 0d0 0d0 1d0 2d0 2d0 2d0)
                   (doubles 0d0 0d0 (* 3 (expt 2d0 -32)) 0d0 (* 3 (expt 2d0 -32)) (* 12346 u) 1d0 1d0) record)
      (declare (ignore out))
      (assert (= (aref reports 0) curve:end-given)))
    (end-check "a steep weight and a short second leg" 3 (doubles 0d0 0d0 0d0 0d0 (expt 2d0 -30) 1d0 1d0 1d0 1d0)
               (doubles 0d0 0d0 (expt 2d0 -20) 0d0 (expt 2d0 -20) (* 977 u) 1d0 1d0 2d0 3d0) record)
    (end-check "legs of the smallest numbers" 2 (doubles 0d0 0d0 0d0 1d0 1d0 1d0) (doubles 0d0 0d0 u u (* 5 u) (* -3 u)) record)
    (end-check "a first leg of the smallest numbers" 2 (doubles 0d0 0d0 0d0 1d0 1d0 1d0)
               (doubles 0d0 0d0 (* 3 u) (* 7 u) 1d-300 2d-300) record)
    (end-check "legs of 10^-300" 3 (doubles 0d0 0d0 0d0 0d0 1d0 1d0 1d0 1d0)
               (doubles 0d0 0d0 1d-300 2d-300 5d-300 -1d-300 1d-300 1d-300) record)
    (end-check "controls at 2^521" 2 (doubles 0d0 0d0 0d0 1d0 1d0 1d0)
               (doubles 0d0 0d0 (expt 2d0 521) (expt 2d0 520) (expt 2d0 519) (- (expt 2d0 521))) record))
  (format t "SPLINE-END-KNOWN-PASS~%"))

(defun end-family (record)
  (let ((curves 0))
    (flet ((number (span) (coerce (* (- (basis-random 2001) 1000) 1/1000 span) 'double-float)))
      (dolist (case (list (list 1 (doubles 0d0 0d0 0.5d0 2d0 2d0))
                          (list 2 (doubles 0d0 0d0 0d0 1d0 1d0 1d0))
                          (list 2 (doubles -3d0 -3d0 -3d0 -1d0 0.5d0 4d0 4d0 4d0))
                          (list 3 (doubles 0d0 0d0 0d0 0d0 1d0 1d0 1d0 1d0))
                          (list 3 (doubles 0d0 0d0 0d0 0d0 0.25d0 0.5d0 0.5d0 3d0 7d0 7d0 7d0 7d0))
                          (list 3 (doubles 1d0 1d0 1d0 1d0 1.0000001d0 2d0 1d3 1d3 1d3 1d3))
                          (list 5 (doubles 0d0 0d0 0d0 0d0 0d0 0d0 1d0 2d0 2d0 2d0 2d0 2d0 2d0))))
        (destructuring-bind (degree knots) case
          (dolist (span '(1d0 1d-3 1d60))
            (dotimes (again 3)
              (let* ((count (- (length knots) degree 1))
                     (controls (make-array (* 2 count) :element-type 'double-float)))
                (dotimes (k (* 2 count))
                  (setf (aref controls k) (+ (number span) (if (= again 2) (* 1d4 span) 0d0))))
                (incf curves)
                (end-against-the-curve (format nil "degree ~D on ~S, span ~S" degree knots span) degree knots controls
                                       record)))))))
    curves))

(defun end-refusal-tests ()
  (let* ((knots (doubles 0d0 0d0 0d0 0d0 1d0 2d0 3d0 3d0 3d0 3d0)) (handle (basis:make-basis 3 knots 2))
         (controls (doubles 0d0 0d0 1d0 2d0 3d0 1d0 4d0 4d0 6d0 0d0 7d0 3d0)))
    (flet ((refused (code what &key (handle handle) (controls controls) (ends (indices 0 1)) (sizes '(34 2)))
             (let* ((out (basis-sentinel (first sizes)))
                    (reports (make-array (second sizes) :element-type '(unsigned-byte 62) :initial-element 99))
                    (found (cc:end-code handle controls ends out reports)))
               (assert (= found code) () "~A: wanted status ~D and got ~D." what code found)
               (assert (and (basis-untouched-p out) (every (lambda (x) (= x 99)) reports)) ()
                       "~A: refused, and something was written." what))))
      (refused 1 "a control point too few" :controls (subseq controls 0 10))
      (refused 1 "a number too many among the control points" :controls (concatenate '(simple-array double-float (*)) controls (doubles 0d0)))
      (refused 1 "an output too short" :sizes '(33 2))
      (refused 1 "an output too long" :sizes '(35 2))
      (refused 1 "reports too few" :sizes '(34 1))
      (refused 1 "reports too many" :sizes '(34 3))
      (refused 2 "an end that is neither" :ends (indices 0 2))
      (let ((open (basis:make-basis 3 (doubles 0d0 0d0 0d0 1d0 2d0 3d0 4d0 4d0 4d0 4d0) 2))
            (free (basis:make-basis 3 (doubles 0d0 0d0 0d0 0d0 1d0 2d0 3d0 3d0 3d0 4d0) 2)))
        (refused 3 "a first end that is not clamped" :handle open)
        (refused 3 "a last end that is not clamped" :handle free)
        ;; The other end of each is clamped, and has its numbers.
        (assert (= 0 (cc:end-code open controls (indices 1) (basis-sentinel 17) (indices 9))))
        (assert (= 0 (cc:end-code free controls (indices 0) (basis-sentinel 17) (indices 9)))))
      (dolist (bad (list sb-ext:double-float-positive-infinity
                         (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
        (dolist (place '(0 3 5 6 9 11))
          (let ((spoiled (copy-seq controls)))
            (setf (aref spoiled place) bad)
            (refused 4 "a control point at an end that is not finite" :controls spoiled)))
        ;; A control point that neither end uses: there is none on six control points, each end using three.
        (let ((spoiled (copy-seq controls)))
          (setf (aref spoiled 7) bad)
          (refused 4 "a control point of the last end that is not finite" :controls spoiled :ends (indices 1) :sizes '(17 1))
          (assert (= 0 (cc:end-code handle spoiled (indices 0) (basis-sentinel 17) (indices 9)))))))
    ;; No end at all is a call with nothing to do.
    (assert (= 0 (cc:end-code handle controls (indices) (doubles) (indices))))
    ;; The numbers of two ends are thirty-four, as many as seventeen control points have; and those of one end are
    ;; seventeen, as many as the knots of thirteen cubic control points. Neither is written over them, nor the reports
    ;; over the ends.
    (let* ((long-knots (doubles 0d0 0d0 0d0 0d0 1d0 2d0 3d0 4d0 5d0 6d0 7d0 8d0 9d0 10d0 11d0 12d0 13d0 14d0 14d0 14d0 14d0))
           (long (basis:make-basis 3 long-knots 2)) (many (make-array 34 :element-type 'double-float :initial-element 1d0))
           (kept (copy-seq many)))
      (dotimes (k 34) (setf (aref many k) (coerce (* k (if (oddp k) 0.5d0 1.25d0)) 'double-float) (aref kept k) (aref many k)))
      (assert (= 108 (cc:end-code long many (indices 0 1) many (indices 9 9))))
      (assert (same-bits-p many kept)))
    (let* ((thirteen (basis:make-basis 3 (doubles 0d0 0d0 0d0 0d0 1d0 2d0 3d0 4d0 5d0 6d0 7d0 8d0 9d0 10d0 10d0 10d0 10d0) 2))
           (own (basis:knots thirteen)) (kept (copy-seq own)))
      (assert (= 108 (cc:end-code thirteen (make-array 26 :element-type 'double-float :initial-element 1d0) (indices 0) own
                                  (indices 9))))
      (assert (same-bits-p own kept)))
    (let ((both (indices 0 1)))
      (assert (= 108 (cc:end-code handle controls both (basis-sentinel 34) both)))
      (assert (equalp both (indices 0 1))))
    (format t "SPLINE-END-REFUSALS-PASS~%")))

(defun end-batch-tests ()
  (let* ((handle (basis:make-basis 3 (doubles 0d0 0d0 0d0 0d0 1d0 2d0 3d0 3d0 3d0 3d0) 2))
         (controls (doubles 0d0 0d0 1d0 2d0 3d0 1d0 4d0 4d0 6d0 0d0 7d0 3d0)) (ends (indices 1 0 1)))
    (multiple-value-bind (out reports) (end-run handle controls ends)
      (assert (every #'zerop reports))
      (dotimes (i 3)
        (multiple-value-bind (one one-report) (end-run handle controls (indices (aref ends i)))
          (assert (and (same-bits-p one (subseq out (* 17 i) (* 17 (1+ i)))) (= (aref one-report 0) (aref reports i)))
                  () "End ~D of the batch differs from its own call." i)))
      (let* ((tally (indices 0))
             (bytes (bytes-a-call (lambda (rounds) (cc:end-loop handle controls ends out reports tally rounds)) 20000)))
        (assert (= 0 bytes) () "end-shape! allocates ~D bytes a call of 3 ends." bytes)
        (assert (= 0 (aref tally 0)))
        (format t "SPLINE-END-BATCH-PASS allocation: ~D bytes a call of 3 ends~%" bytes)))))

(defun run-spline-end-tests ()
  (let ((record (make-end-record)) (moved (end-formula-tests)))
    (end-known-tests record)
    (end-refusal-tests)
    (let ((curves (end-family record)))
      (assert (and (plusp (end-record-given record)) (plusp (end-record-no-direction record)) (plusp (end-record-not-held record))
                   (plusp (end-record-against-the-curve record)))
              () "A kind of answer was never reached: ~S." record)
      (format t "SPLINE-END-PASS curves=~D ends=~D given=~D no-direction=~D not-held=~D against-the-curve=~D formulas-moved=~D~%"
              curves (end-record-ends record) (end-record-given record) (end-record-no-direction record)
              (end-record-not-held record) (end-record-against-the-curve record) moved)
      (format t "SPLINE-END-BOUND worst-error=~,3F of its bound~%" (float (end-record-ratio record) 1d0))))
  (end-batch-tests))
