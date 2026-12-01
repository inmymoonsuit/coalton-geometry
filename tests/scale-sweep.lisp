(in-package #:coalton-geometry/tests)

;;; The scale-sweep roster. One question is asked of every exported call that takes or returns
;;; floating-point numbers, or returns a status: what does it do with the same problem at
;;; another scale? Multiplying every input of a problem by a power of two changes no
;;; significand, so each output has one right value at each scale: the output at scale 1
;;; times a known power of the factor. A call is run across the whole range of the format and
;;; each run is put in one class:
;;;
;;;   :exact    every output is that value, bit for bit;
;;;   :close    every output is within the entry's tolerance of it, measured against the largest
;;;             magnitude in its array;
;;;   :looser   an upper bound came out above its scaled value, which a bound may;
;;;   :lost     the call succeeded and an output's right value is too small to be a normal
;;;             number: what came back is zero or has lost digits;
;;;   :refused  the call refused, and some output's right value cannot be held at this scale;
;;;   :limit    the call refused although every output's right value can be held: the scale is
;;;             outside what the routine's own arithmetic reaches;
;;;   :no-input an input of the problem is not a normal number at this scale;
;;;   :wrong    the call succeeded and an output is neither its right value nor lost.
;;;
;;; :wrong fails wherever it appears. The other classes are declared for each entry as the
;;; ranges of the sweep they hold over, and the roster fails when a run leaves its declared
;;; class in either direction: a range that shrinks is a regression, and one that grows is
;;; an improvement the entry has to be changed to record.
;;;
;;; The members are read from the sources, as the aliasing roster's are, and each entry names
;;; the calls it answers for. A name is accepted only if the entry's own code calls it.

(defparameter *sweep-exponents*
  '(-1020 -1000 -800 -600 -520 -512 -510 -400 -300 -200 -100 -50 0 50 100 200 300 400 510 512 520 600 800 1000 1020)
  "The powers of two a problem is multiplied by. All even, so that a square root of the factor is a power of two.")

(defparameter *sweep-small-exponents* (loop :for k :from -1130 :to -1024 :collect k)
  "Powers of two at which a problem of ordinary numbers is one of numbers too small to be normal. Such a number is
still an exact one where its last places are not lost, and only then is it an input. Every power from -1130 to -1024
is here, so that whatever the sizes of an entry's own numbers, down to 2^-56 or so, one of these brings its smallest
to the smallest number there is, if its numbers have few enough places to get there at all.")

(defvar *sweep-small* nil "True while the sweep runs at scales where an input may be too small to be normal.")

(defvar *sweep-least* nil "While a run is made among the smallest numbers: the least magnitude of an input it scaled.")

(defparameter *sweep-starts-above*
  '(("derivatives of a foot, the curve and the points scaled"
     . "Its feet are the feet of its own points on its own curve, which fixes every number of it; the least of them is two of the smallest number at the lowest scale it runs at.")
    ("derivatives of a foot, the knots scaled"
     . "Its feet are parameters inside the one span of its own knots, and need two places below the knots' own; the least of its numbers is four of the smallest at the lowest scale it runs at."))
  "Entries that do not start at the smallest number there is, each with the reason, which its contract gives too. An
entry not named here whose smallest input, at the lowest scale it runs at, is above the smallest number is refused.")

(define-condition sweep-premise (error)
  ((text :initarg :text :reader sweep-premise-text))
  (:report (lambda (condition stream) (write-string (sweep-premise-text condition) stream))))

(defun sweep-finite-p (value)
  (or (not (floatp value)) (and (= value value) (not (sb-ext:float-infinity-p value)))))

(defun sweep-number (value k)
  "VALUE times 2^K. An input the format cannot hold as a normal number is no input: SWEEP-PREMISE is signalled."
  (let ((scaled (scale-float (coerce value 'double-float) k)))
    (unless (and (sweep-finite-p scaled)
                 (or (zerop value) (>= (abs scaled) least-positive-normalized-double-float)
                     ;; Among the smallest numbers an input is one that the scaling has not rounded.
                     (and *sweep-small* (= (rational scaled) (* (rational value) (expt 2 k))))))
      (error 'sweep-premise :text (format nil "~S times 2^~D is not a normal number." value k)))
    (when (and *sweep-least* (not (zerop scaled)))
      (setf *sweep-least* (min *sweep-least* (abs scaled))))
    scaled))

(defun sweep-array (array k)
  (map '(simple-array double-float (*)) (lambda (value) (sweep-number value k)) array))

(defmacro sweep-need (form constructor)
  "Run FORM, a call that returns a status, and refuse the run unless the status is CONSTRUCTOR."
  (let ((status (gensym "STATUS")))
    `(let ((,status ,form))
       (unless (eq ,status (coalton:coalton ,constructor))
         (error "~(~A~) returned ~A" ',(first form) ,status)))))

(defun sweep-out (label value power &key (kind :law) bound)
  "One output of a run: its right value at scale 2^k is its value at scale 1 times 2^(POWER k). KIND :law for a
value, :bound for an upper bound, which may come out larger, and :within for a quantity with no value of its own
that must lie in [0, BOUND 2^(POWER k)]."
  (list label (if (arrayp value) (copy-seq value) value) power kind bound))

;;; ---- The class of one run ------------------------------------------------------------------

(defparameter *sweep-order* '(:exact :close :looser :lost :wrong))

(defun sweep-in-range-p (expected)
  (or (zerop expected)
      (<= (rational least-positive-normalized-double-float) (abs expected) (rational most-positive-double-float))))

(defun sweep-element (actual reference largest shift kind bound tolerance)
  "The class of one number against its value at scale 1. LARGEST is the largest magnitude at scale 1 in its array."
  (cond
    ((eq kind :within)
     (if (and (sweep-finite-p actual) (<= 0 (rational actual) (* (rational bound) (expt 2 shift)))) :exact :wrong))
    ((not (sweep-finite-p actual)) (if (and (eq kind :bound) (= actual actual)) :looser :wrong))
    (t
     (let ((expected (* (rational reference) (expt 2 shift))) (value (rational actual)))
       (cond ((= value expected) :exact)
             ;; A bound whose scaled value the format cannot hold is still a bound if it is above it.
             ((and (eq kind :bound) (not (sweep-in-range-p expected))) (if (> value expected) :looser :wrong))
             ((not (sweep-in-range-p expected)) :lost)
             ((<= (abs (- value expected)) (* tolerance largest (expt 2 shift))) :close)
             ((and (eq kind :bound) (> value expected)) :looser)
             (t :wrong))))))

(defun sweep-values (value)
  (if (arrayp value) (coerce value 'list) (list value)))

(defun sweep-holdable-p (reference k)
  "Whether every value of the outputs at scale 1 has a scaled value the format can hold at 2^K."
  (loop :for (nil value power kind) :in reference
        :always (or (not (eq kind :law))
                    (loop :for r :in (sweep-values value)
                          :always (and (sweep-finite-p r) (sweep-in-range-p (* (rational r) (expt 2 (* power k)))))))))

(defun sweep-class (run reference k tolerance)
  "The class of the run at scale 2^K against the outputs at scale 1, and for a run that is not :exact what decided
it: the output and the number, or the refusal's own words."
  (let ((outputs (handler-case (funcall run k)
                   (sweep-premise (condition)
                     (return-from sweep-class (values :no-input (princ-to-string condition))))
                   (error (condition)
                     (return-from sweep-class
                       (values (if (sweep-holdable-p reference k) :limit :refused)
                               (substitute #\Space #\Newline (princ-to-string condition)))))))
        (class :exact) (decided nil))
    (assert (= (length outputs) (length reference)) ()
            "At 2^~D the run has ~D outputs and at scale 1 it has ~D." k (length outputs) (length reference))
    (loop :for (label value power kind bound) :in outputs
          :for (nil reference-value) :in reference
          :do (let* ((shift (* power k)) (actual (sweep-values value)) (expected (sweep-values reference-value))
                     (largest (loop :for r :in expected :maximize (if (sweep-finite-p r) (abs (rational r)) 0))))
                (assert (integerp shift) () "~A: 2^(~S * ~D) is not a power of two." label power k)
                (flet ((take (found detail)
                         (when (> (position found *sweep-order*) (position class *sweep-order*))
                           (setf class found decided detail))))
                  (if (/= (length actual) (length expected))
                      (take :wrong (list label :length (length actual) :at-scale-1 (length expected)))
                      (loop :for a :in actual :for r :in expected :for position :from 0
                            :do (take (sweep-element a r largest shift kind bound tolerance)
                                      (list label position a :at-scale-1 r)))))))
    (values class decided)))

(defun sweep-segments (classes)
  "A list of (k class), in order, as the ranges each class holds over: (first-k last-k class)."
  (let ((segments '()))
    (loop :for (k class) :in classes
          :do (if (and segments (eq (third (first segments)) class))
                  (setf (second (first segments)) k)
                  (push (list k k class) segments)))
    (nreverse segments)))

;;; ---- The members ---------------------------------------------------------------------------

(defmacro sweep-entry (name covers tolerance declared run)
  "An entry: its name, the calls it answers for, the tolerance of :close, the declared ranges, and the run, a
function of the exponent that returns the outputs. The run's source is kept, to check the calls against."
  `(list ,name ',covers ,tolerance ,declared ,run ',run))

(defun sweep-basis-knots (k)
  "A clamped cubic knot vector with two interior knots, none of them zero, so that every knot moves with the scale."
  (sweep-array (doubles 1d0 1d0 1d0 1d0 3d0 5d0 6d0 6d0 6d0 6d0) k))

(defun sweep-rows (blocks width row)
  "Row ROW of each block of an output laid out as evaluate! lays one out, the blocks one after another."
  (let* ((per (/ (length blocks) 4)) (found '()))
    (dotimes (block 4)
      (dotimes (r width)
        (push (aref blocks (+ (* block per) (* row width) r)) found)))
    (coerce (nreverse found) '(simple-array double-float (*)))))

(defun sweep-curve-controls ()
  "Six control points of the plane for the knots above, of mixed sign."
  (doubles 1d0 -2d0 3d0 0.5d0 -1.5d0 4d0 2d0 2d0 -3d0 1d0 0.25d0 -0.75d0))

(defun sweep-search (call index knots controls points step foot-power distance-power residual-power speed-power)
  "Run the whole batch, but classify point INDEX independently of its neighbours."
  (let* ((search (nearest:make-search (basis:make-basis 3 knots 2) 2 60 4000))
         (feet (make-array 3 :element-type 'double-float :initial-element 0d0))
         (reports (make-array 3 :element-type '(unsigned-byte 62) :initial-element 0))
         (measures (make-array 12 :element-type 'double-float :initial-element 0d0))
         (status (funcall call search controls points (doubles) step 0d0 feet reports measures)))
    (unless (eq status (coalton:coalton nearest:SearchSuccess))
      (error "nearest! returned ~A" status))
    (when (= nearest:report-unresolved (aref reports index))
      (error "nearest! left point ~D unresolved" index))
    (flet ((measure (k) (aref measures (+ (* 4 index) k))))
      (list (sweep-out "parameter" (aref feet index) foot-power) (sweep-out "report" (aref reports index) 0)
            (sweep-out "distance" (measure 0) distance-power) (sweep-out "residual" (measure 1) residual-power)
            (sweep-out "speed" (measure 3) speed-power)
            (sweep-out "finite residual error" (measure 2) 0 :kind :within :bound most-positive-double-float)))))

(defun search-sweep-ranges (index knots-p)
  ;; The interior foot and the two endpoints have different representable
  ;; residuals at the extremes. These ranges were measured per point.
  (cond
    ((and knots-p (zerop index))
     '((-1020 -1000 :no-input) (-800 -400 :limit) (-300 300 :exact) (400 800 :limit) (1000 1020 :refused)))
    (knots-p '((-1020 -1000 :no-input) (-800 -400 :limit) (-300 300 :exact) (400 1020 :limit)))
    ((zerop index) '((-1020 -600 :refused) (-520 -510 :lost) (-400 400 :exact) (510 520 :limit) (600 1020 :refused)))
    (t '((-1020 -600 :refused) (-520 400 :exact) (510 510 :limit) (512 1020 :refused)))))

(defun sweep-derivatives (call knots controls points feet point-power control-power)
  "The derivatives of two feet of a cubic of the plane, with the powers they move by. A point with no derivative is a
refusal of the run."
  (let* ((search (nearest:make-search (basis:make-basis 3 knots 2) 2 60 4000))
         (by-point (make-array 4 :element-type 'double-float :initial-element 0d0))
         (by-controls (make-array 16 :element-type 'double-float :initial-element 0d0))
         (bounds (make-array 4 :element-type 'double-float :initial-element 0d0))
         (spans (indices 9 9)) (reports (indices 9 9))
         (status (funcall call search controls points feet by-point by-controls spans bounds reports)))
    (unless (eq status (coalton:coalton nearest:SearchSuccess))
      (error "differentiate! returned ~A" status))
    (unless (every #'zerop reports)
      (error "differentiate! gave no derivative: reports ~S" reports))
    (list (sweep-out "with respect to the point" by-point point-power)
          (sweep-out "with respect to the control points" by-controls control-power)
          (sweep-out "spans" spans 0)
          (sweep-out "finite bounds" (reduce #'max bounds) 0 :kind :within :bound most-positive-double-float))))

(defun sweep-feet (call conic points)
  "The feet of three points on an ellipse, with the powers they move by. A point whose feet are not all found is a
refusal of the run."
  (let* ((search (ellipse:make-feet-search 44 600))
         (feet (make-array 60 :element-type 'double-float :initial-element 0d0))
         (marks (make-array 24 :element-type '(unsigned-byte 62) :initial-element 9))
         (status (funcall call search conic points 0d0 0d0 feet marks)))
    (unless (eq status (coalton:coalton ellipse:EllipseSuccess))
      (error "feet! returned ~A" status))
    (unless (loop :for i :below 3 :always (zerop (aref marks (+ (* 8 i) 3))))
      (error "feet! did not resolve every point: marks ~S" marks))
    ;; An angle is promised to within its bound and not bit for bit. Where the number added for
    ;; underflow is most of that bound, the bound is wide and says so: such a run is a refusal.
    (unless (loop :for i :below 3 :always
              (loop :for j :below (aref marks (* 8 i)) :always (<= (aref feet (+ (* 20 i) (* 5 j) 1)) 1d-11)))
      (error "feet! enclosed an angle no better than ~S" 1d-11))
    (flet ((column (k) (coerce (loop :for i :below 3 :append
                                 (loop :for j :below (aref marks (* 8 i)) :collect (aref feet (+ (* 20 i) (* 5 j) k))))
                               '(simple-array double-float (*)))))
      (list (sweep-out "angles" (column 0) 0) (sweep-out "marks" marks 0)
            (sweep-out "x" (column 2) 1) (sweep-out "y" (column 3) 1) (sweep-out "distances" (column 4) 1)
            (sweep-out "finite bounds" (reduce #'max (column 1)) 0 :kind :within :bound 1d0)))))

(defun sweep-columns (out width places)
  (coerce (loop :for i :below (/ (length out) width) :append (loop :for j :in places :collect (aref out (+ (* width i) j))))
          '(simple-array double-float (*))))

(defun sweep-shape-radius (call a b c s places power other-places other-power)
  "The radii of curvature at two angles, as two outputs: the numbers at PLACES of each angle's six, which move by the
scale to POWER, and those at OTHER-PLACES."
  (let* ((out (make-array 12 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9))
         (status (funcall call (doubles 0d0 0d0 a b c s) (doubles 0.3d0 -1.9d0) out reports)))
    (unless (eq status (coalton:coalton ellipse:EllipseSuccess))
      (error "curvature-radius! returned ~A" status))
    (unless (every #'zerop reports)
      (error "curvature-radius! gave none: reports ~S" reports))
    (list (sweep-out "the first numbers" (sweep-columns out 6 places) power)
          (sweep-out "the others" (sweep-columns out 6 other-places) other-power))))

(defun sweep-shape-tangent (call a b c s places power other-places other-power)
  "The unit tangents at two angles, as sweep-shape-radius has the radii."
  (let* ((out (make-array 24 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9))
         (status (funcall call (doubles 0d0 0d0 a b c s) (doubles 0.3d0 -1.9d0) (doubles 1d0 -1d0) out reports)))
    (unless (eq status (coalton:coalton ellipse:EllipseSuccess))
      (error "tangent! returned ~A" status))
    (unless (every #'zerop reports)
      (error "tangent! gave none: reports ~S" reports))
    (list (sweep-out "the first numbers" (sweep-columns out 12 places) power)
          (sweep-out "the others" (sweep-columns out 12 other-places) other-power))))

(defun sweep-roster ()
  "The entries."
  (append (list
   ;; An angle has no scale, so a Jacobian has no law of one. What holds of both at every scale is that the vector
   ;; they are taken at is carried to itself, since the cross product of a vector with itself is nothing: the
   ;; Jacobian within a rounding, and its inverse within one of its largest number, which grows with the angle.
   (sweep-entry "a Jacobian and its inverse carry their own vector to itself"
       (rotation:jacobian! rotation:jacobian-inverse!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((vectors (sweep-array (doubles 0.25d0 -0.5d0 0.75d0) k)) (reports (indices 9))
             (matrix (make-array 9 :element-type 'double-float :initial-element 0d0)))
         (flet ((off (inverse)
                  (sweep-need (if inverse
                                  (rotation:jacobian-inverse! vectors 0 matrix reports)
                                  (rotation:jacobian! vectors 1 matrix reports))
                              rotation:RotationSuccess)
                  (unless (member (aref reports 0) '(0 4))
                    (error "a Jacobian gave none: reports ~S" reports))
                  ;; In rationals, so that nothing here overflows: the largest of |J v - v| over |v| (1 + |v|).
                  (let* ((v (map 'list #'rational vectors)) (length (rational (sqrt (float (reduce #'+ (mapcar (lambda (x) (* x x)) '(1/4 1/2 3/4))) 1d0))))
                         (size (* (expt 2 k) length)))
                    (float (/ (loop :for row :below 3
                                    :maximize (abs (- (loop :for column :below 3 :sum (* (rational (aref matrix (+ (* 3 column) row))) (nth column v)))
                                                      (nth row v))))
                              (* size (+ 1 size)))
                           1d0))))
           (list (sweep-out "the Jacobian's own vector" (off nil) 0 :kind :within :bound 1d-13)
                 (sweep-out "the inverse's own vector" (off t) 0 :kind :within :bound 1d-13))))))
   ;; The matrix of a quaternion is one and a part of the second degree in it: the numbers off its diagonal are that
   ;; part alone.
   (sweep-entry "the matrix of a quaternion, the quaternion scaled"
       (rotation:matrix!) 1d-13 '((-1020 -600 :lost) (-520 510 :exact) (512 1020 :refused))
     (lambda (k)
       (let ((matrix (make-array 9 :element-type 'double-float :initial-element 0d0)) (reports (indices 9)))
         (sweep-need (rotation:matrix! (sweep-array (doubles 0.5d0 -0.25d0 1d0 0.75d0) k) matrix reports) rotation:RotationSuccess)
         (unless (every #'zerop reports)
           (error "matrix! gave none: reports ~S" reports))
         (list (sweep-out "off the diagonal" (sweep-columns matrix 9 '(1 2 3 5 6 7)) 2)))))
   ;; A distance moves with the scale of the points to the first power, and a unit vector not at all; and nothing
   ;; moves with the length of a direction or a normal.
   (sweep-entry "the distance between two points, the points scaled"
       (measure:distance!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 4 :element-type 'double-float :initial-element 0d0)) (reports (indices 9)))
         (sweep-need (measure:distance! (sweep-array (doubles 0.25d0 0.5d0 1d0) k) (sweep-array (doubles 1d0 -0.75d0 0.5d0) k) out reports)
                     measure:MeasureSuccess)
         (unless (every #'zerop reports) (error "distance! gave none: reports ~S" reports))
         (list (sweep-out "the distance" (sweep-columns out 4 '(0)) 1) (sweep-out "the unit vector" (sweep-columns out 4 '(1 2 3)) 0)))))
   (sweep-entry "a point and a line, the points scaled"
       (measure:point-line!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 7 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (line (doubles 0d0 0d0 0d0 1d0 2d0 2d0)))
         (replace line (sweep-array (doubles 0.25d0 0.5d0 1d0) k))
         (sweep-need (measure:point-line! (sweep-array (doubles 1d0 -0.75d0 0.5d0) k) line out reports) measure:MeasureSuccess)
         (unless (every #'zerop reports) (error "point-line! gave none: reports ~S" reports))
         (list (sweep-out "the distance and the foot" (sweep-columns out 7 '(0 1 2 3)) 1)
               (sweep-out "the unit vector" (sweep-columns out 7 '(4 5 6)) 0)))))
   (sweep-entry "a point and a line, the direction scaled"
       (measure:point-line!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 7 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (line (doubles 0.25d0 0.5d0 1d0 0d0 0d0 0d0)))
         (replace line (sweep-array (doubles 0.25d0 0.5d0 0.5d0) k) :start1 3)
         (sweep-need (measure:point-line! (doubles 1d0 -0.75d0 0.5d0) line out reports) measure:MeasureSuccess)
         (unless (every #'zerop reports) (error "point-line! gave none: reports ~S" reports))
         (list (sweep-out "every number" out 0)))))
   (sweep-entry "a point and a plane, the points scaled"
       (measure:point-plane!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 7 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (plane (doubles 0d0 0d0 0d0 1d0 2d0 2d0)))
         (replace plane (sweep-array (doubles 0.25d0 0.5d0 1d0) k))
         (sweep-need (measure:point-plane! (sweep-array (doubles 1d0 -0.75d0 0.5d0) k) plane out reports) measure:MeasureSuccess)
         (unless (every #'zerop reports) (error "point-plane! gave none: reports ~S" reports))
         (list (sweep-out "the signed distance and the foot" (sweep-columns out 7 '(0 1 2 3)) 1)
               (sweep-out "the unit normal" (sweep-columns out 7 '(4 5 6)) 0)))))
   (sweep-entry "a point and a plane, the normal scaled"
       (measure:point-plane!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 7 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (plane (doubles 0.25d0 0.5d0 1d0 0d0 0d0 0d0)))
         (replace plane (sweep-array (doubles 0.25d0 0.5d0 0.5d0) k) :start1 3)
         (sweep-need (measure:point-plane! (doubles 1d0 -0.75d0 0.5d0) plane out reports) measure:MeasureSuccess)
         (unless (every #'zerop reports) (error "point-plane! gave none: reports ~S" reports))
         (list (sweep-out "every number" out 0)))))
   ;; At the lowest scale the nearest points are sums of numbers too small to be normal, and lose places.
   (sweep-entry "two lines, their points scaled"
       (measure:line-line!) 1d-13 '((-1020 -1020 :lost) (-1000 1020 :exact))
     (lambda (k)
       (let ((out (make-array 8 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (first (doubles 0d0 0d0 0d0 1d0 2d0 2d0)) (second (doubles 0d0 0d0 0d0 2d0 -1d0 0.5d0)))
         (replace first (sweep-array (doubles 0.25d0 0.5d0 1d0) k))
         (replace second (sweep-array (doubles 1d0 -0.75d0 0.5d0) k))
         (sweep-need (measure:line-line! first second 0d0 out reports) measure:MeasureSuccess)
         (unless (every #'zerop reports) (error "line-line! gave none: reports ~S" reports))
         (list (sweep-out "the distance and the nearest points" (sweep-columns out 8 '(0 1 2 3 4 5 6)) 1)
               (sweep-out "the sine" (sweep-columns out 8 '(7)) 0)))))
   (sweep-entry "two lines, their directions scaled"
       (measure:line-line!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 8 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (first (doubles 0.25d0 0.5d0 1d0 0d0 0d0 0d0)) (second (doubles 1d0 -0.75d0 0.5d0 0d0 0d0 0d0)))
         (replace first (sweep-array (doubles 0.25d0 0.5d0 0.5d0) k) :start1 3)
         (replace second (sweep-array (doubles 0.5d0 -0.25d0 0.25d0) k) :start1 3)
         (sweep-need (measure:line-line! first second 0d0 out reports) measure:MeasureSuccess)
         (unless (every #'zerop reports) (error "line-line! gave none: reports ~S" reports))
         (list (sweep-out "every number" out 0)))))
   ;; An angle does not move with the length of a direction, nor with an axis's; its gradient in a direction
   ;; moves against that direction's length, and for the longest direction is too small to be normal and loses places.
   (sweep-entry "the angle between two directions, the first scaled"
       (measure:angle!) 1d-13 '((-1020 1000 :exact) (1020 1020 :lost))
     (lambda (k)
       (let ((out (make-array 8 :element-type 'double-float :initial-element 0d0)) (reports (indices 9)))
         (sweep-need (measure:angle! (sweep-array (doubles 0.25d0 0.5d0 1d0) k) (doubles 1d0 -0.75d0 0.5d0) out reports) measure:MeasureSuccess)
         (unless (every #'zerop reports) (error "angle! gave no gradient: reports ~S" reports))
         (list (sweep-out "the angle and the sine" (sweep-columns out 8 '(0 7)) 0)
               (sweep-out "the gradient in the first direction" (sweep-columns out 8 '(1 2 3)) -1)
               (sweep-out "the gradient in the second direction" (sweep-columns out 8 '(4 5 6)) 0)))))
   (sweep-entry "the angle between two directions, the second scaled"
       (measure:angle!) 1d-13 '((-1020 1000 :exact) (1020 1020 :lost))
     (lambda (k)
       (let ((out (make-array 8 :element-type 'double-float :initial-element 0d0)) (reports (indices 9)))
         (sweep-need (measure:angle! (doubles 0.25d0 0.5d0 1d0) (sweep-array (doubles 1d0 -0.75d0 0.25d0) k) out reports) measure:MeasureSuccess)
         (unless (every #'zerop reports) (error "angle! gave no gradient: reports ~S" reports))
         (list (sweep-out "the angle and the sine" (sweep-columns out 8 '(0 7)) 0)
               (sweep-out "the gradient in the first direction" (sweep-columns out 8 '(1 2 3)) 0)
               (sweep-out "the gradient in the second direction" (sweep-columns out 8 '(4 5 6)) -1)))))
   (sweep-entry "the angle about an axis, the directions scaled"
       (measure:angle-about!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 2 :element-type 'double-float :initial-element 0d0)) (reports (indices 9)))
         (sweep-need (measure:angle-about! (sweep-array (doubles 0.25d0 0.5d0 1d0) k) (sweep-array (doubles 1d0 -0.75d0 0.5d0) k)
                                           (doubles 1d0 2d0 2d0) (doubles 40d0) out reports)
                     measure:MeasureSuccess)
         (unless (every #'zerop reports) (error "angle-about! gave none: reports ~S" reports))
         (list (sweep-out "the angle and the sine" out 0)))))
   (sweep-entry "the angle about an axis, the axis scaled"
       (measure:angle-about!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 2 :element-type 'double-float :initial-element 0d0)) (reports (indices 9)))
         (sweep-need (measure:angle-about! (doubles 0.25d0 0.5d0 1d0) (doubles 1d0 -0.75d0 0.5d0)
                                           (sweep-array (doubles 0.25d0 0.5d0 0.5d0) k) (doubles 40d0) out reports)
                     measure:MeasureSuccess)
         (unless (every #'zerop reports) (error "angle-about! gave none: reports ~S" reports))
         (list (sweep-out "the angle and the sine" out 0)))))
   ;; A point and a surface, every length of them scaled: the distance and the nearest point scale with them, and the
   ;; normal is the same at every scale. The axis and the half angle are directions and are left as they are.
   (sweep-entry "a point and a sphere, the lengths scaled"
       (surface:point-sphere!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 7 :element-type 'double-float :initial-element 0d0)) (reports (indices 9)))
         (sweep-need (surface:point-sphere! (sweep-array (doubles 1d0 -0.75d0 0.5d0) k) (sweep-array (doubles 0.25d0 0.5d0 1d0 0.5d0) k) out reports)
                     surface:SurfaceSuccess)
         (unless (every #'zerop reports) (error "point-sphere! gave none: reports ~S" reports))
         (list (sweep-out "the signed distance and the nearest point" (sweep-columns out 7 '(0 1 2 3)) 1)
               (sweep-out "the unit normal" (sweep-columns out 7 '(4 5 6)) 0)))))
   (sweep-entry "a point and a cylinder, the lengths scaled"
       (surface:point-cylinder!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 7 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (cylinder (doubles 0d0 0d0 0d0 0.25d0 0.5d0 0.5d0 0d0)))
         (replace cylinder (sweep-array (doubles 0.25d0 0.5d0 1d0) k))
         (setf (aref cylinder 6) (sweep-number 0.5d0 k))
         (sweep-need (surface:point-cylinder! (sweep-array (doubles 1d0 -0.75d0 0.5d0) k) cylinder out reports) surface:SurfaceSuccess)
         (unless (every #'zerop reports) (error "point-cylinder! gave none: reports ~S" reports))
         (list (sweep-out "the signed distance and the nearest point" (sweep-columns out 7 '(0 1 2 3)) 1)
               (sweep-out "the unit normal" (sweep-columns out 7 '(4 5 6)) 0)))))
   (sweep-entry "a point and a cone, the lengths scaled"
       (surface:point-cone!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 7 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (cone (doubles 0d0 0d0 0d0 0.25d0 0.5d0 0.5d0 0.75d0 0.5d0)))
         (replace cone (sweep-array (doubles 0.25d0 0.5d0 1d0) k))
         (sweep-need (surface:point-cone! (sweep-array (doubles 1d0 -0.75d0 2d0) k) cone out reports) surface:SurfaceSuccess)
         (unless (every #'zerop reports) (error "point-cone! gave none: reports ~S" reports))
         (list (sweep-out "the signed distance and the nearest point" (sweep-columns out 7 '(0 1 2 3)) 1)
               (sweep-out "the unit normal" (sweep-columns out 7 '(4 5 6)) 0)))))
   (sweep-entry "a point and a circle, the lengths scaled"
       (surface:point-circle!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 7 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (circle (doubles 0d0 0d0 0d0 0.25d0 0.5d0 0.5d0 0d0)))
         (replace circle (sweep-array (doubles 0.25d0 0.5d0 1d0) k))
         (setf (aref circle 6) (sweep-number 0.5d0 k))
         (sweep-need (surface:point-circle! (sweep-array (doubles 1d0 -0.75d0 0.5d0) k) circle out reports) surface:SurfaceSuccess)
         (unless (every #'zerop reports) (error "point-circle! gave none: reports ~S" reports))
         (list (sweep-out "the distance and the nearest point" (sweep-columns out 7 '(0 1 2 3)) 1)
               (sweep-out "the unit vector" (sweep-columns out 7 '(4 5 6)) 0)))))
   ;; An axis is a direction, and so is the pair of a cone's half angle: the answer is the same at every scale of either.
   (sweep-entry "a point and a cylinder, the axis scaled"
       (surface:point-cylinder!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 7 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (cylinder (doubles 0.25d0 0.5d0 1d0 0d0 0d0 0d0 0.5d0)))
         (replace cylinder (sweep-array (doubles 0.25d0 0.5d0 0.5d0) k) :start1 3)
         (sweep-need (surface:point-cylinder! (doubles 1d0 -0.75d0 0.5d0) cylinder out reports) surface:SurfaceSuccess)
         (unless (every #'zerop reports) (error "point-cylinder! gave none: reports ~S" reports))
         (list (sweep-out "every number" out 0)))))
   (sweep-entry "a point and a cone, the axis and the pair scaled"
       (surface:point-cone!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 7 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (cone (doubles 0.25d0 0.5d0 1d0 0d0 0d0 0d0 0d0 0d0)))
         (replace cone (sweep-array (doubles 0.25d0 0.5d0 0.5d0 1d0 0.5d0) k) :start1 3)
         (sweep-need (surface:point-cone! (doubles 1d0 -0.75d0 2d0) cone out reports) surface:SurfaceSuccess)
         (unless (every #'zerop reports) (error "point-cone! gave none: reports ~S" reports))
         (list (sweep-out "every number" out 0)))))
   (sweep-entry "a point and a circle, the normal scaled"
       (surface:point-circle!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 7 :element-type 'double-float :initial-element 0d0)) (reports (indices 9))
             (circle (doubles 0.25d0 0.5d0 1d0 0d0 0d0 0d0 0.5d0)))
         (replace circle (sweep-array (doubles 0.25d0 0.5d0 0.5d0) k) :start1 3)
         (sweep-need (surface:point-circle! (doubles 1d0 -0.75d0 0.5d0) circle out reports) surface:SurfaceSuccess)
         (unless (every #'zerop reports) (error "point-circle! gave none: reports ~S" reports))
         (list (sweep-out "every number" out 0)))))
   ;; A quaternion and an axis are directions: the twist about the axis is the same at every scale of either.
   (sweep-entry "the twist about an axis, the quaternion scaled"
       (rotation:twist!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 4 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9)))
         (sweep-need (rotation:twist! (sweep-array (doubles 0.5d0 -0.25d0 1d0 0.75d0 -0.75d0 0.25d0 0.5d0 0.25d0) k)
                                      (doubles 1d0 2d0 2d0 0d0 -3d0 4d0) (doubles 0.25d0 40d0) out reports)
                     rotation:RotationSuccess)
         (unless (every #'zerop reports)
           (error "twist! gave none: reports ~S" reports))
         (list (sweep-out "the angles and the cosines" out 0)))))
   (sweep-entry "the twist about an axis, the axis scaled"
       (rotation:twist!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 4 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9)))
         (sweep-need (rotation:twist! (doubles 0.5d0 -0.25d0 1d0 0.75d0 -0.75d0 0.25d0 0.5d0 0.25d0)
                                      (sweep-array (doubles 0.25d0 0.5d0 0.5d0 0d0 -0.75d0 1d0) k) (doubles 0.25d0 40d0) out reports)
                     rotation:RotationSuccess)
         (unless (every #'zerop reports)
           (error "twist! gave none: reports ~S" reports))
         (list (sweep-out "the angles and the cosines" out 0)))))
   ;; An angle has no scale: the exponential of twice a vector is another rotation. What holds of it at every
   ;; scale is that it is a quaternion of length one with a scalar part not below zero.
   (sweep-entry "the exponential of a vector of any size is of length one"
       (rotation:exp!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((out (make-array 8 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9)))
         (sweep-need (rotation:exp! (sweep-array (doubles 0.25d0 -0.5d0 0.75d0 0d0 0d0 0.5d0) k) out reports) rotation:RotationSuccess)
         ;; Given, or given and within reach of a half turn, which every angle above 2^50 is.
         (unless (every (lambda (report) (member report '(0 2))) reports)
           (error "exp! gave none: reports ~S" reports))
         (flet ((off (from) (abs (- 1d0 (loop :for j :from from :below (+ from 4) :sum (expt (aref out j) 2))))))
           (list (sweep-out "off length one" (max (off 0) (off 4)) 0 :kind :within :bound 1d-15)
                 (sweep-out "scalar parts below zero" (max 0d0 (- (aref out 0)) (- (aref out 4))) 0 :kind :within :bound 0d0))))))
   ;; A quaternion of any length is the rotation of the one of length one along it: its logarithm and the unit
   ;; quaternion do not move with its scale.
   (sweep-entry "the logarithm and the unit quaternion, the quaternion scaled"
       (rotation:log! rotation:normalize!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((quaternions (sweep-array (doubles 0.5d0 -0.25d0 1d0 0.75d0 -3d0 0.5d0 0.25d0 2d0) k))
             (vectors (make-array 6 :element-type 'double-float :initial-element 0d0))
             (units (make-array 8 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9)))
         (sweep-need (rotation:log! quaternions vectors reports) rotation:RotationSuccess)
         (unless (every #'zerop reports)
           (error "log! gave none: reports ~S" reports))
         (sweep-need (rotation:normalize! quaternions units reports) rotation:RotationSuccess)
         (unless (every #'zerop reports)
           (error "normalize! gave none: reports ~S" reports))
         (list (sweep-out "vectors" vectors 0) (sweep-out "unit quaternions" units 0)))))
   ;; A product moves with either factor, and a vector turned with the vector.
   (sweep-entry "a product of quaternions, one factor scaled; a vector turned, the vector scaled"
       (rotation:compose! rotation:rotate!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let ((product (make-array 4 :element-type 'double-float :initial-element 0d0))
             (turned (make-array 3 :element-type 'double-float :initial-element 0d0)) (reports (indices 9)))
         (sweep-need (rotation:compose! (sweep-array (doubles 0.5d0 -0.25d0 1d0 0.75d0) k) (doubles 0.8d0 0d0 0.6d0 0d0) product reports)
                     rotation:RotationSuccess)
         (unless (every #'zerop reports)
           (error "compose! gave none: reports ~S" reports))
         (sweep-need (rotation:rotate! (doubles 0.8d0 0d0 0.6d0 0d0) (sweep-array (doubles 1d0 -2d0 3d0) k) turned reports)
                     rotation:RotationSuccess)
         (unless (every #'zerop reports)
           (error "rotate! gave none: reports ~S" reports))
         (list (sweep-out "product" product 1) (sweep-out "turned" turned 1)))))
   ;; The control points scaled, the knots left: a direction does not move, a curvature moves by the scale to the
   ;; power -1, as a direction's derivatives in a control point do, and a curvature's by the power -2.
   (sweep-entry "the shape of a curve at its ends, the control points scaled"
       (curve:end-shape!) 1d-13 '((-1020 -520 :refused) (-512 400 :exact) (510 1020 :lost))
     (lambda (k)
       (let* ((handle (basis:make-basis 3 (doubles 0d0 0d0 0d0 0d0 1d0 2.5d0 3d0 3d0 3d0 3d0) 2))
              (out (make-array 34 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9))
              (status (curve:end-shape! handle (sweep-array (doubles 0.5d0 0.25d0 1d0 2d0 3d0 1d0 4d0 4d0 6d0 0.75d0 7d0 3d0) k)
                                        (indices 0 1) out reports)))
         (unless (eq status (coalton:coalton curve:EndSuccess))
           (error "end-shape! returned ~A" status))
         (unless (every #'zerop reports)
           (error "end-shape! gave none: reports ~S" reports))
         (list (sweep-out "directions" (sweep-columns out 17 '(0 1)) 0)
               (sweep-out "curvatures and the directions' derivatives" (sweep-columns out 17 '(2 3 4 5 6 7 8 9 10)) -1)
               (sweep-out "the curvatures' derivatives" (sweep-columns out 17 '(11 12 13 14 15 16)) -2)))))
   ;; Every coordinate scaled. The residual is a length and its derivatives have no dimension; so have the
   ;; derivatives of the radius of curvature, which is a length; a unit tangent turns with a length by the scale to
   ;; the power -1.
   (sweep-entry "a parabola's residual, every coordinate scaled"
       (parabola:residual!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let* ((out (make-array 14 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9))
              (status (parabola:residual! (sweep-array (doubles 3d0 4d0 1d0 2.5d0) k) (sweep-array (doubles 6d0 3d0 -1d0 0.5d0) k)
                                          out reports)))
         (unless (eq status (coalton:coalton parabola:ParabolaSuccess))
           (error "residual! returned ~A" status))
         (unless (every #'zerop reports)
           (error "residual! gave none: reports ~S" reports))
         (list (sweep-out "residuals" (sweep-columns out 7 '(0)) 1)
               (sweep-out "derivatives" (sweep-columns out 7 '(1 2 3 4 5 6)) 0)))))
   (sweep-entry "a parabola's radius of curvature, every coordinate scaled"
       (parabola:curvature-radius!) 1d-13 '((-1020 1020 :exact))
     (lambda (k)
       (let* ((out (make-array 12 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9))
              (status (parabola:curvature-radius! (sweep-array (doubles 3d0 4d0 1d0 2.5d0) k) (sweep-array (doubles 0.5d0 -5d0) k)
                                                  out reports)))
         (unless (eq status (coalton:coalton parabola:ParabolaSuccess))
           (error "curvature-radius! returned ~A" status))
         (unless (every #'zerop reports)
           (error "curvature-radius! gave none: reports ~S" reports))
         (list (sweep-out "radii" (sweep-columns out 6 '(0)) 1)
               (sweep-out "derivatives" (sweep-columns out 6 '(1 2 3 4 5)) 0)))))
   (sweep-entry "a parabola's unit tangent, every coordinate scaled"
       (parabola:tangent!) 1d-13 '((-1020 1000 :exact) (1020 1020 :lost))
     (lambda (k)
       (let* ((out (make-array 24 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9))
              (status (parabola:tangent! (sweep-array (doubles 3d0 4d0 1d0 2.5d0) k) (sweep-array (doubles 0.5d0 -5d0) k)
                                         (doubles 1d0 -1d0) out reports)))
         (unless (eq status (coalton:coalton parabola:ParabolaSuccess))
           (error "tangent! returned ~A" status))
         (unless (every #'zerop reports)
           (error "tangent! gave none: reports ~S" reports))
         (list (sweep-out "tangents" (sweep-columns out 12 '(0 1)) 0)
               (sweep-out "derivatives" (sweep-columns out 12 '(2 3 4 5 6 7 8 9 10 11)) -1)))))
   ;; The radius of curvature is a length, and so are its derivatives in the angle and in the pair; its derivatives
   ;; in the radii are of no dimension. With the pair scaled instead, every length moves with it, the derivatives in
   ;; the radii among them, and those in the pair do not move.
   (sweep-entry "the radius of curvature, the radii scaled"
       (ellipse:curvature-radius!) 1d-13 '((-1020 1000 :exact) (1020 1020 :refused))
     (lambda (k) (sweep-shape-radius #'ellipse:curvature-radius! (sweep-number 5d0 k) (sweep-number 1d0 k) 0.8775825618903728d0 0.479425538604203d0
                                     '(0 3 4 5) 1 '(1 2) 0)))
   (sweep-entry "the radius of curvature, the pair scaled"
       (ellipse:curvature-radius!) 1d-13 '((-1020 -1020 :lost) (-1000 1020 :exact))
     (lambda (k) (sweep-shape-radius #'ellipse:curvature-radius! 5d0 2d0 (sweep-number 1.25d0 k) (sweep-number 0.25d0 k) '(0 1 2 3) 1 '(4 5) 0)))
   ;; A unit tangent has no dimension: it turns with a radius by the scale to the power -1, and with the angle and
   ;; the pair not at all. With the pair scaled, it turns with the pair by the scale to the power -1.
   (sweep-entry "the unit tangent, the radii scaled"
       (ellipse:tangent!) 1d-13 '((-1020 1000 :exact) (1020 1020 :lost))
     (lambda (k) (sweep-shape-tangent #'ellipse:tangent! (sweep-number 5d0 k) (sweep-number 1d0 k) 0.8775825618903728d0 0.479425538604203d0
                                      '(0 1 6 7 8 9 10 11) 0 '(2 3 4 5) -1)))
   (sweep-entry "the unit tangent, the pair scaled"
       (ellipse:tangent!) 1d-13 '((-1020 1000 :exact) (1020 1020 :lost))
     (lambda (k) (sweep-shape-tangent #'ellipse:tangent! 5d0 2d0 (sweep-number 1.25d0 k) (sweep-number 0.25d0 k) '(0 1 2 3 4 5 6 7) 0
                                      '(8 9 10 11) -1)))
   ;; The angle does not move with the scale: its derivatives in a length move by the scale to the
   ;; power -1, and those in the cosine and the sine do not move.
   (sweep-entry "derivatives of a foot's angle, the radii and the points scaled"
       (ellipse:foot-derivatives!) 1d-13
       '((-1020 -520 :limit) (-512 -510 :close) (-400 400 :exact) (510 1000 :limit) (1020 1020 :refused))
     (lambda (k)
       (let* ((search (ellipse:make-feet-search 44 600))
              (out (make-array 16 :element-type 'double-float :initial-element 0d0))
              (bounds (make-array 16 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9))
              (status (ellipse:foot-derivatives! search
                                                 (doubles 0d0 0d0 (sweep-number 5d0 k) (sweep-number 2d0 k)
                                                          0.8775825618903728d0 0.479425538604203d0)
                                                 (sweep-array (doubles 6d0 3d0 1d0 0.5d0) k)
                                                 (doubles -0.03888119666383839d0 1.4d0) out bounds reports)))
         (unless (eq status (coalton:coalton ellipse:EllipseSuccess))
           (error "foot-derivatives! returned ~A" status))
         (unless (every #'zerop reports)
           (error "foot-derivatives! gave none: reports ~S" reports))
         ;; A derivative is promised to within its bound. Where the number added for underflow is
         ;; most of that bound it is wide beside the derivatives themselves: such a run is a refusal.
         (dotimes (i 2)
           (loop :for (from to) :in '((0 6) (6 8))
                 :do (let ((largest (loop :for j :from from :below to :maximize (abs (aref out (+ (* 8 i) j))))))
                       (loop :for j :from from :below to
                             :do (unless (<= (aref bounds (+ (* 8 i) j)) (* 1d-9 largest))
                                   (error "foot-derivatives! bounded a derivative no better than a part in ~S" 1d9))))))
         (flet ((columns (from to) (coerce (loop :for i :below 2 :append (loop :for j :from from :below to
                                                                            :collect (aref out (+ (* 8 i) j))))
                                           '(simple-array double-float (*)))))
           (list (sweep-out "in lengths" (columns 0 6) -1) (sweep-out "in the pair" (columns 6 8) 0)
                 (sweep-out "finite bounds" (reduce #'max bounds) 0 :kind :within :bound most-positive-double-float))))))
   (sweep-entry "a foot followed along a segment, the radii and the points scaled"
       (ellipse:follow-foot!) 1d-13
       '((-1020 -520 :limit) (-512 -512 :close) (-510 400 :exact) (510 1020 :limit))
     (lambda (k)
       (let* ((search (ellipse:make-feet-search 44 600))
              (out (make-array 10 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9))
              (status (ellipse:follow-foot! search
                                            (doubles 0d0 0d0 (sweep-number 5d0 k) (sweep-number 2d0 k) 0.8775825618903728d0
                                                     0.479425538604203d0)
                                            (doubles (sweep-number 0.25d0 k) (sweep-number -0.5d0 k) (sweep-number 5.5d0 k)
                                                     (sweep-number 1.75d0 k) 0.75d0 0.625d0)
                                            (sweep-array (doubles 6d0 3d0 1d0 0.5d0) k)
                                            (sweep-array (doubles 6.5d0 2.5d0 1.25d0 0.75d0) k)
                                            (doubles -0.03888119666383839d0 1.4d0) (indices 1 1) 0d0 out reports)))
         (unless (eq status (coalton:coalton ellipse:EllipseSuccess))
           (error "follow-foot! returned ~A" status))
         (unless (every #'zerop reports)
           (error "follow-foot! did not certify: reports ~S" reports))
         (unless (loop :for i :below 2 :always (<= (aref out (+ (* 5 i) 1)) 1d-11))
           (error "follow-foot! enclosed an angle no better than ~S" 1d-11))
         (flet ((column (j) (coerce (loop :for i :below 2 :collect (aref out (+ (* 5 i) j))) '(simple-array double-float (*)))))
           (list (sweep-out "angles" (column 0) 0) (sweep-out "x" (column 2) 1) (sweep-out "y" (column 3) 1)
                 (sweep-out "distances" (column 4) 1))))))
   ;; The same limits as the feet themselves have, below.
   (sweep-entry "a foot followed on an ellipse, the radii and the points scaled"
       (ellipse:held-foot!) 1d-13
       '((-1020 -1020 :refused) (-1000 -520 :limit) (-512 -510 :close) (-400 400 :exact) (510 1020 :limit))
     (lambda (k)
       (let* ((search (ellipse:make-feet-search 44 600))
              (out (make-array 15 :element-type 'double-float :initial-element 0d0)) (reports (indices 9 9 9))
              (status (ellipse:held-foot! search
                                          (doubles 0d0 0d0 (sweep-number 5d0 k) (sweep-number 2d0 k) 0.8775825618903728d0
                                                   0.479425538604203d0)
                                          (sweep-array (doubles 6d0 3d0 1d0 0.5d0 6d0 3d0) k) (doubles 0.3d0 1.2d0 0.5d0)
                                          (indices 1 1 1) 0d0 out reports)))
         (unless (eq status (coalton:coalton ellipse:EllipseSuccess))
           (error "held-foot! returned ~A" status))
         (unless (every #'zerop reports)
           (error "held-foot! found no foot: reports ~S" reports))
         (unless (loop :for i :below 3 :always (<= (aref out (+ (* 5 i) 1)) 1d-11))
           (error "held-foot! enclosed an angle no better than ~S" 1d-11))
         (flet ((column (j) (coerce (loop :for i :below 3 :collect (aref out (+ (* 5 i) j))) '(simple-array double-float (*)))))
           (list (sweep-out "angles" (column 0) 0) (sweep-out "x" (column 2) 1) (sweep-out "y" (column 3) 1)
                 (sweep-out "distances" (column 4) 1))))))
   ;; An ellipse about the origin, its radii and the points scaled: no angle moves. The foot
   ;; equation is a product of two lengths: from 2^510 it cannot be held, and below 2^-510 the
   ;; number added for underflow is most of its error, so that an angle is enclosed loosely or
   ;; not at all. Both are limits.
   (sweep-entry "feet on an ellipse, the radii and the points scaled"
       (ellipse:feet!) 1d-13
       '((-1020 -1020 :refused) (-1000 -512 :limit) (-510 -510 :close) (-400 400 :exact) (510 1020 :limit))
     (lambda (k)
       (sweep-feet #'ellipse:feet! (doubles 0d0 0d0 (sweep-number 5d0 k) (sweep-number 2d0 k) 0.8775825618903728d0 0.479425538604203d0)
                   (sweep-array (doubles 6d0 3d0 1d0 0.5d0 -3d0 7d0) k))))
   ;; The parameter does not move with the scale of the curve and the points, so its derivatives
   ;; move by the scale to the power -1. h is a product of two lengths: from 2^510 it cannot be
   ;; held, and below 2^-520 the number added for underflow is all there is of its bound, so no
   ;; derivative is shown. Both are limits: the derivatives themselves could be held.
   (sweep-entry "derivatives of a foot, the curve and the points scaled"
       (nearest:differentiate!) 1d-13
       '((-1020 -600 :limit) (-520 400 :exact) (510 1000 :limit) (1020 1020 :refused))
     (lambda (k)
       (sweep-derivatives #'nearest:differentiate! (doubles 0d0 0d0 0d0 0d0 1d0 1d0 1d0 1d0)
                          (sweep-array (doubles 0.5d0 0.25d0 0.75d0 3d0 2d0 3.5d0 2.5d0 0.5d0) k)
                          (sweep-array (doubles 1.5d0 4.5d0 0.875d0 1.875d0) k) (doubles 0.5d0 0.25d0) -1 -1)))
   ;; With the knots scaled the parameter moves with them: its derivatives move by the scale, and
   ;; h by the scale to the power -2, with the same two limits at the other ends.
   (sweep-entry "derivatives of a foot, the knots scaled"
       (nearest:differentiate!) 1d-13
       '((-1020 -1020 :refused) (-1000 -510 :limit) (-400 520 :exact) (600 1020 :limit))
     (lambda (k)
       (sweep-derivatives #'nearest:differentiate! (sweep-array (doubles 1d0 1d0 1d0 1d0 2d0 2d0 2d0 2d0) k)
                          (doubles 0.5d0 0.25d0 0.75d0 3d0 2d0 3.5d0 2.5d0 0.5d0)
                          (doubles 1.5d0 4.5d0 0.875d0 1.875d0) (sweep-array (doubles 1.5d0 1.25d0) k) 1 1)))
   (sweep-entry "a basis and what it reads back, the knots scaled"
       (basis:make-basis basis:domain-start basis:domain-end basis:knots) 0d0
       '((-1020 1020 :exact))
     (lambda (k)
       (let ((handle (basis:make-basis 3 (sweep-basis-knots k) 2)))
         (list (sweep-out "domain-start" (basis:domain-start handle) 1)
               (sweep-out "domain-end" (basis:domain-end handle) 1)
               (sweep-out "knots" (basis:knots handle) 1)))))

   ;; The values and the spans do not move with the scale, anywhere in the format.
   (sweep-entry "values of a basis, the knots and the parameters scaled"
       (basis:evaluate! basis:evaluate-batch!) 0d0
       '((-1020 1020 :exact))
     (lambda (k)
       (let* ((handle (basis:make-basis 3 (sweep-basis-knots k) 2))
              (parameters (sweep-array (doubles 2d0 3d0 4d0 6d0) k))
              (single (make-array 4 :element-type 'double-float :initial-element 0d0))
              (spans (make-array 4 :element-type '(unsigned-byte 62) :initial-element 0))
              (batch (make-array 16 :element-type 'double-float :initial-element 0d0)))
         (sweep-need (basis:evaluate! handle (aref parameters 2) 0 single) basis:BasisSuccess)
         (sweep-need (basis:evaluate-batch! handle parameters 0 spans batch) basis:BasisSuccess)
         (list (sweep-out "span" (basis:latest-span handle) 0)
               (sweep-out "values" single 0)
               (sweep-out "spans" spans 0)
               (sweep-out "batch values" batch 0)))))

   ;; A derivative of order m moves by the scale to the power -m. Where the knots are small the
   ;; second one is too large to hold and the call says so; where they are large it is too small
   ;; to be a normal number. The tolerance is for the edge of that: at 2^510 some second
   ;; derivatives are still normal numbers while the quotients they are differences of are not,
   ;; and those come back within a few last places and not exactly, as do the first derivatives
   ;; at 2^1020. That is the underflow term of the contract's bound, seen. With no tolerance
   ;; those two runs are :wrong.
   (sweep-entry "derivatives of a basis, the knots and the parameters scaled"
       (basis:evaluate! basis:evaluate-batch!) 1d-15
       '((-1020 -512 :refused) (-510 400 :exact) (510 1020 :lost))
     (lambda (k)
       (let* ((handle (basis:make-basis 3 (sweep-basis-knots k) 2))
              (parameters (sweep-array (doubles 2d0 3d0 4d0 6d0) k))
              (single (make-array 12 :element-type 'double-float :initial-element 0d0))
              (spans (make-array 4 :element-type '(unsigned-byte 62) :initial-element 0))
              (batch (make-array 48 :element-type 'double-float :initial-element 0d0)))
         (sweep-need (basis:evaluate! handle (aref parameters 2) 2 single) basis:BasisSuccess)
         (sweep-need (basis:evaluate-batch! handle parameters 2 spans batch) basis:BasisSuccess)
         (list (sweep-out "values" (subseq single 0 4) 0)
               (sweep-out "first derivatives" (subseq single 4 8) -1)
               (sweep-out "second derivatives" (subseq single 8 12) -2)
               (sweep-out "spans" spans 0)
               (sweep-out "batch values" (sweep-rows batch 4 0) 0)
               (sweep-out "batch first derivatives" (sweep-rows batch 4 1) -1)
               (sweep-out "batch second derivatives" (sweep-rows batch 4 2) -2)))))

   ;; Every coordinate of a curve moves with its control points. At 2^-1020 some products of a
   ;; weight and a coordinate are below the normal range while their sum is not, and the sum
   ;; comes back within a few last places; at 2^1020 a second derivative is too large to hold.
   (sweep-entry "a curve, its control points scaled"
       (curve:evaluate! curve:evaluate-batch!) 1d-15
       '((-1020 -1020 :close) (-1000 1000 :exact) (1020 1020 :refused))
     (lambda (k)
       (let* ((handle (basis:make-basis 3 (sweep-basis-knots 0) 2))
              (controls (sweep-array (sweep-curve-controls) k))
              (parameters (doubles 2d0 3d0 4d0 6d0))
              (rows (make-array 12 :element-type 'double-float :initial-element 0d0))
              (out (make-array 6 :element-type 'double-float :initial-element 0d0))
              (spans (make-array 4 :element-type '(unsigned-byte 62) :initial-element 0))
              (batch-rows (make-array 48 :element-type 'double-float :initial-element 0d0))
              (batch-out (make-array 24 :element-type 'double-float :initial-element 0d0)))
         (sweep-need (curve:evaluate! handle controls 2 4d0 2 rows out) basis:BasisSuccess)
         (sweep-need (curve:evaluate-batch! handle controls 2 parameters 2 spans batch-rows batch-out) basis:BasisSuccess)
         (list (sweep-out "rows" rows 0) (sweep-out "the point and its derivatives" out 1)
               (sweep-out "batch rows" batch-rows 0) (sweep-out "batch points and derivatives" batch-out 1)))))

   ;; The point does not move with the knots; a derivative of order m moves by the scale to the
   ;; power -m, as the basis's do, and is refused or lost at the same ends of the range.
   (sweep-entry "a curve, its knots and parameters scaled"
       (curve:evaluate! curve:evaluate-batch!) 1d-15
       '((-1020 -510 :refused) (-400 400 :exact) (510 510 :close) (512 1020 :lost))
     (lambda (k)
       (let* ((handle (basis:make-basis 3 (sweep-basis-knots k) 2))
              (controls (sweep-curve-controls))
              (parameters (sweep-array (doubles 2d0 3d0 4d0 6d0) k))
              (rows (make-array 12 :element-type 'double-float :initial-element 0d0))
              (out (make-array 6 :element-type 'double-float :initial-element 0d0))
              (spans (make-array 4 :element-type '(unsigned-byte 62) :initial-element 0))
              (batch-rows (make-array 48 :element-type 'double-float :initial-element 0d0))
              (batch-out (make-array 24 :element-type 'double-float :initial-element 0d0)))
         (sweep-need (curve:evaluate! handle controls 2 (aref parameters 2) 2 rows out) basis:BasisSuccess)
         (sweep-need (curve:evaluate-batch! handle controls 2 parameters 2 spans batch-rows batch-out) basis:BasisSuccess)
         (list (sweep-out "the point" (subseq out 0 2) 0)
               (sweep-out "the first derivative" (subseq out 2 4) -1)
               (sweep-out "the second derivative" (subseq out 4 6) -2)
               (sweep-out "batch points" (sweep-rows batch-out 2 0) 0)
               (sweep-out "batch first derivatives" (sweep-rows batch-out 2 1) -1)
               (sweep-out "batch second derivatives" (sweep-rows batch-out 2 2) -2))))))

   (loop :for i :below 3 :append
    (let ((index i))
     (list
     (sweep-entry (format nil "search point ~D, the coordinates scaled" index)
       (nearest:nearest!) 1d-10 (search-sweep-ranges index nil)
     (lambda (k)
       (sweep-search #'nearest:nearest! index (doubles 0d0 0d0 0d0 0d0 1d0 1d0 1d0 1d0)
                     (sweep-array (doubles 0.5d0 0.25d0 0.75d0 3d0 2d0 3.5d0 2.5d0 0.5d0) k)
                     (sweep-array (doubles 1.5d0 4.5d0 0.25d0 -1d0 3d0 -0.5d0) k) 1d-12 0 1 2 1)))

     (sweep-entry (format nil "search point ~D, the knots scaled" index)
       (nearest:nearest!) 1d-10 (search-sweep-ranges index t)
     (lambda (k)
       (sweep-search #'nearest:nearest! index (sweep-array (doubles 1d0 1d0 1d0 1d0 2d0 2d0 2d0 2d0) k)
                     (doubles 0.5d0 0.25d0 0.75d0 3d0 2d0 3.5d0 2.5d0 0.5d0)
                     (doubles 1.5d0 4.5d0 0.25d0 -1d0 3d0 -0.5d0) (sweep-number #.(expt 2d0 -40) k) 1 0 -1 -1))))))))

;;; ---- The roster against the sources, and its run -------------------------------------------

(defun sweep-member-p (type-text)
  "A member of the family: a function whose type mentions a floating-point number, or whose result is a status."
  (and (search "->" type-text)
       (or (search "F64" type-text)
           (let ((end (search "Status)" type-text :from-end t))) (and end (= end (- (length type-text) 7)))))))

(defun sweep-key (symbol)
  (format nil "~(~A~):~(~A~)" (package-name (symbol-package symbol)) (symbol-name symbol)))

(defun sweep-mentions-p (form symbol)
  (cond ((eq form symbol) t)
        ((consp form) (or (sweep-mentions-p (car form) symbol) (sweep-mentions-p (cdr form) symbol)))
        (t nil)))

(defvar *sweep-left* '() "While remeasuring: the entries whose runs have left what they declare.")

(defun sweep-check-entry (entry)
  "Run one entry across the sweep. Returns its ranges; prints them for an entry still to be declared."
  (destructuring-bind (name covers tolerance declared run source) entry
    (dolist (symbol covers)
      (assert (sweep-mentions-p source symbol) () "~A answers for ~S and does not call it." name symbol))
    (let* ((reference (funcall run 0)) (decisions '())
           (classes (loop :for k :in *sweep-exponents*
                          :collect (multiple-value-bind (class decided) (sweep-class run reference k tolerance)
                                     (unless (eq class :exact) (push (list k class decided) decisions))
                                     (list k class))))
           (segments (sweep-segments classes)))
      (assert (eq :exact (second (assoc 0 classes))) () "~A: two runs at scale 1 differ." name)
      (cond
        ((eq declared :measure)
         (format t "SWEEP-MEASURED ~S~%    ~S~%" name segments)
         (dolist (decision (reverse decisions)) (format t "      ~S~%" decision)))
        (t
         (assert (not (find :wrong classes :key #'second)) ()
                 "~A: a run succeeds with an output that is not its scaled value: ~S." name
                 (find :wrong decisions :key #'second))
         ;; With COALTON_GEOMETRY_SWEEP_REMEASURE set, every entry whose runs have left what it declares is printed, to
         ;; be read and declared anew, and the suite fails at the end: a remeasuring run never passes.
         (if (uiop:getenv "COALTON_GEOMETRY_SWEEP_REMEASURE")
             (unless (equal segments declared)
               (format t "SWEEP-REDECLARE ~S~%    ~S~%" name segments)
               (push name *sweep-left*))
             (assert (equal segments declared) ()
                     "~A: across the sweep the runs are~%    ~S~%and the roster declares~%    ~S" name segments declared))))
      segments)))

(defun sweep-check-small (entry)
  "Run one entry at the scales where its inputs are too small to be normal numbers. Nothing is declared of these
runs but what holds of every run: none may succeed with an output that is neither its scaled value nor one too
small to be normal. Returns the classes, and the least magnitude of an input among the runs that were made; and
prints a run that is merely close, which is a rounding on the way."
  (destructuring-bind (name covers tolerance declared run source) entry
    (declare (ignore covers declared source))
    (let ((*sweep-small* t) (reference (funcall run 0)) (least nil))
      (values
       (loop :for k :in *sweep-small-exponents*
             :collect (let ((*sweep-least* most-positive-double-float))
                        (multiple-value-bind (class decided) (sweep-class run reference k tolerance)
                          (assert (not (eq class :wrong)) ()
                                  "~A: at 2^~D, among the smallest numbers, a run succeeds with an output that is not its scaled value: ~S."
                                  name k decided)
                          (when (eq class :close) (format t "SWEEP-SMALL-CLOSE ~S at 2^~D: ~S~%" name k decided))
                          (unless (eq class :no-input)
                            (setf least (if least (min least *sweep-least*) *sweep-least*)))
                          class)))
       least))))

(defun sweep-starts-at-the-smallest-p (entry)
  "Whether an entry starts where the library's rule says every routine's does: at some scale it runs with an input
that is the smallest number there is. An entry may start above only by name, with a reason."
  (or (assoc (first entry) *sweep-starts-above* :test #'string=)
      (let ((least (nth-value 1 (sweep-check-small entry))))
        (and least (= least least-positive-double-float)))))

(defun run-scale-sweep-tests ()
  (let* ((roster (sweep-roster))
         (inventory (source-inventory #'sweep-member-p))
         (answered (remove-duplicates (loop :for entry :in roster :append (mapcar #'sweep-key (second entry)))
                                      :test #'string=))
         (measured 0) (runs 0))
    (multiple-value-bind (unanswered unknown) (alias-missing inventory answered)
      (assert (null unanswered) () "Calls with floating-point arguments or results that no entry of the sweep answers for: ~S."
              unanswered)
      (assert (null unknown) () "The sweep answers for names that are not such calls: ~S." unknown))
    (assert (equal '("coalton-geometry/new:call!") (alias-missing (cons "coalton-geometry/new:call!" inventory) answered)))
    (setf *sweep-left* '())
    (dolist (entry roster)
      (when (eq (fourth entry) :measure) (incf measured))
      (sweep-check-entry entry)
      (incf runs (length *sweep-exponents*)))
    (assert (null *sweep-left*) () "Remeasured: ~D entries have left what they declare, printed above." (length *sweep-left*))
    ;; Every entry again where its inputs are too small to be normal numbers.
    (let ((tally (make-hash-table)) (reached 0) (above '()))
      (dolist (entry roster)
        (multiple-value-bind (classes least) (sweep-check-small entry)
          (unless (every (lambda (class) (eq class :no-input)) classes) (incf reached))
          (unless (or (assoc (first entry) *sweep-starts-above* :test #'string=)
                      (and least (= least least-positive-double-float)))
            (push (list (first entry) least) above))
          (dolist (class classes) (incf (gethash class tally 0)))))
      ;; The rule: every entry starts at the smallest number there is, or is named with its reason.
      (assert (null above) ()
              "Entries of the sweep that do not start at the smallest number there is, with the least input each reached:~%~{    ~S~%~}"
              (reverse above))
      (dolist (named *sweep-starts-above*)
        (assert (find (car named) roster :key #'first :test #'string=) () "~S is excused from starting at the smallest number and is no entry." (car named))
        (assert (and (stringp (cdr named)) (> (length (cdr named)) 20)) () "~S is excused with no reason." (car named)))
      ;; Controls: an entry whose numbers have too many places to reach the smallest is refused, and so is one whose
      ;; least number is always two of the smallest; one that reaches it is not.
      (assert (not (sweep-starts-at-the-smallest-p
                    (sweep-entry "a control with too many places" () 1d-15 '()
                      (lambda (k) (list (sweep-out "a number" (sweep-number 0.3d0 k) 1)))))))
      (assert (sweep-starts-at-the-smallest-p
               (sweep-entry "a control that reaches it" () 1d-15 '()
                 (lambda (k) (list (sweep-out "a number" (sweep-number 0.75d0 k) 1) (sweep-out "another" (sweep-number 0.25d0 k) 1))))))
      (format t "SCALE-SWEEP-SMALL entries=~D reached=~D~{ ~(~A~)=~D~}~%" (length roster) reached
              (loop :for class :in '(:exact :close :looser :lost :refused :limit :no-input)
                    :when (gethash class tally) :append (list class (gethash class tally)))))
    ;; Control: an entry that answers for a call its run does not make is refused.
    (assert (handler-case
                (progn (sweep-check-entry
                        (sweep-entry "a control" (sweep-number sweep-array) 1d-15 '((-1020 1020 :exact))
                          (lambda (k) (list (sweep-out "a number" (sweep-number 3d0 k) 1)))))
                       nil)
              (error () t))
            () "An entry answered for a call it does not make.")
    ;; Controls for the classes: a value off its scaled value, a value the format cannot hold, a
    ;; refusal, and a bound that came out larger are each put in their class.
    (flet ((classes (run) (mapcar #'second (loop :with reference := (funcall run 0)
                                                 :for k :in '(0 100 1000)
                                                 :collect (list k (sweep-class run reference k 1d-12))))))
      (assert (equal '(:exact :exact :exact) (classes (lambda (k) (list (sweep-out "v" (sweep-number 3d0 k) 1))))))
      (assert (equal '(:exact :wrong :wrong)
                     (classes (lambda (k) (list (sweep-out "v" (if (zerop k) 3d0 (* 1.5d0 (sweep-number 3d0 k))) 1))))))
      (assert (equal '(:exact :close :close)
                     (classes (lambda (k) (list (sweep-out "v" (if (zerop k) 3d0 (* (+ 1d0 1d-14) (sweep-number 3d0 k))) 1))))))
      (assert (equal '(:exact :exact :lost) (classes (lambda (k) (list (sweep-out "v" (if (= k 1000) 0d0 (sweep-number 3d0 (* 2 k))) 2))))))
      (assert (equal '(:exact :exact :wrong)
                     (classes (lambda (k) (list (sweep-out "v" (if (= k 1000) sb-ext:double-float-positive-infinity
                                                                 (sweep-number 3d0 k))
                                                           1))))))
      (assert (equal '(:exact :limit :limit) (classes (lambda (k) (if (zerop k) (list (sweep-out "v" 3d0 1)) (error "no"))))))
      (assert (equal '(:exact :limit :refused) (classes (lambda (k) (if (zerop k) (list (sweep-out "v" 3d0 2)) (error "no"))))))
      (assert (equal '(:exact :looser :looser)
                     (classes (lambda (k) (list (sweep-out "v" (if (zerop k) 3d0 sb-ext:double-float-positive-infinity) 2
                                                           :kind :bound))))))
      (assert (equal '(:exact :close :wrong)
                     (classes (lambda (k) (list (sweep-out "v" (if (zerop k) (doubles 3d0 1d-20)
                                                                 (doubles (sweep-number 3d0 k)
                                                                          (if (= k 100) 0d0 (sweep-number 1d0 k))))
                                                           1))))))
      (assert (equal '(:exact :looser :looser)
                     (classes (lambda (k) (list (sweep-out "v" (if (zerop k) 3d0 (* 4d0 (sweep-number 3d0 k))) 1 :kind :bound))))))
      (assert (equal '(:exact :wrong :wrong)
                     (classes (lambda (k) (list (sweep-out "v" (if (zerop k) 3d0 (* 0.5d0 (sweep-number 3d0 k))) 1 :kind :bound))))))
      (assert (equal '(:exact :exact :no-input) (classes (lambda (k) (list (sweep-out "v" (sweep-number 1d10 (* 2 k)) 2)))))))
    (format t "SCALE-SWEEP-~A entries=~D calls=~D runs=~D~%" (if (zerop measured) "PASS" "MEASURED") (length roster)
            (length answered) runs)))
