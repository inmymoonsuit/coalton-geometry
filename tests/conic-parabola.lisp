;;;; A parabola by its focus and its vertex, against docs/conic-parabola.md: how far a point is from it, and its radius
;;;; of curvature and unit tangent at a point of it. Each number is held to its formula in rational intervals, with
;;;; each square root enclosed; and the formulas of the derivatives are held, in the same exact arithmetic, to the
;;;; quantities they are the derivatives of.

(in-package #:coalton-geometry/tests)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (sb-ext:add-package-local-nickname "PARABOLA" "COALTON-GEOMETRY/CONIC/PARABOLA")
  (sb-ext:add-package-local-nickname "PC" "COALTON-GEOMETRY/TESTS/CONIC-PARABOLA-CALLERS"))

(defun exact-parabola-frame (numbers)
  "For a focus and a vertex as four rationals, as intervals: the distance f between them, and the unit vector u from
the vertex to the focus."
  (destructuring-bind (fx fy vx vy) numbers
    (let* ((wx (- fx vx)) (wy (- fy vy)) (f (iv-sqrt (iv (+ (* wx wx) (* wy wy))))))
      (values f (iv/ (iv wx) f) (iv/ (iv wy) f)))))

(defun exact-parabola-residual (numbers point)
  "The residual of a rational point and its six derivatives, as intervals, and the sizes its bounds are made of: the
sum of the three distances, and the point's distance from the vertex over f. Only the residual where the point is the
focus."
  (destructuring-bind (fx fy vx vy) numbers
    (destructuring-bind (x y) point
      (multiple-value-bind (f ux uy) (exact-parabola-frame numbers)
        (let* ((dx (- x fx)) (dy (- y fy)) (ex (iv (- x vx))) (ey (iv (- y vy)))
               (distance (iv-sqrt (iv (+ (* dx dx) (* dy dy)))))
               (from-vertex (iv-sqrt (iv+ (iv* ex ex) (iv* ey ey))))
               (residual (iv- distance (iv+ (iv+ (iv* ex ux) (iv* ey uy)) f)))
               (sizes (list (iv-most (iv+ (iv+ distance from-vertex) f)) (iv-most (iv/ from-vertex f)))))
          (if (and (zerop dx) (zerop dy))
              (values (list residual) sizes)
              (let ((rx (iv/ (iv dx) distance)) (ry (iv/ (iv dy) distance))
                    (across (iv/ (iv- (iv* ey ux) (iv* ex uy)) f)) (two (iv 2)))
                (values (list residual (iv- rx ux) (iv- ry uy)
                              (iv+ (iv- (iv-neg rx) ux) (iv* across uy)) (iv- (iv- (iv-neg ry) uy) (iv* across ux))
                              (iv- (iv* two ux) (iv* across uy)) (iv+ (iv* two uy) (iv* across ux)))
                        sizes))))))))

(defun exact-parabola-shape (numbers parameter)
  "For a rational parameter, as intervals: the radius of curvature and its derivatives in the focus, the vertex and the
parameter; the unit tangent in the sense of the parameter's growth; the rates at which it turns with the same five
numbers; and f."
  (multiple-value-bind (f ux uy) (exact-parabola-frame numbers)
    (let* ((one (iv 1)) (two (iv 2)) (ratio (iv/ (iv parameter) (iv* two f)))
           (square (iv+ one (iv* ratio ratio))) (h (iv-sqrt square))
           (radius (iv* (iv* two f) (iv* square h)))
           (in-f (iv* (iv* two h) (iv- one (iv* two (iv* ratio ratio)))))
           (pull (iv/ ratio square))
           (rate-x (iv/ (iv- (iv* pull ux) uy) f)) (rate-y (iv/ (iv+ (iv* pull uy) ux) f)))
      (values (list radius (iv* in-f ux) (iv* in-f uy) (iv-neg (iv* in-f ux)) (iv-neg (iv* in-f uy))
                    (iv* (iv* (iv 3) ratio) h))
              (list (iv/ (iv- (iv* ratio ux) uy) h) (iv/ (iv+ (iv* ratio uy) ux) h))
              (list rate-x rate-y (iv-neg rate-x) (iv-neg rate-y) (iv-neg (iv/ one (iv* (iv* two f) square))))
              f))))

(defun parabola-formula-tests ()
  "The formulas of the derivatives against what they are the derivatives of, in exact arithmetic: each number is moved
by 2^-40 each way, and the quantity moves by its derivative times that, to the second order."
  (let ((step (expt 2 -40)) (moved 0))
    (flet ((slope (up down) (/ (- (iv-middle up) (iv-middle down)) (* 2 step)))
           (near (what found formula)
             (assert (<= (abs (- found formula)) (+ (* (expt 10 -9) (abs formula)) (expt 10 -12))) ()
                     "~A: it moves by ~F a unit, and the formula gives ~F." what (float found 1d0) (float formula 1d0))
             (incf moved)))
      (dolist (numbers '((0 1 0 0) (3 4 1 2) (-1/1000 2 5 -7) (1/8 0 0 1/16)))
        (dolist (point '((2 1) (0 5) (-3 1/2) (7 -4)))
          (let ((exact (exact-parabola-residual numbers point)))
            (loop :for place :from 0 :below 6
                  :do (flet ((at (sign)
                               (let ((moved-numbers (copy-list numbers)) (moved-point (copy-list point)))
                                 (if (< place 2)
                                     (incf (nth place moved-point) (* sign step))
                                     (incf (nth (- place 2) moved-numbers) (* sign step)))
                                 (first (exact-parabola-residual moved-numbers moved-point)))))
                        (near (format nil "Parabola ~S, point ~S, number ~D of the residual" numbers point place)
                              (slope (at 1) (at -1)) (iv-middle (nth (1+ place) exact)))))))
        (dolist (parameter '(0 1/3 -2 9/2))
          (multiple-value-bind (radii tangent rates) (exact-parabola-shape numbers parameter)
            (loop :for place :from 0 :below 5
                  :do (flet ((at (sign)
                               (if (= place 4)
                                   (exact-parabola-shape numbers (+ parameter (* sign step)))
                                   (let ((other (copy-list numbers)))
                                     (incf (nth place other) (* sign step))
                                     (exact-parabola-shape other parameter)))))
                        (multiple-value-bind (radii-up tangent-up) (at 1)
                          (multiple-value-bind (radii-down tangent-down) (at -1)
                            (let ((rate (iv-middle (nth place rates)))
                                  (what (format nil "Parabola ~S, parameter ~S, number ~D of the shape" numbers parameter place)))
                              (near what (slope (first radii-up) (first radii-down)) (iv-middle (nth (1+ place) radii)))
                              (near what (slope (first tangent-up) (first tangent-down))
                                    (- (* rate (iv-middle (second tangent)))))
                              (near what (slope (second tangent-up) (second tangent-down))
                                    (* rate (iv-middle (first tangent))))))))))))
      (assert (= moved (* 4 (+ (* 4 6) (* 4 5 3)))))
      moved)))

(defstruct parabola-record (points 0) (given 0) (at-focus 0) (not-held 0) (ratio 0))

(defun parabola-hold (label i what computed interval bound record)
  "One number written against its interval: within the bound the contract gives for it."
  (assert (basis-finite-p computed) () "~A, place ~D, ~A: ~S is written as given." label i what computed)
  (let ((off (shape-off computed interval)))
    (assert (<= off bound) () "~A, place ~D, ~A: ~S is off its exact value ~E by ~E, and its bound is ~E." label i what
            computed (float (iv-middle interval) 1d0) (float off 1d0) (float bound 1d0))
    (setf (parabola-record-ratio record) (max (parabola-record-ratio record) (/ off bound)))))

(defun residual-run (conic points)
  (let* ((count (/ (length points) 2)) (out (basis-sentinel (* 7 count)))
         (reports (make-array count :element-type '(unsigned-byte 62) :initial-element 99))
         (code (pc:residual-code conic points out reports)))
    (assert (= 0 code) () "residual! was refused with ~D." code)
    (values out reports)))

(defun parabola-curvature-run (conic parameters)
  (let* ((count (length parameters)) (out (basis-sentinel (* 6 count)))
         (reports (make-array count :element-type '(unsigned-byte 62) :initial-element 99))
         (code (pc:curvature-code conic parameters out reports)))
    (assert (= 0 code) () "curvature-radius! was refused with ~D." code)
    (values out reports)))

(defun parabola-tangent-run (conic parameters senses)
  (let* ((count (length parameters)) (out (basis-sentinel (* 12 count)))
         (reports (make-array count :element-type '(unsigned-byte 62) :initial-element 99))
         (code (pc:tangent-code conic parameters senses out reports)))
    (assert (= 0 code) () "tangent! was refused with ~D." code)
    (values out reports)))

(defun residual-check (label conic points record)
  "The residual of each point and its derivatives, each number given held to its exact value within its bound."
  (let ((tiny (expt 2 -1060)) (numbers (map 'list #'rational conic)))
    (multiple-value-bind (out reports) (residual-run conic points)
      (dotimes (i (/ (length points) 2))
        (incf (parabola-record-points record))
        (let ((report (aref reports i)))
          (cond
            ((= report parabola:residual-not-held)
             (incf (parabola-record-not-held record))
             (assert (every #'sb-ext:float-nan-p (subseq out (* 7 i) (* 7 (1+ i)))) ()
                     "~A, point ~D: no residual, and a number was written." label i))
            (t
             (multiple-value-bind (exact sizes)
                 (exact-parabola-residual numbers (list (rational (aref points (* 2 i))) (rational (aref points (1+ (* 2 i))))))
               (parabola-hold label i "the residual" (aref out (* 7 i)) (first exact)
                              (+ tiny (* (expt 2 -48) (first sizes))) record)
               (cond
                 ((= report parabola:residual-at-focus)
                  (incf (parabola-record-at-focus record))
                  (assert (and (= (length exact) 1) (every #'sb-ext:float-nan-p (subseq out (1+ (* 7 i)) (* 7 (1+ i))))) ()
                          "~A, point ~D: reported at the focus, and it is not, or a derivative was written." label i))
                 (t
                  (assert (and (= report parabola:residual-given) (= (length exact) 7)) ()
                          "~A, point ~D: report ~D." label i report)
                  (incf (parabola-record-given record))
                  (loop :for interval :in (rest exact) :for j :from 1
                        :do (parabola-hold label i (format nil "derivative ~D of the residual" j) (aref out (+ (* 7 i) j)) interval
                                           (+ tiny (* (expt 2 -48) (if (<= j 2) 1 (+ 1 (second sizes)))))
                                           record)))))))))
      (values out reports))))

(defun parabola-shape-check (label conic parameters senses record)
  "Both calls at each parameter, each number given held to its exact value within the bound the contract gives."
  (let ((tiny (expt 2 -1060)) (numbers (map 'list #'rational conic)))
    (multiple-value-bind (radii radius-reports) (parabola-curvature-run conic parameters)
      (multiple-value-bind (tangents tangent-reports) (parabola-tangent-run conic parameters senses)
        (dotimes (i (length parameters))
          (incf (parabola-record-points record))
          (cond
            ((= (aref radius-reports i) parabola:curvature-given)
             (incf (parabola-record-given record))
             (multiple-value-bind (exact-radii exact-tangent exact-rates f) (exact-parabola-shape numbers (rational (aref parameters i)))
               (declare (ignore exact-tangent exact-rates))
               (let ((radius (iv-most (first exact-radii))))
                 (loop :for interval :in exact-radii :for j :from 0
                       :do (parabola-hold label i (format nil "number ~D of the radius" j) (aref radii (+ (* 6 i) j)) interval
                                          (+ tiny (if (<= 1 j 4)
                                                      (* (expt 2 -46) (/ radius (car f)))
                                                      (* (expt 2 -47) (iv-most interval))))
                                          record)))))
            (t
             (assert (= (aref radius-reports i) parabola:curvature-not-held))
             (incf (parabola-record-not-held record))
             (assert (every #'sb-ext:float-nan-p (subseq radii (* 6 i) (* 6 (1+ i)))) ()
                     "~A, parameter ~D: no radius, and a number was written." label i)))
          (cond
            ((= (aref tangent-reports i) parabola:tangent-given)
             (incf (parabola-record-given record))
             (multiple-value-bind (exact-radii exact-tangent exact-rates f) (exact-parabola-shape numbers (rational (aref parameters i)))
               (declare (ignore exact-radii))
               (let* ((sense (rational (aref senses i)))
                      (wx (iv* (iv sense) (first exact-tangent))) (wy (iv* (iv sense) (second exact-tangent))))
                 (parabola-hold label i "the tangent's first number" (aref tangents (* 12 i)) wx (expt 2 -47) record)
                 (parabola-hold label i "the tangent's second number" (aref tangents (1+ (* 12 i))) wy (expt 2 -47) record)
                 (loop :for rate :in exact-rates :for j :from 1
                       :do (let ((bound (+ tiny (if (<= j 4) (/ (expt 2 -46) (car f)) (* (expt 2 -46) (iv-most rate))))))
                             (parabola-hold label i (format nil "derivative ~D of the tangent, first number" j)
                                            (aref tangents (+ (* 12 i) (* 2 j))) (iv-neg (iv* rate wy)) bound record)
                             (parabola-hold label i (format nil "derivative ~D of the tangent, second number" j)
                                            (aref tangents (+ (* 12 i) (* 2 j) 1)) (iv* rate wx) bound record))))))
            (t
             (assert (= (aref tangent-reports i) parabola:tangent-not-held))
             (incf (parabola-record-not-held record))
             (assert (every #'sb-ext:float-nan-p (subseq tangents (* 12 i) (* 12 (1+ i)))) ()
                     "~A, parameter ~D: no tangent, and a number was written." label i))))
        (values radii tangents radius-reports tangent-reports)))))

(defun parabola-known-tests (record)
  (flet ((near (found wanted) (<= (abs (- found wanted)) (* 1d-15 (max 1d0 (abs wanted))))))
    ;; The parabola y = x^2 / 4: focus (0, 1), vertex the origin, directrix y = -1. (2, 1) is on it; (0, 5) is inside,
    ;; four from the focus and six from the directrix; (0, -1/2) is outside, three halves and one half; the vertex is on it.
    (let ((conic (doubles 0d0 1d0 0d0 0d0)))
      (multiple-value-bind (out reports) (residual-check "y = x^2 / 4" conic (doubles 2d0 1d0 0d0 5d0 0d0 -0.5d0 0d0 0d0) record)
        (assert (and (every #'zerop reports)
                     (near (aref out 0) 0d0) (near (aref out 1) 1d0) (near (aref out 2) -1d0)
                     (near (aref out 7) -2d0) (near (aref out 14) 1d0) (near (aref out 21) 0d0))
                () "y = x^2 / 4: ~S." out))
      ;; At the focus: twice f inside, and no derivative.
      (multiple-value-bind (out reports) (residual-check "at the focus" conic (doubles 0d0 1d0 1d0 1d0) record)
        (assert (and (= (aref reports 0) parabola:residual-at-focus) (= (aref reports 1) parabola:residual-given)
                     (near (aref out 0) -2d0))))
      ;; At the vertex the radius of curvature is twice f; where the parameter is twice f it is 2^(3/2) times that. The
      ;; tangent at the vertex is across the axis, and it turns with the parameter at -1 / (2 f).
      (multiple-value-bind (radii tangents) (parabola-shape-check "y = x^2 / 4" conic (doubles 0d0 2d0) (doubles 1d0 -1d0) record)
        (assert (and (near (aref radii 0) 2d0) (near (aref radii 5) 0d0) (near (aref radii 6) (* 4d0 (sqrt 2d0)))
                     (near (aref tangents 0) -1d0) (near (aref tangents 1) 0d0)
                     (near (aref tangents 10) 0d0) (near (aref tangents 11) 0.5d0)
                     (near (aref tangents 12) (sqrt 0.5d0)) (near (aref tangents 13) (- (sqrt 0.5d0))))
                () "y = x^2 / 4: ~S, ~S." radii tangents))))
  ;; Too large to hold: a point and a parabola at opposite ends of the format; a parameter too far out for its
  ;; ratio to f; a focus too far from the vertex for the distance to be held, where every number of a tangent would be
  ;; finite and none right.
  (multiple-value-bind (out reports)
      (residual-check "a point too far" (doubles 1d308 1d0 1.5d308 0d0) (doubles -1.5d308 0d0) record)
    (declare (ignore out))
    (assert (= (aref reports 0) parabola:residual-not-held)))
  (multiple-value-bind (radii tangents radius-reports tangent-reports)
      (parabola-shape-check "a parameter too far out" (doubles 1d-200 0d0 0d0 0d0) (doubles 1d200) (doubles 1d0) record)
    (declare (ignore radii tangents))
    ;; The radius there is beyond the format. The tangent is not: it is the axis's direction to the last place, and
    ;; it is given.
    (assert (and (= (aref radius-reports 0) parabola:curvature-not-held) (= (aref tangent-reports 0) parabola:tangent-given))))
  ;; A focus too far from the vertex for the distance between them to be one number: the radius of curvature is too
  ;; large to hold, and the tangent, which needs only the direction and how small one over that distance is, is given.
  (multiple-value-bind (radii tangents radius-reports tangent-reports)
      (parabola-shape-check "a focus too far from the vertex" (doubles 1.5d308 1.5d308 0d0 0d0) (doubles 3d0) (doubles 1d0) record)
    (declare (ignore radii tangents))
    (assert (and (= (aref radius-reports 0) parabola:curvature-not-held) (= (aref tangent-reports 0) parabola:tangent-given))))
  (format t "CONIC-PARABOLA-KNOWN-PASS~%"))

(defun parabola-small-tests (record)
  "Where a number is too small to be a normal one. An axis a few of the smallest numbers long has a length that is no
double, and a unit vector must not be made by dividing by its rounding; a point that near the focus, the same; a
parameter that small must not be halved before it is divided. Every number written is still held to its bound."
  (let ((u least-positive-double-float) (before (parabola-record-given record)))
    (flet ((d (&rest multiples) (apply #'doubles (mapcar (lambda (m) (* m u)) multiples))))
      (dolist (axis '((1 1) (3 7) (300 401) (-5 2) (0 1)))
        (let ((conic (d (first axis) (second axis) 0 0)))
          (residual-check "an axis of the smallest numbers" conic (d 3 2 -5 7 100 -3 300 401) record)
          (residual-check "the same, and points of ordinary size" conic (doubles 1d0 2d0 -3d-300 1d-300) record)
          (parabola-shape-check "an axis of the smallest numbers" conic (d 0 1 5 -70) (doubles 1d0 1d0 -1d0 1d0) record)))
      ;; Points a few of the smallest numbers from the focus of an ordinary parabola.
      (residual-check "points beside the focus" (doubles 3d0 4d0 1d0 2d0)
                      (doubles (+ 3d0 (* 4 double-float-epsilon)) 4d0 3d0 (- 4d0 (* 8 double-float-epsilon))) record)
      (residual-check "points the smallest numbers from a focus at the origin" (doubles 0d0 0d0 1d0 2d0) (d 300 401 3 7 -1 1) record)
      ;; Parameters too small to be normal, on parabolas of ordinary size and of 10^-300 and 10^-150.
      (parabola-shape-check "parameters of the smallest numbers" (doubles 3d0 4d0 1d0 2d0) (d 1 3 -5 14289) (doubles 1d0 1d0 -1d0 1d0)
                            record)
      (parabola-shape-check "a small parabola and smaller parameters" (doubles 3d-300 4d-300 1d-300 2d-300)
                            (doubles 1d-300 -3d-300 5d-324 1.5d-323 -7.06d-320) (doubles 1d0 1d0 -1d0 1d0 1d0) record)
      (parabola-shape-check "an axis of 10^-150 and parameters of the smallest numbers" (doubles 1d-150 0d0 0d0 2d-150)
                            (doubles -7.06d-320 5d-324 1d-310) (doubles 1d0 -1d0 1d0) record))
    (assert (> (parabola-record-given record) (+ before 60)) () "Too few answers among the smallest numbers.")))

(defun parabola-family (record)
  (let ((parabolas 0))
    (flet ((number (span) (coerce (* (- (basis-random 2001) 1000) 1/1000 span) 'double-float)))
      (dolist (conic (list (doubles 0d0 1d0 0d0 0d0) (doubles 3d0 4d0 1d0 2d0) (doubles -1d-3 2d0 5d0 -7d0)
                           (doubles 1000001d0 1d6 1d6 1d6) (doubles 1d-40 0d0 0d0 0d0) (doubles 0d0 -3d60 2d60 1d60)
                           (doubles 0.1d0 0.2d0 0.1d0 0.2000001d0) (doubles 7d0 7d0 -7d0 7d0)))
        (incf parabolas)
        (let* ((fx (aref conic 0)) (fy (aref conic 1)) (vx (aref conic 2)) (vy (aref conic 3))
               (f (sqrt (+ (expt (- fx vx) 2) (expt (- fy vy) 2))))
               (ux (/ (- fx vx) f)) (uy (/ (- fy vy) f))
               (parameters (map '(simple-array double-float (*)) (lambda (multiple) (* multiple f))
                                '(0d0 1d-9 0.5d0 -2d0 3d0 -40d0 1d6 -1d-3)))
               (points (make-array 32 :element-type 'double-float)))
          ;; Eight points of the parabola itself, to the rounding of their coordinates, then the focus, the vertex and
          ;; six points about them.
          (loop :for parameter :across parameters :for i :from 0
                :do (let ((along (/ (* parameter parameter) (* 4 f))))
                      (setf (aref points (* 2 i)) (+ vx (* along ux) (- (* parameter uy)))
                            (aref points (1+ (* 2 i))) (+ vy (* along uy) (* parameter ux)))))
          (setf (aref points 16) fx (aref points 17) fy (aref points 18) vx (aref points 19) vy)
          (loop :for i :from 10 :below 16
                :do (setf (aref points (* 2 i)) (+ fx (number (* 5 f))) (aref points (1+ (* 2 i))) (+ fy (number (* 5 f)))))
          (residual-check (format nil "parabola ~S" conic) conic points record)
          (parabola-shape-check (format nil "parabola ~S" conic) conic parameters
                                (map '(simple-array double-float (*)) (lambda (parameter) (if (plusp parameter) 1d0 -1d0)) parameters)
                                record))))
    parabolas))

(defun parabola-refusal-tests ()
  (let ((conic (doubles 3d0 4d0 1d0 2d0)))
    (flet ((refused (code what &key (conic conic) (points (doubles 6d0 3d0 1d0 1d0)) (parameters (doubles 0.5d0 1d0))
                                 (senses (doubles 1d0 -1d0)) (sizes '(14 2 12 2 24 2)) (only nil))
             (destructuring-bind (residual-size residual-reports radii-size radius-reports tangents-size tangent-reports) sizes
               (flet ((reports (size) (make-array size :element-type '(unsigned-byte 62) :initial-element 99))
                      (held (call found out marks)
                        (assert (= found code) () "~A, ~A: wanted status ~D and got ~D." call what code found)
                        (assert (and (basis-untouched-p out) (every (lambda (x) (= x 99)) marks)) ()
                                "~A, ~A: refused, and something was written." call what)))
                 (when (member only '(nil :residual))
                   (let ((out (basis-sentinel residual-size)) (marks (reports residual-reports)))
                     (held "residual!" (pc:residual-code conic points out marks) out marks)))
                 (when (member only '(nil :shape :radius))
                   (let ((out (basis-sentinel radii-size)) (marks (reports radius-reports)))
                     (held "curvature-radius!" (pc:curvature-code conic parameters out marks) out marks)))
                 (when (member only '(nil :shape :tangent))
                   (let ((out (basis-sentinel tangents-size)) (marks (reports tangent-reports)))
                     (held "tangent!" (pc:tangent-code conic parameters senses out marks) out marks)))))))
      (refused 1 "a parabola of three numbers" :conic (doubles 3d0 4d0 1d0))
      (refused 1 "a parabola of five numbers" :conic (doubles 3d0 4d0 1d0 2d0 0d0))
      (refused 1 "points that are not whole" :points (doubles 6d0 3d0 1d0) :only :residual)
      (refused 1 "an output too short" :sizes '(13 2 11 2 23 2))
      (refused 1 "an output too long" :sizes '(15 2 13 2 25 2))
      (refused 1 "reports too few" :sizes '(14 1 12 1 24 1))
      (refused 1 "reports too many" :sizes '(14 3 12 3 24 3))
      (refused 1 "a sense too few" :senses (doubles 1d0) :only :tangent)
      (refused 1 "a sense too many" :senses (doubles 1d0 -1d0 1d0) :only :tangent)
      (dolist (bad (list sb-ext:double-float-positive-infinity
                         (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
        (refused 2 "a point that is not finite" :points (doubles 6d0 3d0 bad 1d0) :only :residual)
        (refused 2 "a parameter that is not finite" :parameters (doubles 0.5d0 bad) :only :shape)
        (refused 2 "a focus that is not finite" :conic (doubles 3d0 bad 1d0 2d0))
        (refused 2 "a vertex that is not finite" :conic (doubles 3d0 4d0 bad 2d0))
        (refused 4 "a sense that is not finite" :senses (doubles 1d0 bad) :only :tangent))
      (refused 3 "a focus that is the vertex" :conic (doubles 1d0 2d0 1d0 2d0))
      (refused 3 "a focus that is the vertex, with zeros of two signs" :conic (doubles 0d0 2d0 -0d0 2d0))
      (dolist (sense '(0d0 2d0 0.5d0 -1.0000000000000002d0))
        (refused 4 "a sense that is neither 1 nor -1" :senses (doubles 1d0 sense) :only :tangent)))
    ;; Nothing asked is a call with nothing to do.
    (assert (= 0 (pc:residual-code conic (doubles) (doubles) (indices))))
    (assert (= 0 (pc:curvature-code conic (doubles) (doubles) (indices))))
    (assert (= 0 (pc:tangent-code conic (doubles) (doubles) (doubles) (indices))))
    (format t "CONIC-PARABOLA-REFUSALS-PASS~%")))

(defun parabola-batch-tests ()
  (let* ((conic (doubles 3d0 4d0 1d0 2d0)) (points (doubles 6d0 3d0 3d0 4d0 1d0 2d0 -4d0 0.5d0))
         (parameters (doubles 0.2d0 1.5d0 -1.4d0 9d0)) (senses (doubles 1d0 -1d0 -1d0 1d0)) (count 4))
    (multiple-value-bind (residuals residual-reports) (residual-run conic points)
      (multiple-value-bind (radii radius-reports) (parabola-curvature-run conic parameters)
        (multiple-value-bind (tangents tangent-reports) (parabola-tangent-run conic parameters senses)
          (assert (and (equalp residual-reports (indices 0 1 0 0)) (every #'zerop radius-reports) (every #'zerop tangent-reports)))
          (dotimes (i count)
            (multiple-value-bind (one one-report) (residual-run conic (subseq points (* 2 i) (* 2 (1+ i))))
              (assert (and (same-bits-p one (subseq residuals (* 7 i) (* 7 (1+ i)))) (= (aref one-report 0) (aref residual-reports i)))
                      () "Point ~D of the batch of residuals differs from its own call." i))
            (multiple-value-bind (one one-report) (parabola-curvature-run conic (subseq parameters i (1+ i)))
              (assert (and (same-bits-p one (subseq radii (* 6 i) (* 6 (1+ i)))) (= (aref one-report 0) (aref radius-reports i)))
                      () "Parameter ~D of the batch of radii differs from its own call." i))
            (multiple-value-bind (one one-report)
                (parabola-tangent-run conic (subseq parameters i (1+ i)) (subseq senses i (1+ i)))
              (assert (and (same-bits-p one (subseq tangents (* 12 i) (* 12 (1+ i)))) (= (aref one-report 0) (aref tangent-reports i)))
                      () "Parameter ~D of the batch of tangents differs from its own call." i)))
          (multiple-value-bind (others) (parabola-tangent-run conic parameters (map '(simple-array double-float (*)) #'- senses))
            (assert (every (lambda (one other) (= one (- other))) tangents others)))
          (let* ((tally (indices 0))
                 (residual-bytes (bytes-a-call (lambda (rounds) (pc:residual-loop conic points residuals residual-reports tally rounds))
                                               20000))
                 (radius-bytes (bytes-a-call (lambda (rounds) (pc:curvature-loop conic parameters radii radius-reports tally rounds))
                                             20000))
                 (tangent-bytes (bytes-a-call (lambda (rounds)
                                                (pc:tangent-loop conic parameters senses tangents tangent-reports tally rounds))
                                              20000)))
            (assert (= 0 residual-bytes) () "residual! allocates ~D bytes a call of ~D points." residual-bytes count)
            (assert (= 0 radius-bytes) () "curvature-radius! allocates ~D bytes a call of ~D parameters." radius-bytes count)
            (assert (= 0 tangent-bytes) () "tangent! allocates ~D bytes a call of ~D parameters." tangent-bytes count)
            (assert (= 0 (aref tally 0)))
            (format t "CONIC-PARABOLA-BATCH-PASS allocation: ~D, ~D and ~D bytes a call of ~D~%" residual-bytes radius-bytes
                    tangent-bytes count)))))))

(defun run-conic-parabola-tests ()
  (let ((record (make-parabola-record)) (moved (parabola-formula-tests)))
    (parabola-known-tests record)
    (parabola-small-tests record)
    (parabola-refusal-tests)
    (let ((parabolas (parabola-family record)))
      (assert (and (plusp (parabola-record-given record)) (plusp (parabola-record-at-focus record))
                   (plusp (parabola-record-not-held record)))
              () "A kind of answer was never reached: ~S." record)
      (format t "CONIC-PARABOLA-PASS parabolas=~D places=~D given=~D at-the-focus=~D not-held=~D formulas-moved=~D~%" parabolas
              (parabola-record-points record) (parabola-record-given record) (parabola-record-at-focus record)
              (parabola-record-not-held record) moved)
      (format t "CONIC-PARABOLA-BOUND worst-error=~,3F of its bound~%" (float (parabola-record-ratio record) 1d0))))
  (parabola-batch-tests))
