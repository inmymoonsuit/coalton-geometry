;;;; The feet of a point on an ellipse against docs/conic-ellipse.md. The reference shares nothing with the module:
;;;; it counts the feet exactly, as the real roots of a quartic in the tangent of half the angle, by a Sturm chain in
;;;; rationals; and it holds each foot returned by the sign of the foot equation at the two ends of the enclosure
;;;; returned for it, evaluated in rational intervals with sines and cosines summed from their series.

(in-package #:coalton-geometry/tests)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (sb-ext:add-package-local-nickname "ELLIPSE" "COALTON-GEOMETRY/CONIC/ELLIPSE")
  (sb-ext:add-package-local-nickname "EC" "COALTON-GEOMETRY/TESTS/CONIC-ELLIPSE-CALLERS"))

;;; ---- Intervals of rationals, and the sine and cosine of a rational ---------------------------

(defun iv (low &optional (high low)) (cons low high))
(defun iv+ (a b) (cons (+ (car a) (car b)) (+ (cdr a) (cdr b))))
(defun iv- (a b) (cons (- (car a) (cdr b)) (- (cdr a) (car b))))
(defun iv* (a b)
  (let ((products (list (* (car a) (car b)) (* (car a) (cdr b)) (* (cdr a) (car b)) (* (cdr a) (cdr b)))))
    (cons (reduce #'min products) (reduce #'max products))))
(defun iv-sign (a)
  "1 or -1 where the whole interval is on that side of zero, and 0 where it is not."
  (cond ((plusp (car a)) 1) ((minusp (cdr a)) -1) (t 0)))

(defun exact-sine-cosine (x)
  "Intervals of rationals that hold the sine and the cosine of the rational X, each narrower than 2^-150. The series
is summed while its terms matter, and what is left is below the term after the last, since by then they fall by more
than half at each step."
  ;; Below 2^-60 a width of 2^-150 of one is nothing beside the sine itself, so there the sine is enclosed
  ;; relatively, by two terms of its series and the third: it lies between x - x^3 / 6 and that plus x^5 / 120,
  ;; and the cosine between 1 - x^2 / 2 and that plus x^4 / 24.
  (when (< (abs x) (expt 2 -60))
    (return-from exact-sine-cosine
      (let* ((square (* x x)) (two-terms (* x (- 1 (/ square 6)))) (three (+ two-terms (/ (* x square square) 120)))
             (cosine (- 1 (/ square 2))))
        (values (iv (min two-terms three) (max two-terms three)) (iv cosine (+ cosine (/ (* square square) 24)))))))
  (let ((sine 0) (cosine 0) (term 1) (k 0) (bound (expt 2 -160)))
    ;; term is x^k / k!, and goes to the cosine or the sine with the sign of its place.
    (loop
      (when (and (> k (* 2 (abs x))) (< (abs term) bound)) (return))
      (case (mod k 4)
        (0 (incf cosine term)) (1 (incf sine term)) (2 (decf cosine term)) (3 (decf sine term)))
      (incf k)
      (setf term (/ (* term x) k)))
    (let ((rest (* 2 (abs term))))
      (values (iv (- sine rest) (+ sine rest)) (iv (- cosine rest) (+ cosine rest))))))

(defun exact-trig-tests ()
  (multiple-value-bind (sine cosine) (exact-sine-cosine 0)
    (assert (and (<= (car sine) 0 (cdr sine)) (<= (car cosine) 1 (cdr cosine)))))
  ;; sin^2 + cos^2 is 1 to the width of the intervals, and the double sine and cosine are inside a
  ;; unit in the last place of the exact ones: the one thing the contract assumes of the platform.
  (let ((worst 0))
    (dolist (x '(0.1d0 0.7d0 1d0 -2.5d0 3d0 -3.1d0 6.2d0 1d-9 0.4d0 2.3558103845510228d-20))
      (multiple-value-bind (sine cosine) (exact-sine-cosine (rational x))
        (let ((sum (iv+ (iv* sine sine) (iv* cosine cosine))))
          (assert (and (<= (car sum) 1 (cdr sum)) (< (- (cdr sum) (car sum)) (expt 2 -140)))))
        (flet ((off (computed exact)
                 (let ((unit (* (expt 2 -52) (max (abs (car exact)) (abs (cdr exact))))))
                   (unless (zerop unit)
                     (setf worst (max worst (/ (max (abs (- (rational computed) (car exact)))
                                                    (abs (- (rational computed) (cdr exact))))
                                               unit)))))))
          (off (sin x) sine)
          (off (cos x) cosine))))
    (assert (<= worst 1) () "A sine or a cosine of the platform is ~,3F units in the last place from exact." (float worst))
    (format t "CONIC-ELLIPSE-REFERENCE-PASS platform sine and cosine within ~,3F of a unit in the last place~%"
            (float worst 1d0))))

;;; ---- The ellipse and a point, exactly --------------------------------------------------------

(defun ellipse-of (cx cy a b rotation)
  "An ellipse as the call takes it, its rotation as the cosine and the sine the platform gives of the angle."
  (doubles cx cy a b (cos rotation) (sin rotation)))

(defun ellipse-frame (conic point)
  "The coefficients of the foot equation, exactly, as intervals of no width: alpha, beta, gamma, then the point less
the centre and the two radii, and the cosine and sine given. The pair is taken as given: with k the sum of their
squares, a point of the ellipse is the centre and (cos a cos t - sin b sin t, sin a cos t + cos b sin t), and the
equation is k (a^2 - b^2) sin cos - a x0 sin + b y0 cos with (x0, y0) the point turned back by the pair."
  (let* ((cx (rational (aref conic 0))) (cy (rational (aref conic 1)))
         (a (rational (aref conic 2))) (b (rational (aref conic 3)))
         (cosine (rational (aref conic 4))) (sine (rational (aref conic 5)))
         (px (- (rational (aref point 0)) cx)) (py (- (rational (aref point 1)) cy))
         (x0 (+ (* cosine px) (* sine py))) (y0 (- (* cosine py) (* sine px))))
    (list (iv (* (+ (* cosine cosine) (* sine sine)) (- (* a a) (* b b)))) (iv (* a x0)) (iv (* b y0))
          px py a b cosine sine)))

(defun ellipse-equation (frame angle)
  "The foot equation at a rational angle, as an interval: alpha sin cos - beta sin + gamma cos."
  (destructuring-bind (alpha beta gamma &rest rest) frame
    (declare (ignore rest))
    (multiple-value-bind (sine cosine) (exact-sine-cosine angle)
      (iv+ (iv- (iv* alpha (iv* sine cosine)) (iv* beta sine)) (iv* gamma cosine)))))

(defun ellipse-sign-within (frame angle bound side wanted)
  "Whether the equation has the sign WANTED somewhere between the angle and its bound to that SIDE, -1 or 1, looked
for at the bound and at each halving of it. Near the evolute an enclosure can reach past the next foot, so the sign
at its very end need not be the one on that side of this foot."
  (loop :for k :from 0 :to 80
        :thereis (= wanted (iv-sign (ellipse-equation frame (+ angle (* side bound (expt 2 (- k)))))))))

(defun ellipse-squared-distance (frame angle)
  (destructuring-bind (alpha beta gamma px py a b cr sr) frame
    (declare (ignore alpha beta gamma))
    (multiple-value-bind (sine cosine) (exact-sine-cosine angle)
      (let* ((u (iv* (iv a) cosine)) (v (iv* (iv b) sine))
             (dx (iv- (iv- (iv* (iv cr) u) (iv* (iv sr) v)) (iv px)))
             (dy (iv- (iv+ (iv* (iv sr) u) (iv* (iv cr) v)) (iv py))))
        (iv+ (iv* dx dx) (iv* dy dy))))))

(defun ellipse-exact-count (frame)
  "How many feet there are, exactly: the real roots of the quartic in u = tan(angle / 2) with |u| at most 1, and of
the same quartic in 1 / u strictly inside, which is every angle once. NIL where every angle is a foot."
  (flet ((middle (x) (/ (+ (car x) (cdr x)) 2)))
    (destructuring-bind (alpha beta gamma &rest rest) frame
      (declare (ignore rest))
      (let* ((al (middle alpha)) (be (middle beta)) (ga (middle gamma))
             (quartic (list (- ga) (* -2 (- al be)) 0 (* 2 (+ al be)) ga))
             (turned (reverse quartic)))
        (if (every #'zerop quartic)
            nil
            (flet ((roots (p) (if (poly-trim p) (length (poly-roots p -1 1 (expt 2 -40))) 0))
                   (at (p x) (if (and (poly-trim p) (zerop (poly-value p x))) 1 0)))
              ;; Where the quartic's leading terms are zero the turned one has roots at zero, which are the angle of
              ;; a half turn, once: the equation there is -gamma.
              (let ((inside (- (roots (poly-trim turned)) (at turned 1) (at turned -1))))
                (when (zerop ga)
                  ;; u = infinity is a root of the equation on the circle exactly once.
                  (setf inside (- inside (1- (position-if-not #'zerop turned)))))
                (+ (roots (poly-trim quartic)) inside))))))))

(defun ellipse-exact-distances (frame)
  "The squared distance of the point from every foot, each to within a part in 2^60 of the size: at a root u of the
quartic the cosine is (1 - u^2) / (1 + u^2) and the sine 2u / (1 + u^2), and at a root w = 1 / u of the turned one
they are (w^2 - 1) / (w^2 + 1) and 2w / (w^2 + 1). NIL where every angle is a foot."
  (flet ((middle (x) (/ (+ (car x) (cdr x)) 2)))
    (destructuring-bind (alpha beta gamma px py a b cr sr) frame
      (let* ((al (middle alpha)) (be (middle beta)) (ga (middle gamma))
             (quartic (list (- ga) (* -2 (- al be)) 0 (* 2 (+ al be)) ga))
             (turned (reverse quartic)) (found '()))
        (flet ((square (cosine sine)
                 (let* ((u (* a cosine)) (v (* b sine))
                        (dx (- (- (* cr u) (* sr v)) px)) (dy (- (+ (* sr u) (* cr v)) py)))
                   (+ (* dx dx) (* dy dy)))))
          (unless (every #'zerop quartic)
            (when (poly-trim quartic)
              (dolist (root (poly-roots (poly-trim quartic) -1 1 (expt 2 -90)))
                (let ((u (/ (+ (car root) (cdr root)) 2)))
                  (push (square (/ (- 1 (* u u)) (+ 1 (* u u))) (/ (* 2 u) (+ 1 (* u u)))) found))))
            (when (poly-trim turned)
              (dolist (root (poly-roots (poly-trim turned) -1 1 (expt 2 -90)))
                (let ((w (/ (+ (car root) (cdr root)) 2)))
                  (unless (or (= (car root) (cdr root) 1) (= (car root) (cdr root) -1))
                    (push (square (/ (- (* w w) 1) (+ (* w w) 1)) (/ (* 2 w) (+ (* w w) 1))) found)))))
            found))))))

;;; ---- One call, held to the reference ---------------------------------------------------------

(defstruct ellipse-record (points 0) (feet 0) (resolved 0) (tied 0) (unresolved 0) (worst-bound 0d0))

(defun ellipse-run (search conic points step tie)
  (let* ((count (/ (length points) 2)) (feet (basis-sentinel (* 20 count)))
         (marks (make-array (* 8 count) :element-type '(unsigned-byte 62) :initial-element 99))
         (code (ec:feet-code search conic points step tie feet marks)))
    (assert (= 0 code) () "feet! was refused with ~D for ~S." code conic)
    (values feet marks)))

(defun ellipse-check (label conic points step tie record &key (search (ellipse:make-feet-search 44 600)))
  "Every foot written is a foot, of the kind written, in the enclosure written; the feet are counted right where the
report says they are all there; and the nearest and the farthest are those. Returns the marks."
  (multiple-value-bind (feet marks) (ellipse-run search conic points step tie)
    (dotimes (i (/ (length points) 2))
      (incf (ellipse-record-points record))
      (let* ((point (subseq points (* 2 i) (* 2 (1+ i)))) (frame (ellipse-frame conic point))
             (count (aref marks (* 8 i))) (nearest (aref marks (+ (* 8 i) 1))) (farthest (aref marks (+ (* 8 i) 2)))
             (report (aref marks (+ (* 8 i) 3))) (exact (ellipse-exact-count frame))
             (scale (+ (* (+ (abs (aref conic 4)) (abs (aref conic 5))) (+ (abs (aref conic 2)) (abs (aref conic 3))))
                       (abs (- (aref point 0) (aref conic 0))) (abs (- (aref point 1) (aref conic 1)))))
             (squares '()))
        (flet ((flag (bit) (logtest bit report))
               (entry (j k) (aref feet (+ (* 20 i) (* 5 j) k))))
          (assert (<= count 4))
          (cond
            ((or (flag ellipse:report-every-angle) (flag ellipse:report-not-held))
             (assert (and (zerop count) (every #'sb-ext:float-nan-p (subseq feet (* 20 i) (* 20 (1+ i))))) ()
                     "~A, point ~D: report ~D, and a foot was written." label i report)
             (when (flag ellipse:report-every-angle)
               (assert (null exact) () "~A, point ~D: every angle reported a foot, and there are ~D feet." label i exact))
             (incf (ellipse-record-unresolved record)))
            (t
             (assert exact () "~A, point ~D: feet were written where every angle is a foot." label i)
             (if (flag ellipse:report-arc-unresolved)
                 (assert (<= count exact) () "~A, point ~D: ~D feet written and there are ~D." label i count exact)
                 (assert (= count exact) () "~A, point ~D: ~D feet written with nothing unresolved, and there are ~D."
                         label i count exact))
             (dotimes (j count)
               (incf (ellipse-record-feet record))
               (let* ((angle (entry j 0)) (bound (entry j 1)) (kind (aref marks (+ (* 8 i) 4 j)))
                      (falls (if (= kind ellipse:kind-least) 1 -1)))
                 (assert (and (basis-finite-p angle) (basis-finite-p bound) (>= bound 0) (< (- pi) angle (+ pi 1d-15))) ()
                         "~A, point ~D, foot ~D: angle ~S with bound ~S." label i j angle bound)
                 (setf (ellipse-record-worst-bound record) (max bound (ellipse-record-worst-bound record)))
                 ;; The equation falls through zero at a least foot and rises through it at a greatest: inside the
                 ;; enclosure it has the one sign before and the other after, so a root of that kind is inside.
                 (assert (and (ellipse-sign-within frame (rational angle) (rational bound) -1 falls)
                              (ellipse-sign-within frame (rational angle) (rational bound) 1 (- falls)))
                         () "~A, point ~D, foot ~D at ~S: no root of kind ~D is shown inside its enclosure of half-width ~S."
                         label i j angle kind bound)
                 ;; In increasing order of the angle; and where every foot is written, least and greatest alternate.
                 (when (plusp j)
                   (assert (and (< (entry (1- j) 0) angle)
                                (or (flag ellipse:report-arc-unresolved) (/= kind (aref marks (+ (* 8 i) 4 (1- j))))))
                           ()
                           "~A, point ~D: feet ~D and ~D are out of order or of one kind." label i (1- j) j))
                 ;; The position and the distance are those of the angle written.
                 (multiple-value-bind (sine cosine) (exact-sine-cosine (rational angle))
                   (let ((cr (iv (rational (aref conic 4)))) (sr (iv (rational (aref conic 5)))))
                     (let* ((u (iv* (iv (rational (aref conic 2))) cosine)) (v (iv* (iv (rational (aref conic 3))) sine))
                            (x (iv+ (iv (rational (aref conic 0))) (iv- (iv* cr u) (iv* sr v))))
                            (y (iv+ (iv (rational (aref conic 1))) (iv+ (iv* sr u) (iv* cr v))))
                            (slack (rational (* 1d-12 (+ scale (abs (aref conic 0)) (abs (aref conic 1)))))))
                       (assert (and (<= (abs (- (rational (entry j 2)) (car x))) slack)
                                    (<= (abs (- (rational (entry j 3)) (car y))) slack))
                               () "~A, point ~D, foot ~D: its position is (~S ~S)." label i j (entry j 2) (entry j 3)))))
                 (let ((square (ellipse-squared-distance frame (rational angle))) (d (rational (entry j 4))))
                   (assert (<= (abs (- (* d d) (car square))) (* (rational 1d-10) (rational scale) (rational scale))) ()
                           "~A, point ~D, foot ~D: distance ~S, and its square is exactly ~E." label i j (entry j 4)
                           (float (car square) 1d0))
                   (push (list j kind (sqrt (float (car square) 1d0))) squares))))
             ;; The marks. A foot marked is of its kind and beats every other of its kind by more than the tie,
             ;; unless a tie is reported; and a tie reported is one, to a part in a million of the size.
             (flet ((marked (which kind direction tied-bit unknown-bit)
                      (let ((of-kind (remove kind squares :key #'second :test #'/=)))
                        (cond
                          ((= which ellipse:foot-unknown)
                           (assert (flag unknown-bit) () "~A, point ~D: no foot marked and report ~D." label i report))
                          (t
                           (let* ((mine (find which squares :key #'first))
                                  (others (remove which of-kind :key #'first)))
                             (assert (and mine (= (second mine) kind)) ()
                                     "~A, point ~D: foot ~D is marked and is not of kind ~D." label i which kind)
                             (dolist (other others)
                               (let ((ahead (* direction (- (third mine) (third other)))))
                                 (assert (>= ahead (- (* 1d-9 scale))) ()
                                         "~A, point ~D: foot ~D is marked and foot ~D beats it by ~E." label i which
                                         (first other) (- ahead))
                                 (unless (flag tied-bit)
                                   (assert (> ahead tie) ()
                                           "~A, point ~D: feet ~D and ~D are within the tie ~S and none is reported."
                                           label i which (first other) tie))))
                             (when (flag tied-bit)
                               (assert (some (lambda (other)
                                               (<= (* direction (- (third mine) (third other))) (+ tie (* 1d-6 scale))))
                                             others)
                                       () "~A, point ~D: a tie is reported among ~S." label i squares))))))))
               (let ((all (mapcar (lambda (square) (sqrt (float square 1d0))) (ellipse-exact-distances frame))))
                 (when (/= nearest ellipse:foot-unknown)
                   (assert (<= (abs (- (entry nearest 4) (reduce #'min all))) (* 1d-7 scale)) ()
                           "~A, point ~D: the foot marked nearest is at ~S and the least distance of a foot is ~S."
                           label i (entry nearest 4) (reduce #'min all)))
                 (when (/= farthest ellipse:foot-unknown)
                   (assert (<= (abs (- (entry farthest 4) (reduce #'max all))) (* 1d-7 scale)) ()
                           "~A, point ~D: the foot marked farthest is at ~S and the greatest distance of a foot is ~S."
                           label i (entry farthest 4) (reduce #'max all))))
               (marked nearest ellipse:kind-least -1 ellipse:report-nearest-tied ellipse:report-nearest-unknown)
               (marked farthest ellipse:kind-greatest 1 ellipse:report-farthest-tied ellipse:report-farthest-unknown))
             (cond ((flag ellipse:report-arc-unresolved) (incf (ellipse-record-unresolved record)))
                   ((or (flag ellipse:report-nearest-tied) (flag ellipse:report-farthest-tied))
                    (incf (ellipse-record-tied record)))
                   (t (incf (ellipse-record-resolved record)))))))))
    marks))

;;; ---- Answers known in advance ----------------------------------------------------------------

(defun ellipse-marks (marks i) (coerce (subseq marks (* 8 i) (+ (* 8 i) 4)) 'list))

(defun ellipse-known-tests (record)
  (let ((flat (doubles 0d0 0d0 5d0 2d0 1d0 0d0)))
    ;; Outside: two feet. Inside the evolute: four. Each resolved, nearest and farthest marked.
    (let ((marks (ellipse-check "radii 5 and 2" flat (doubles 6d0 3d0 1d0 1d0 0.3d0 0.2d0 5d0 0d0 0.4d0 1.9d0) 0d0 0d0 record)))
      (assert (equal (mapcar #'first (loop :for i :below 5 :collect (ellipse-marks marks i))) '(2 4 4 2 4)) ()
              "The counts of feet: ~S." marks)
      (assert (loop :for i :below 5 :always (zerop (fourth (ellipse-marks marks i)))) () "The reports: ~S." marks))
    ;; The centre: four feet, the two ends of each axis, and each pair as near as the other.
    (let ((marks (ellipse-check "the centre" flat (doubles 0d0 0d0) 0d0 0d0 record)))
      (assert (and (= 4 (aref marks 0))
                   (= (aref marks 3) (+ ellipse:report-nearest-tied ellipse:report-farthest-tied)))
              () "The centre of an ellipse: ~S." marks))
    ;; On the long axis outside: the two ends of it, and one is nearest and one farthest.
    (multiple-value-bind (feet marks) (ellipse-run (ellipse:make-feet-search 44 600) flat (doubles 9d0 0d0) 0d0 0d0)
      (assert (and (equal (ellipse-marks marks 0) '(2 0 1 0)) (<= (abs (aref feet 0)) (aref feet 1))
                   (<= (abs (- (aref feet 5) pi)) (+ (aref feet 6) 1d-15))
                   (= (aref feet 4) 4d0) (= (aref feet 9) 14d0))
              () "From (9, 0): ~S ~S." marks feet))
    ;; A cusp of the evolute, at 21/5 on the long axis, and a point beside it: three feet have become one
    ;; there and cannot be counted. The farthest is certain; the nearest is not.
    (dolist (y '(0d0 1d-9))
      (let ((marks (ellipse-check "a cusp of the evolute" flat (doubles 4.2d0 y) 0d0 0d0 record)))
        (assert (and (logtest ellipse:report-arc-unresolved (aref marks 3))
                     (logtest ellipse:report-nearest-unknown (aref marks 3))
                     (not (logtest ellipse:report-farthest-unknown (aref marks 3))))
                () "At a cusp of the evolute: ~S." marks))))
  ;; A circle: two feet from any point but its centre, at which every angle is one.
  (let ((round (ellipse-of 1d0 -2d0 3d0 3d0 0.4d0)))
    (assert (equal '(2 1 0 0) (ellipse-marks (ellipse-check "a circle" round (doubles 2d0 -1d0) 0d0 0d0 record) 0)))
    (assert (= ellipse:report-every-angle
               (aref (ellipse-check "the centre of a circle" round (doubles 1d0 -2d0) 0d0 0d0 record) 3))))
  ;; A point of the ellipse itself is its own nearest foot.
  (multiple-value-bind (feet marks) (ellipse-run (ellipse:make-feet-search 44 600) (doubles 0d0 0d0 5d0 2d0 1d0 0d0) (doubles 3d0 1.6d0) 0d0 0d0)
    (let ((nearest (aref marks 1)))
      (assert (and (/= nearest ellipse:foot-unknown) (<= (aref feet (+ (* 5 nearest) 4)) 1d-15)) ()
              "From a point of the ellipse: ~S ~S." marks feet)))
  ;; A tie wide enough takes in the second least foot, and a narrower one does not.
  (let ((conic (doubles 0d0 0d0 5d0 2d0 1d0 0d0)) (point (doubles 0.05d0 0.1d0)))
    (assert (zerop (aref (ellipse-check "beside the centre" conic point 0d0 0d0 record) 3)))
    (assert (logtest ellipse:report-nearest-tied (aref (ellipse-check "beside the centre, a wide tie" conic point 0d0 0.5d0 record) 3))))
  ;; A cosine and a sine that are of no one angle are taken as they are: the ellipse is the one they give, turned
  ;; and made larger by their own length, and its feet are held to that ellipse exactly.
  (dolist (pair '((0.6d0 0.8d0) (1.2d0 0.5d0) (-0.3d0 0.1d0) (0d0 2d0)))
    (let ((marks (ellipse-check "a pair of no one angle" (doubles 1d0 2d0 5d0 2d0 (first pair) (second pair))
                                (doubles 7d0 4d0 1.2d0 2.1d0 -3d0 9d0) 0d0 0d0 record)))
      (assert (loop :for i :below 3 :always (zerop (aref marks (+ (* 8 i) 3)))) () "A pair of no one angle: ~S." marks)))
  ;; A long flat ellipse and points far along the direction of its short axis: turned back by the pair, the point's
  ;; first coordinate is a small difference of two large products, and its rounding, times the long radius, is most
  ;; of the equation's error. This is what holds the bound to its term for the point.
  (ellipse-check "a flat ellipse seen from far along its short axis" (doubles 0d0 0d0 1000d0 1d-3 0.6d0 0.8d0)
                 (doubles -8d7 6d7 -80000003d0 60000005d0 79999999d0 -60000002d0 -8d9 6000000001d0) 0d0 0d0 record)
  ;; Points on the evolute of the ellipse with radii 5 and 2, away from its cusps, and a little to each side of
  ;; it: two feet are one there or nearly, the arc that holds them is unresolved, and the blocks beside it take
  ;; the sign of the equation from an evaluation at their own ends and not from what came before.
  (let ((points '()) (unresolved 0))
    (dolist (angle '(0.3d0 0.7d0 1.1d0 2d0 -0.9d0 -2.4d0))
      (dolist (off '(0d0 1d-13 -1d-13 1d-10 -1d-10 1d-7 -1d-7))
        (push (* (+ 1d0 off) -10.5d0 (expt (sin angle) 3)) points)
        (push (* (+ 1d0 off) 4.2d0 (expt (cos angle) 3)) points)))
    (let ((marks (ellipse-check "on the evolute and beside it" (doubles 0d0 0d0 5d0 2d0 1d0 0d0)
                                (coerce points '(simple-array double-float (*))) 0d0 0d0 record)))
      (dotimes (i (/ (length points) 2))
        (when (logtest ellipse:report-arc-unresolved (aref marks (+ (* 8 i) 3))) (incf unresolved)))
      (assert (<= 6 unresolved 36) () "On the evolute and beside it ~D of 42 points have an arc unresolved." unresolved)))
  ;; Searches allowed little work. Arcs are left unresolved that hold feet; the feet written are still feet, and
  ;; one is marked nearest or farthest only where no arc left could hold a nearer or a farther.
  (let ((starved 0))
    (dolist (limits '((0 8) (1 12) (2 14) (3 20) (5 30) (44 9) (44 13) (44 18)))
      (let ((marks (ellipse-check (format nil "a search of depth ~D and budget ~D" (first limits) (second limits))
                                  (doubles 1d0 2d0 5d0 2d0 0.6d0 0.8d0)
                                  (doubles 7d0 4d0 1.2d0 2.1d0 -3d0 9d0 1.5d0 1.5d0 2.9d0 3.3d0 0.2d0 6d0) 0d0 0d0 record
                                  :search (ellipse:make-feet-search (first limits) (second limits)))))
        (dotimes (i 6)
          (when (logtest ellipse:report-arc-unresolved (aref marks (+ (* 8 i) 3))) (incf starved)))))
    (assert (<= 12 starved) () "Searches allowed little work left ~D of 48 points with an arc unresolved." starved))
  ;; A grid of points about one ellipse, each searched at three small depths: with so little halving, arcs that
  ;; hold one foot are left unresolved beside blocks that hold another, in every arrangement.
  (let ((points '()))
    (loop :for i :from -7 :to 7
          :do (loop :for j :from -7 :to 7
                    :do (push (+ 2d0 (* 0.93d0 j)) points) (push (+ 1d0 (* 1.07d0 i)) points)))
    (let ((grid (coerce points '(simple-array double-float (*)))))
      (dolist (depth '(0 1 2))
        (ellipse-check (format nil "a grid of points at depth ~D" depth) (doubles 1d0 2d0 5d0 2d0 0.6d0 0.8d0) grid 0d0
                       0d0 record :search (ellipse:make-feet-search depth 600)))))
  ;; Radii whose squares cannot be held.
  (assert (= ellipse:report-not-held
             (aref (ellipse-check "radii too large" (doubles 0d0 0d0 1d200 1d199 1d0 0d0) (doubles 1d0 1d0) 0d0 0d0 record) 3)))
  ;; A step: the feet are the same feet, each inside an enclosure that is no wider than it need be.
  (multiple-value-bind (feet) (ellipse-run (ellipse:make-feet-search 44 600) (doubles 0d0 0d0 5d0 2d0 1d0 0d0) (doubles 6d0 3d0) 1d-3 0d0)
    (assert (<= (aref feet 1) 1d-3)))
  (format t "CONIC-ELLIPSE-KNOWN-PASS~%"))

;;; ---- Ellipses and points of every kind --------------------------------------------------------

(defun ellipse-family (record)
  (let ((search (ellipse:make-feet-search 44 600)) (ellipses 0))
    (flet ((number (span) (coerce (* (- (basis-random 2001) 1000) 1/1000 span) 'double-float)))
      (dolist (shape '((5d0 2d0) (2d0 5d0) (1d0 1d0) (3d0 2.999d0) (1000d0 1d-3) (1d-3 7d0) (1d6 1d0)))
        (dolist (offset '(0d0 1d6))
          (dolist (rotation (list 0d0 0.7d0 -2.9d0 (number 3)))
            (destructuring-bind (a b) shape
              (let* ((reach (* 2 (max a b)))
                     (conic (ellipse-of (+ offset (number 3)) (- (number 3) offset) a b rotation))
                     (points (let ((found (make-array 12 :element-type 'double-float)))
                               (dotimes (i 6 found)
                                 ;; Far points, and points near the centre, where there are four feet.
                                 (let ((span (if (< i 3) reach (* 0.2d0 (min a b)))))
                                   (setf (aref found (* 2 i)) (+ (aref conic 0) (number span))
                                         (aref found (1+ (* 2 i))) (+ (aref conic 1) (number span))))))))
                (incf ellipses)
                (ellipse-check (format nil "radii ~S ~S, rotation ~S, about ~S" a b rotation offset) conic points 0d0
                               0d0 record :search search)
                ;; The same points with little work allowed, a different little for each ellipse.
                (let ((limits (nth (mod ellipses 6) '((0 8) (1 16) (2 24) (1 600) (3 600) (2 600)))))
                  (ellipse-check (format nil "radii ~S ~S, rotation ~S, about ~S, depth ~D and budget ~D" a b rotation
                                         offset (first limits) (second limits))
                                 conic points 0d0 0d0 record
                                 :search (ellipse:make-feet-search (first limits) (second limits))))))))))
    ellipses))

;;; ---- Refusals, a batch and its points, allocation ---------------------------------------------

(defun ellipse-refusal-tests ()
  (let ((search (ellipse:make-feet-search 44 600)) (conic (ellipse-of 0d0 0d0 5d0 2d0 0.3d0)) (points (doubles 6d0 3d0 1d0 1d0)))
    (flet ((refused (code what &key (conic conic) (points points) (step 0d0) (tie 0d0) (sizes '(40 16)))
             (let* ((feet (basis-sentinel (first sizes)))
                    (marks (make-array (second sizes) :element-type '(unsigned-byte 62) :initial-element 99))
                    (found (ec:feet-code search conic points step tie feet marks)))
               (assert (= found code) () "~A: wanted status ~D and got ~D." what code found)
               (assert (and (basis-untouched-p feet) (every (lambda (x) (= x 99)) marks)) ()
                       "~A: refused, and something was written." what))))
      (refused 1 "an ellipse of five numbers" :conic (doubles 0d0 0d0 5d0 2d0 1d0))
      (refused 1 "points that are not whole" :points (doubles 6d0 3d0 1d0))
      (refused 1 "feet too short" :sizes '(39 16))
      (refused 1 "marks too long" :sizes '(40 17))
      (let ((none (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
        (dolist (bad (list -1d0 sb-ext:double-float-positive-infinity none))
          (refused 2 "a step that is no tolerance" :step bad)
          (refused 2 "a tie that is no tolerance" :tie bad))
        (dolist (bad (list sb-ext:double-float-positive-infinity none))
          (dotimes (k 6)
            (let ((spoiled (copy-seq conic)))
              (setf (aref spoiled k) bad)
              (refused 3 "a number of the ellipse that is not finite" :conic spoiled)))
          (refused 3 "a point that is not finite" :points (doubles 6d0 3d0 bad 1d0))))
      (refused 4 "a radius of zero" :conic (doubles 0d0 0d0 0d0 2d0 1d0 0d0))
      (refused 5 "a rotation of no direction" :conic (doubles 0d0 0d0 5d0 2d0 0d0 0d0))
      (refused 4 "a radius and a rotation both wrong" :conic (doubles 0d0 0d0 5d0 0d0 0d0 0d0))
      (refused 4 "a radius below zero" :conic (doubles 0d0 0d0 5d0 -2d0 1d0 0d0))
      ;; The order: the sizes, the tolerances, the values.
      (refused 1 "a size and a tolerance both wrong" :sizes '(39 16) :step -1d0)
      (refused 2 "a tolerance and a value both wrong" :step -1d0 :conic (doubles 0d0 0d0 0d0 2d0 1d0 0d0)))
    ;; No point at all: a success that writes nothing. And the feet written over the points.
    (assert (= 0 (ec:feet-code search conic (doubles) 0d0 0d0 (doubles) (indices))))
    (let ((empty (doubles)))
      (assert (= 108 (ec:feet-code search conic empty 0d0 0d0 empty (indices)))))
    (format t "CONIC-ELLIPSE-REFUSALS-PASS~%")))

(defun ellipse-batch-tests ()
  (let* ((search (ellipse:make-feet-search 44 600)) (conic (ellipse-of 1d0 -2d0 5d0 2d0 0.7d0))
         (points (doubles 6d0 3d0 1d0 -2d0 1.1d0 -1.9d0 -4d0 0d0 5.2d0 -1.4d0 1d0 -1.5d0)) (count 6))
    (multiple-value-bind (feet marks) (ellipse-run search conic points 0d0 0d0)
      (dotimes (i count)
        (multiple-value-bind (one-feet one-marks) (ellipse-run search conic (subseq points (* 2 i) (* 2 (1+ i))) 0d0 0d0)
          (assert (and (same-bits-p one-feet (subseq feet (* 20 i) (* 20 (1+ i))))
                       (equalp one-marks (subseq marks (* 8 i) (* 8 (1+ i)))))
                  () "Point ~D of the batch differs from its own call." i)))
      (let* ((tally (indices 0))
             (bytes (bytes-a-call (lambda (rounds) (ec:feet-loop search conic points 0d0 0d0 feet marks tally rounds)) 4000)))
        (assert (= 0 bytes) () "feet! allocates ~D bytes a call of ~D points." bytes count)
        (assert (= 0 (aref tally 0)))
        (format t "CONIC-ELLIPSE-BATCH-PASS allocation: ~D bytes a call of ~D points~%" bytes count)))))

(defun run-conic-ellipse-tests ()
  (exact-trig-tests)
  (let ((record (make-ellipse-record)))
    (ellipse-known-tests record)
    (ellipse-refusal-tests)
    (let ((ellipses (ellipse-family record)))
      (assert (and (plusp (ellipse-record-resolved record)) (plusp (ellipse-record-tied record))
                   (plusp (ellipse-record-unresolved record)))
              () "A kind of answer was never reached: ~S." record)
      (format t "CONIC-ELLIPSE-PASS ellipses=~D points=~D feet=~D resolved=~D tied=~D unresolved=~D~%" ellipses
              (ellipse-record-points record) (ellipse-record-feet record) (ellipse-record-resolved record)
              (ellipse-record-tied record) (ellipse-record-unresolved record))
      (format t "CONIC-ELLIPSE-BOUND the widest enclosure of an angle: ~,3E~%" (ellipse-record-worst-bound record))))
  (ellipse-batch-tests))
