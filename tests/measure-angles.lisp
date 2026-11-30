;;;; The angles of the measure module against docs/measure.md. The cross and dot products of rational directions are
;;;; rational; an angle is held, as twist!'s is, by the cosine and the sine of the angle written, summed in rational
;;;; intervals, being along the pair its arctangent is of, with whole turns taken out by an interval of pi.

(in-package #:coalton-geometry/tests)


;;; ---- Exact references ------------------------------------------------------------------------

(defun measured-exact-angle-off (angle x y)
  "An upper bound of how far the double ANGLE is, less whole turns, from the angle of the vector (X, Y) from the first
axis, X and Y intervals not both about nothing. The whole turns in the angle are taken out with the interval of pi;
what is left is rounded to a rational of few places, and its sine and cosine widened by the rounding and by what the
turns left unknown."
  (let* ((near (rational angle)) (turn (iv* (iv 2) *exact-pi*))
         (turns (round near (iv-middle turn)))
         (left (iv- (iv near) (iv* (iv turns) turn)))
         (middle (/ (round (* (iv-middle left) (expt 2 260))) (expt 2 260)))
         (radius (+ (/ (- (cdr left) (car left)) 2) (expt 2 -260))))
    (multiple-value-bind (sine cosine) (exact-sine-cosine middle)
      (let* ((sine (iv (- (car sine) radius) (+ (cdr sine) radius)))
             (cosine (iv (- (car cosine) radius) (+ (cdr cosine) radius)))
             (squares (iv+ (iv* x x) (iv* y y)))
             (long (iv-sqrt (iv (max 0 (car squares)) (cdr squares))))
             ;; The sine and the cosine of the angle from the vector to the direction written.
             (across (iv-most (iv/ (iv- (iv* sine x) (iv* cosine y)) long)))
             (along (iv/ (iv+ (iv* cosine x) (iv* sine y)) long)))
        (cond ((<= (cdr along) 0) (cdr *exact-pi*))
              ((< across 1/2) (* across (+ 1 (* across across))))
              (t (* across (/ (cdr *exact-pi*) 2))))))))

(defun measured-angle-run (first second)
  (measure-run #'mc:angle-code 8 (list first second) (/ (length first) 3)))

(defun measured-angle-about-run (first second axes held)
  (measure-run #'mc:angle-about-code 2 (list first second axes held) (length held)))

;;; ---- Between two directions ------------------------------------------------------------------

(defun measured-angle-check (label first second record)
  "The angle within 2^-50 at every angle; the sine within 2^-50; each number of a gradient within 2^-48 over the
direction's length and the sine as written, and half the smallest number."
  (let ((count (/ (length first) 3)))
    (multiple-value-bind (out reports) (measured-angle-run first second)
      (dotimes (i count)
        (let* ((a (rationals-of first (* 3 i) 3)) (b (rationals-of second (* 3 i) 3))
               (report (aref reports i)) (base (* 8 i)))
          (cond
            ((or (every #'zerop a) (every #'zerop b))
             (measure-blank label i out base 8 report measure:measure-no-direction "no direction")
             (incf (measure-record-no-direction record)))
            (t
             (let* ((n (exact-cross a b)) (nn (exact-dot n n)) (aa (exact-dot a a)) (bb (exact-dot b b))
                    (cross (iv-sqrt (iv nn))) (long-a (iv-sqrt (iv aa))) (long-b (iv-sqrt (iv bb)))
                    (sine (iv/ cross (iv* long-a long-b)))
                    (angle (aref out base)) (written (aref out (+ base 7))))
               ;; The angle and the sine are written whatever the report.
               (assert (and (basis-finite-p angle) (<= 0d0 angle 3.1415926535897936d0)) () "~A, ~D: the angle is written as ~S." label i angle)
               (measure-hold label i "angle" 0d0 (iv (- (measured-exact-angle-off angle (iv (exact-dot a b)) cross)) 0) (expt 2 -50) record)
               (assert (and (basis-finite-p written) (<= 0d0 written 1d0)) () "~A, ~D: the sine is written as ~S." label i written)
               (measure-hold label i "angle, sine" written sine (expt 2 -50) record)
               (flet ((gradients-blank (what)
                        (assert (measure-nans-p out base 1 7) () "~A, ~D: ~A, and a gradient is written: ~S." label i what
                                (subseq out (+ base 1) (+ base 7))))
                      (exact-gradients ()
                        (if (zerop nn)
                            (make-list 6 :initial-element (iv 0))
                            (append (mapcar (lambda (c) (iv/ (iv c) (iv* (iv aa) cross))) (exact-cross a n))
                                    (mapcar (lambda (c) (iv/ (iv c) (iv* (iv bb) cross))) (exact-cross n b))))))
                 (cond
                   ((= report measure:measure-no-gradient)
                    ;; A cross product of nothing, as the arithmetic finds it: the sine is within its bound of it.
                    (assert (and (= 0d0 written) (<= (car sine) (expt 2 -50))) () "~A, ~D: no gradient, and the sine is ~E." label i
                            (float (car sine) 1d0))
                    (gradients-blank "no gradient")
                    (incf (measure-record-no-gradient record)))
                   (t
                    ;; Each gradient is written where it is a number, and the report is of not held where one is
                    ;; not: a gradient is as long as its direction is short, and past the top of the format for a
                    ;; direction among the smallest numbers.
                    (assert (plusp written) () "~A, ~D: a gradient is asked of a sine of nothing." label i)
                    (let ((blanks 0))
                      (loop :for from :in '(1 4) :for long :in (list long-a long-b)
                            :for exact :in (let ((all (exact-gradients))) (list (subseq all 0 3) (subseq all 3 6)))
                            :do (cond
                                  ((measure-nans-p out base from (+ from 3))
                                   (incf blanks)
                                   (assert (or (zerop nn) (apply #'past-the-top-p exact)
                                               (>= (/ 1 (car long)) (* (expt 2 1022) (rational written))))
                                           () "~A, ~D: a gradient is not held, and every number of it can be." label i))
                                  (t
                                   (loop :for j :from from :below (+ from 3)
                                         :do (assert (basis-finite-p (aref out (+ base j))) () "~A, ~D: ~S is written in a gradient."
                                                     label i (aref out (+ base j))))
                                   ;; Directions parallel in exact arithmetic and not in doubles have no gradient to
                                   ;; hold these to.
                                   (when (plusp nn)
                                     (loop :for number :in exact :for j :from from
                                           :do (measure-hold label i "angle, gradient" (aref out (+ base j)) number
                                                             (+ *half-least* (/ (expt 2 -48) (* (car long) (rational written))))
                                                             record))))))
                      (assert (= report (if (zerop blanks) measure:measure-given measure:measure-not-held)) ()
                              "~A, ~D: report ~D, with ~D gradients not written." label i report blanks)
                      (if (zerop blanks)
                          (incf (measure-record-answers record))
                          (incf (measure-record-not-held record))))))))))))
      (values out reports))))

;;; ---- About an axis ---------------------------------------------------------------------------

(defun measured-exact-across (direction axis)
  "The part of a rational direction across a rational axis."
  (let ((step (/ (exact-dot direction axis) (exact-dot axis axis))))
    (mapcar (lambda (d n) (- d (* step n))) direction axis)))

(defun measured-angle-about-check (label first second axes held record)
  "The lesser sine within 2^-50; the angle within 2^-49 over that sine as written and 2^-51 of itself of an angle from
the first direction's part across the axis to the second's, and that angle the one nearest the angle held, but within
its own bound of a tie."
  (multiple-value-bind (out reports) (measured-angle-about-run first second axes held)
    (dotimes (i (length held))
      (let* ((a (rationals-of first (* 3 i) 3)) (b (rationals-of second (* 3 i) 3)) (n (rationals-of axes (* 3 i) 3))
             (h (rational (aref held i))) (report (aref reports i)) (angle (aref out (* 2 i))) (written (aref out (1+ (* 2 i)))))
        (cond
          ((or (every #'zerop a) (every #'zerop b) (every #'zerop n))
           (measure-blank label i out (* 2 i) 2 report measure:measure-no-direction "no direction")
           (incf (measure-record-no-direction record)))
          (t
           (let* ((across-a (measured-exact-across a n)) (across-b (measured-exact-across b n))
                  (sine-a (iv/ (iv-length across-a) (iv-length a))) (sine-b (iv/ (iv-length across-b) (iv-length b)))
                  (lesser (iv (min (car sine-a) (car sine-b)) (min (cdr sine-a) (cdr sine-b)))))
             (assert (and (basis-finite-p written) (<= 0d0 written 1d0)) () "~A, ~D: the sine is written as ~S." label i written)
             (measure-hold label i "angle about, sine" written lesser (expt 2 -50) record)
             (cond
               ((= report measure:measure-along-axis)
                (assert (and (/= angle angle) (= 0d0 written) (<= (car lesser) (expt 2 -50))) ()
                        "~A, ~D: along the axis, with ~S and ~S written and a sine of ~E." label i angle written (float (car lesser) 1d0))
                (incf (measure-record-along-axis record)))
               (t
                (assert (= report measure:measure-given) () "~A, ~D: report ~D." label i report)
                (assert (basis-finite-p angle) () "~A, ~D: ~S is written as an angle." label i angle)
                (incf (measure-record-answers record))
                ;; Where a direction is within the arithmetic's reach of the axis the angle is of a part that is
                ;; not known, and nothing is asked of it but that it is a number.
                (when (> written (expt 2d0 -49))
                  (let* ((first-part (/ (expt 2 -49) (rational written)))
                         (bound (+ first-part (* (expt 2 -51) (abs (rational angle)))))
                         (off (measured-exact-angle-off angle (iv (exact-dot across-a across-b))
                                               (iv/ (iv (exact-dot (exact-cross a b) n)) (iv-length n)))))
                    (measure-hold label i "angle about, angle" 0d0 (iv (- off) 0) bound record)
                    (assert (<= (- (abs (- (rational angle) h)) off)
                                (+ (cdr *exact-pi*) (if (< (abs h) (expt 2 54)) first-part bound)))
                            ()
                            "~A, ~D: the angle ~S is not the one nearest the angle held, ~S." label i angle (aref held i)))))))))))
    (values out reports)))

(defun measured-angle-cases (label record &rest cases)
  (measured-angle-check label (measure-array (mapcar #'first cases)) (measure-array (mapcar #'second cases)) record))

(defun measured-angle-about-cases (label record &rest cases)
  "Cases of two directions, an axis and an angle held."
  (measured-angle-about-check label (measure-array (mapcar #'first cases)) (measure-array (mapcar #'second cases))
                     (measure-array (mapcar #'third cases)) (measure-array (mapcar (lambda (case) (list (fourth case))) cases)) record))

;;; ---- What is known ---------------------------------------------------------------------------

(defun measured-angle-known-tests (record)
  (let ((u least-positive-double-float) (top most-positive-double-float) (half-turn (coerce pi 'double-float)))
    (multiple-value-bind (out reports)
        (measured-angle-cases "two directions" record
                     '((1 0 0) (0 1 0)) '((2 0 0) (5 0 0)) '((2 0 0) (-5 0 0)) '((1 2 3) (1 2 3)) '((1 2 3) (-2 -4 -6))
                     '((0 0 0) (1 0 0)) '((1 0 0) (0 0 0)) '((1 0 0) (1 1 0)) '((0 3 0) (0 0 -7)) '((1 0 0) (-1 1d-9 0))
                     (list (list u 0 0) (list 0 u 0)) (list (list top 0 0) (list top top 0)) (list (list top top top) (list u 0 0))
                     (list (list u u 0) (list u u 0)) (list (list 1d-300 0 0) (list 0 0 1d300)) '((1 1d-200 0) (1 0 0)))
      (assert (equalp reports (indices 0 3 3 3 3 2 2 0 0 0 1 0 1 3 0 0)) () "Two directions: reports ~S." reports)
      (assert (equalp (subseq out 0 8) (doubles (/ half-turn 2) 0d0 -1d0 0d0 -1d0 0d0 0d0 1d0)) () "A quarter turn: ~S." (subseq out 0 8))
      (assert (and (= 0d0 (aref out 8)) (= half-turn (aref out 16)) (= 0d0 (aref out 24)) (= half-turn (aref out 32)))
              () "One direction and its opposite: ~S." out)
      (assert (equalp (subseq out 64 72) (doubles (/ half-turn 2) 0d0 0d0 (/ 1d0 3) 0d0 (/ -1d0 7) 0d0 1d0)) ()
              "A quarter turn of directions of other lengths: ~S." (subseq out 64 72))
      ;; A direction of the smallest number there is has an angle, and a gradient too large to hold.
      (assert (and (= (/ half-turn 2) (aref out 80)) (= 1d0 (aref out 87))) () "Among the smallest numbers: ~S." (subseq out 80 88))
      (assert (= 1d-200 (aref out 120)) () "An angle of 10^-200: ~S." (aref out 120)))
    ;; Directions square to one another, whose sine is one, and is never written above it though a rounding of
    ;; its two factors would have it so: forty pairs, each second direction a cross product with the first.
    (multiple-value-bind (out reports)
        (apply #'measured-angle-cases "square directions" record
               (loop :repeat 40
                     :collect (let* ((a (list (- (basis-random 19) 9) (- (basis-random 19) 9) (+ 1 (basis-random 9))))
                                     (b (exact-cross a (list (+ 1 (basis-random 9)) (- (basis-random 19) 9) (- (basis-random 19) 9)))))
                                (list a (if (every #'zerop b) (list 0 (third a) (- (second a))) b)))))
      (assert (every #'zerop reports))
      (loop :for i :below 40 :do (assert (and (< (abs (- (aref out (* 8 i)) (/ half-turn 2))) 1d-15) (<= (aref out (+ (* 8 i) 7)) 1d0)))))
    ;; A direction that is its axis's own or its opposite, at another length: along the axis, though its part
    ;; along taken away leaves a rounding and not nothing.
    (multiple-value-bind (out reports)
        (measured-angle-about-cases "a direction that is the axis's own" record
                           '((1 1 1) (1 0 0) (2 2 2) 0) '((1 0 0) (3 3 3) (1 1 1) 0) '((-1 -2 -3) (1 0 0) (3 6 9) 0)
                           '((1 2 3) (1 2 3) (1 2 3) 5))
      (declare (ignore out))
      (assert (equalp reports (indices 5 5 5 5)) () "A direction that is the axis's own: reports ~S." reports))
    (multiple-value-bind (out reports)
        (measured-angle-about-cases "about an axis" record
                           '((1 0 0) (0 1 0) (0 0 1) 0) '((1 0 0) (0 1 0) (0 0 -1) 0) '((1 0 0) (0 1 0) (0 0 9) 7)
                           '((1 0 0) (-1 0 0) (0 0 1) 1) '((1 0 0) (-1 0 0) (0 0 1) -1) '((1 0 5) (0 2 -3) (0 0 1) 0)
                           '((0 0 2) (0 1 0) (0 0 1) 0) '((1 0 0) (0 0 -3) (0 0 1) 0) '((0 0 0) (0 1 0) (0 0 1) 0)
                           '((1 0 0) (0 1 0) (0 0 0) 0) '((3 0 0) (3 0 0) (0 0 1) 0) '((3 0 0) (3 0 0) (0 0 1) -20)
                           (list (list u 0 0) (list 0 u 0) (list 0 0 u) 0) (list (list top 0 top) (list 0 top (- top)) (list 0 0 top) 0)
                           (list (list 1 0 0) (list 0 1 0) (list 0 0 1) top) (list (list 1 0 0) (list 0 1 0) (list 0 0 1) (- top))
                           '((1 0 1d20) (0 1 1d20) (0 0 1) 0))
      (assert (equalp reports (indices 0 0 0 0 0 0 5 5 2 2 0 0 0 0 0 0 0)) () "About an axis: reports ~S." reports)
      (assert (and (= (/ half-turn 2) (aref out 0)) (= 1d0 (aref out 1)) (= (- (/ half-turn 2)) (aref out 2))) ()
              "A quarter turn about an axis, each way: ~S." (subseq out 0 4))
      (assert (and (< (abs (- (aref out 4) (* 2.5d0 half-turn))) 1d-15) (= half-turn (aref out 6)) (= (- half-turn) (aref out 8)))
              () "Followed, and a half turn on the side of the angle held: ~S." (subseq out 4 10))
      (assert (and (= (/ half-turn 2) (aref out 10)) (< (abs (- (aref out 11) (/ 1 (sqrt 26d0)))) 1d-15)) ()
              "Directions that lean along the axis: ~S." (subseq out 10 12))
      (assert (and (= 0d0 (aref out 20)) (< (abs (+ (aref out 22) (* 6 half-turn))) 1d-14) (= (/ half-turn 2) (aref out 24))
                   (= top (aref out 28)) (= (- top) (aref out 30)))
              () "One direction twice, the smallest numbers, and the top of the format: ~S." (subseq out 20 32)))
    ;; A direction whose part across the axis is far below a rounding of it, and which is not the axis's own to the
    ;; last place: what two subtractions leave of it may lie along the axis, and is no part across it. Every answer is
    ;; a number or a report of along the axis, and never an angle that is no number under a report of given.
    (multiple-value-bind (out reports)
        (apply #'measured-angle-about-cases "a hair across the axis" record
               (append
                (list (list '(-2 1 0) (list 1 (expt 2d0 -200) 1) '(1 0 1) 0)
                      (list (list 0 u (* 2 u)) (list (* 3 u) 0 (* 3 u)) (list (* 1.5d0 (expt 2d0 1023)) 1 (* 1.5d0 (expt 2d0 1023))) 0))
                (loop :for small :in (list (expt 2d0 -40) (expt 2d0 -60) (expt 2d0 -105) (expt 2d0 -130) (expt 2d0 -145) (expt 2d0 -158)
                                           (expt 2d0 -170) (expt 2d0 -200) (expt 2d0 -537) (expt 2d0 -1000) (expt 2d0 -1022) u)
                      :append (loop :for (axis hair) :in '(((1 0 1) (0 1 0)) ((1 2 2) (2 -1 0)) ((0 3 -4) (1 0 0)) ((1 1 0) (0 0 1))
                                                         ((2 0 0) (0 1 1)) ((-1 2 -3) (3 0 -1)))
                                    :append (list (list '(-2 1 3) (mapcar (lambda (n h) (+ n (* small h))) axis hair) axis 0)
                                                  (list (mapcar (lambda (n h) (- (* small h) n)) axis hair) '(1 -1 2) axis 1))))))
      (assert (equalp (subseq reports 0 2) (indices 5 5)) () "A hair across the axis: reports ~S." (subseq reports 0 2))
      (loop :for i :below (length reports)
            :do (assert (if (= (aref reports i) measure:measure-given)
                            (basis-finite-p (aref out (* 2 i)))
                            (= (aref reports i) measure:measure-along-axis))
                        () "A hair across the axis, ~D: report ~D and ~S." i (aref reports i) (aref out (* 2 i)))))
    ;; One direction among the smallest numbers and one of ordinary size: the first's gradient is past the top of the
    ;; format, and the second's is a number and is written.
    (multiple-value-bind (out reports)
        (measured-angle-cases "one gradient too large" record (list (list u 0 0) '(1 1 0)) (list '(1 2 3) (list 0 (* 3 u) u)))
      (assert (equalp reports (indices 1 1)))
      (assert (and (measure-nans-p out 0 1 4) (basis-finite-p (aref out 4)) (basis-finite-p (aref out 8 )) (measure-nans-p out 8 4 7))
              () "One gradient too large: ~S." out))
    ;; Beside a tie many turns out, as twist! is tried: about one direction twice the candidates are the whole turns.
    (multiple-value-bind (out reports)
        (apply #'measured-angle-about-cases "beside a tie" record
               (loop :for held :in (list (twist-bits #x1ab41b09886fea 5) (twist-bits #x1c6bf5269c3db4 49)
                                         (twist-bits #x104c62a945e95a 52) (- (twist-bits #x19f4877bef58bc 42)))
                     :collect (list '(1 2 0) '(1 2 0) '(0 0 1) held)))
      (assert (every #'zerop reports))
      (assert (and (> (aref out 2) 1000000000853942.5d0) (> (aref out 4) 4587586257807706d0) (> (aref out 6) -7134508940246.184d0))
              () "Beside a tie: ~S." out))
    (format t "MEASURE-ANGLES-KNOWN-PASS~%")))

;;; ---- The meaning of the gradients ----------------------------------------------------------

(defun measured-angle-meaning-tests ()
  "The gradients written are what the angle moves by: in exact arithmetic, the cosine of the angle of a direction
moved a little is the cosine less the sine times the gradient times the move, to the second order of the move."
  (let ((count 0)
        (moves (list (list (expt 2 -40) 0 0) (list 0 (- (expt 2 -41)) (expt 2 -40)) (list (expt 2 -42) (expt 2 -40) (- (expt 2 -41))))))
    (flet ((cosine (a b) (iv/ (iv (exact-dot a b)) (iv* (iv-length a) (iv-length b))))
           (sine (a b) (let ((n (exact-cross a b))) (iv/ (iv-length n) (iv* (iv-length a) (iv-length b))))))
      (dolist (case '(((1 2 3) (4 -1 2)) ((3 0 0) (1 1 0)) ((0.5d0 0.25d0 -1) (-0.5d0 2 7)) ((1 0 0) (-7 1 0))))
        (let* ((a (mapcar #'rational (first case))) (b (mapcar #'rational (second case)))
               (out (measured-angle-run (measure-array (list a)) (measure-array (list b))))
               (in-a (mapcar #'rational (doubles-of out 1 3))) (in-b (mapcar #'rational (doubles-of out 4 3))))
          (dolist (move moves)
            (flet ((agree (what after gradient)
                     (let* ((size (cdr (iv-length move)))
                            (claimed (iv* (iv -1) (iv* (sine a b) (iv (exact-dot gradient move)))))
                            (difference (iv- (iv- after (cosine a b)) claimed)))
                       (assert (<= (iv-most difference) (+ (* 8 size size) (* (expt 2 -44) size))) ()
                               "~A: the cosine moves by ~E more than the gradient says." what (float (iv-most difference) 1d0))
                       (incf count))))
              (agree "angle!, the first direction" (cosine (mapcar #'+ a move) b) in-a)
              (agree "angle!, the second direction" (cosine a (mapcar #'+ b move)) in-b))))))
    (format t "MEASURE-ANGLES-MEANING-PASS comparisons=~D~%" count)))

;;; ---- Followed ----------------------------------------------------------------------------------

(defun measured-angle-followed-tests ()
  "A direction turned about the axis (1, 2, 2) through more than ten turns each way in steps below a half turn, each
answer given back as the next call's angle held, is at every step at the angle it was turned to from a direction that
stays; both lean along the axis."
  (let* ((axis (doubles 1d0 2d0 2d0)) (steps 0)
         (e1 (list (/ 2 (sqrt 5d0)) (/ -1 (sqrt 5d0)) 0d0))
         (e2 (list (/ 2 (* 3 (sqrt 5d0))) (/ 4 (* 3 (sqrt 5d0))) (/ -5 (* 3 (sqrt 5d0)))))
         (stays (measure-array (list (mapcar (lambda (x n) (+ x (* 0.4d0 n))) e1 '(1d0 2d0 2d0)))))
         (held 0d0))
    (flet ((turn-to (theta)
             (let ((turned (measure-array (list (mapcar (lambda (x y n) (+ (* 3 (cos theta) x) (* 3 (sin theta) y) (* -0.7d0 n)))
                                                        e1 e2 '(1d0 2d0 2d0))))))
               (multiple-value-bind (out reports) (measured-angle-about-run stays turned axis (doubles held))
                 (assert (= 0 (aref reports 0)))
                 (assert (<= (abs (- (aref out 0) theta)) 1d-12) ()
                         "A direction turned to ~S from ~S: the angle written is ~S." theta held (aref out 0))
                 (setf held (aref out 0))
                 (incf steps)))))
      (loop :for n :from 0 :to 80 :do (turn-to (* 0.9d0 n)))
      (loop :for n :from 80 :downto -80 :do (turn-to (* 0.9d0 n)))
      (loop :for n :from -80 :to 0 :do (turn-to (* 0.9d0 n)))
      (assert (<= (abs held) 1d-12)))
    (format t "MEASURE-ANGLES-FOLLOWED-PASS steps=~D~%" steps)))

;;; ---- Families --------------------------------------------------------------------------------

(defun measured-angle-family (record flat)
  "Directions and axes of every size; directions from one apart to nothing apart; directions that lean along the
axis to nothing across it. With FLAT, every third number of a direction is zero and the axis is the third, and every
third number of a gradient written is held to be zero."
  (let ((sizes (list least-positive-double-float (expt 2d0 -1070) (expt 2d0 -1022) 1d-300 1d-150 1d-20 1d-3 1d0 7d0 1d10 1d150
                     1d300 (expt 2d0 1020)))
        (spans (list 0d0 1d0 10d0 1d3 1d9 1d15 1d30))
        (firsts '()) (seconds '()) (axes '()) (held '()) (count 0))
    (flet ((add (a b n angle) (push a firsts) (push b seconds) (push n axes) (push (list angle) held) (incf count))
           (axis (span) (if flat (list 0d0 0d0 (let ((c (measure-number span))) (if (zerop c) span c))) (measure-triple span))))
      (dolist (size sizes)
        (dolist (reach sizes)
          (dotimes (n 2)
            (add (measure-triple size flat) (measure-triple reach flat) (axis (if (zerop n) size reach))
                 (measure-number (nth (mod count (length spans)) spans))))))
      ;; Nearly one direction, and nearly opposite; and directions nearly along the axis.
      (dolist (off (list 1d0 1d-3 1d-7 1d-12 1d-15 0d0))
        (dotimes (n 8)
          (let* ((a (measure-triple 3d0 flat)) (hair (measure-triple off flat)) (sign (if (oddp n) -2.5d0 1.5d0)))
            (add a (mapcar (lambda (x d) (+ (* sign x) d)) a hair) (axis 1d0) (measure-number 10d0))
            (unless flat
              (let ((n (measure-triple 2d0)))
                (add (mapcar (lambda (x d) (+ (* sign x) d)) n hair) (measure-triple 1d0) n (measure-number 10d0))))))))
    (let ((firsts (measure-array firsts)) (seconds (measure-array seconds)) (axes (measure-array axes)) (held (measure-array held)))
      (let ((out (measured-angle-check "the family" firsts seconds record)))
        (when flat
          (loop :for i :below (/ (length out) 8)
                :do (dolist (place '(3 6))
                      (let ((x (aref out (+ (* 8 i) place))))
                        (assert (or (/= x x) (zerop x)) () "angle!: in the plane, the third number of a gradient is ~S." x))))))
      (measured-angle-about-check "the family" firsts seconds axes held record))
    count))

;;; ---- Refusals --------------------------------------------------------------------------------

(defun measured-angle-refusal-tests ()
  (let ((firsts (doubles 1d0 0d0 0d0 0d0 2d0 0d0)) (seconds (doubles 0d0 1d0 0d0 1d0 1d0 1d0)) (axes (doubles 0d0 0d0 1d0 1d0 0d0 0d0))
        (held (doubles 0d0 1d0)))
    (flet ((refused (code what call out-size reports-size &rest inputs)
             (let* ((out (basis-sentinel out-size)) (reports (rotation-reports reports-size))
                    (found (apply call (append inputs (list out reports)))))
               (assert (= found code) () "~A: wanted status ~D and got ~D." what code found)
               (assert (and (basis-untouched-p out) (every (lambda (x) (= x 99)) reports)) ()
                       "~A: refused, and something was written." what))))
      (refused 1 "angle!, a direction that is not whole" #'mc:angle-code 16 2 (subseq firsts 0 5) seconds)
      (refused 1 "angle!, a second direction too few" #'mc:angle-code 16 2 firsts (subseq seconds 0 3))
      (refused 1 "angle!, a second direction too many" #'mc:angle-code 8 1 (subseq firsts 0 3) seconds)
      (refused 1 "angle!, an output too short" #'mc:angle-code 15 2 firsts seconds)
      (refused 1 "angle!, an output too long" #'mc:angle-code 17 2 firsts seconds)
      (refused 1 "angle!, reports too few" #'mc:angle-code 16 1 firsts seconds)
      (refused 1 "angle!, reports too many" #'mc:angle-code 16 3 firsts seconds)
      (refused 1 "angle-about!, a first direction too few" #'mc:angle-about-code 4 2 (subseq firsts 0 3) seconds axes held)
      (refused 1 "angle-about!, a first direction too many" #'mc:angle-about-code 2 1 firsts (subseq seconds 0 3) (subseq axes 0 3) (subseq held 0 1))
      (refused 1 "angle-about!, a second direction too few" #'mc:angle-about-code 4 2 firsts (subseq seconds 0 3) axes held)
      (refused 1 "angle-about!, a second direction too many" #'mc:angle-about-code 2 1 (subseq firsts 0 3) seconds (subseq axes 0 3) (subseq held 0 1))
      (refused 1 "angle-about!, an axis that is not whole" #'mc:angle-about-code 4 2 firsts seconds (subseq axes 0 5) held)
      (refused 1 "angle-about!, an axis too many" #'mc:angle-about-code 2 1 (subseq firsts 0 3) (subseq seconds 0 3) axes (subseq held 0 1))
      (refused 1 "angle-about!, an output too short" #'mc:angle-about-code 3 2 firsts seconds axes held)
      (refused 1 "angle-about!, an output too long" #'mc:angle-about-code 5 2 firsts seconds axes held)
      (refused 1 "angle-about!, reports too few" #'mc:angle-about-code 4 1 firsts seconds axes held)
      (refused 1 "angle-about!, reports too many" #'mc:angle-about-code 4 3 firsts seconds axes held)
      (dolist (bad (list sb-ext:double-float-positive-infinity sb-ext:double-float-negative-infinity
                         (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
        (let ((bad-three (doubles 1d0 0d0 0d0 0d0 bad 0d0)))
          (refused 2 "angle!, a first direction that is not finite" #'mc:angle-code 16 2 bad-three seconds)
          (refused 2 "angle!, a second direction that is not finite" #'mc:angle-code 16 2 firsts bad-three)
          (refused 2 "angle-about!, a first direction that is not finite" #'mc:angle-about-code 4 2 bad-three seconds axes held)
          (refused 2 "angle-about!, a second direction that is not finite" #'mc:angle-about-code 4 2 firsts bad-three axes held)
          (refused 2 "angle-about!, an axis that is not finite" #'mc:angle-about-code 4 2 firsts seconds bad-three held)
          (refused 2 "angle-about!, an angle held that is not finite" #'mc:angle-about-code 4 2 firsts seconds axes (doubles 0d0 bad))
          (refused 1 "angle-about!, a wrong size and a number that is not finite" #'mc:angle-about-code 5 2 firsts seconds axes (doubles 0d0 bad)))))
    (assert (= 0 (mc:angle-code (doubles) (doubles) (doubles) (indices))))
    (assert (= 0 (mc:angle-about-code (doubles) (doubles) (doubles) (doubles) (doubles) (indices))))
    ;; The inputs are read and not written; a set of directions measured from itself is at no angle from itself, about
    ;; an axis that is not one of them, and one array may be all three where each direction is then along its axis.
    (let ((kept (copy-seq firsts)))
      (let ((out (basis-sentinel 16)) (reports (rotation-reports 2)))
        (assert (= 0 (mc:angle-code firsts firsts out reports)))
        (assert (and (equalp reports (indices 3 3)) (= 0d0 (aref out 0)) (= 0d0 (aref out 8)))))
      (let ((out (basis-sentinel 4)) (reports (rotation-reports 2)))
        (assert (= 0 (mc:angle-about-code firsts firsts axes held out reports)))
        (assert (and (equalp reports (indices 0 0)) (= 0d0 (aref out 0)) (= 0d0 (aref out 2)))))
      (let ((out (basis-sentinel 4)) (reports (rotation-reports 2)))
        (assert (= 0 (mc:angle-about-code firsts firsts firsts held out reports)))
        (assert (equalp reports (indices 5 5))))
      (assert (same-bits-p kept firsts)))
    (format t "MEASURE-ANGLES-REFUSALS-PASS~%")))

(defun measured-angle-batch-tests ()
  (let* ((firsts (doubles 1d0 2d0 3d0 0d0 0d0 0d0 4d0 -1d0 2d0 1d0 1d0 1d0)) (seconds (doubles 0d0 1d0 0d0 0d0 1d0 0d0 8d0 -2d0 4d0 5d0 1d0 1d0))
         (axes (doubles 0d0 0d0 1d0 0d0 0d0 1d0 1d0 0d0 0d0 2d0 2d0 2d0)) (held (doubles 0d0 1d0 2d0 -50d0)) (count 4))
    (flet ((part (array width i) (subseq array (* width i) (* width (1+ i)))))
      (multiple-value-bind (whole reports) (measured-angle-run firsts seconds)
        (assert (equalp reports (indices 0 2 3 0)))
        (dotimes (i count)
          (multiple-value-bind (one report) (measured-angle-run (part firsts 3 i) (part seconds 3 i))
            (assert (and (same-bits-p one (part whole 8 i)) (= (aref report 0) (aref reports i))) ()
                    "angle!: number ~D of the batch differs from its own call." i))))
      (multiple-value-bind (whole reports) (measured-angle-about-run firsts seconds axes held)
        (assert (equalp reports (indices 0 2 0 5)))
        (dotimes (i count)
          (multiple-value-bind (one report) (measured-angle-about-run (part firsts 3 i) (part seconds 3 i) (part axes 3 i) (part held 1 i))
            (assert (and (same-bits-p one (part whole 2 i)) (= (aref report 0) (aref reports i))) ()
                    "angle-about!: number ~D of the batch differs from its own call." i)))))
    (let* ((tally (indices 0)) (eight (basis-sentinel 32)) (two (basis-sentinel 8)) (reports (rotation-reports 4))
           (bytes (list (bytes-a-call (lambda (rounds) (mc:angle-loop firsts seconds eight reports tally rounds)) 20000)
                        (bytes-a-call (lambda (rounds) (mc:angle-about-loop firsts seconds axes held two reports tally rounds)) 20000))))
      (assert (every #'zerop bytes) () "The two calls allocate ~S bytes a call of 4." bytes)
      (assert (= 0 (aref tally 0)))
      (format t "MEASURE-ANGLES-BATCH-PASS allocation: ~{~D~^, ~} bytes a call of 4~%" bytes))))

(defun run-measure-angle-tests ()
  (let ((record (make-measure-record)))
    (measured-angle-known-tests record)
    (measured-angle-meaning-tests)
    (measured-angle-followed-tests)
    (measured-angle-refusal-tests)
    (format t "MEASURE-ANGLES-FAMILY-PASS problems=~D~%" (measured-angle-family record nil))
    (format t "MEASURE-ANGLES-PLANE-PASS problems=~D~%" (measured-angle-family record t))
    (assert (and (plusp (measure-record-answers record)) (plusp (measure-record-not-held record))
                 (plusp (measure-record-no-direction record)) (plusp (measure-record-no-gradient record))
                 (plusp (measure-record-along-axis record)))
            () "A kind of answer was never reached: ~S answers, ~S not held, ~S no direction, ~S no gradient, ~S along an axis."
            (measure-record-answers record) (measure-record-not-held record) (measure-record-no-direction record)
            (measure-record-no-gradient record) (measure-record-along-axis record))
    (format t "MEASURE-ANGLES-PASS answers=~D not-held=~D no-direction=~D no-gradient=~D along-axis=~D~%"
            (measure-record-answers record) (measure-record-not-held record) (measure-record-no-direction record)
            (measure-record-no-gradient record) (measure-record-along-axis record))
    (let ((kinds (sort (loop :for kind :being :the :hash-keys :of (measure-record-ratios record) :collect kind) #'string<)))
      (dolist (kind kinds)
        (format t "MEASURE-ANGLES-BOUND ~A: worst-error=~,3F of its bound~%" kind (float (gethash kind (measure-record-ratios record)) 1d0)))))
  (measured-angle-batch-tests))
