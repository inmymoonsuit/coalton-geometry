;;;; The surface module against docs/surface.md, as far as its second pass goes: every call in the general
;;;; position and in the plane, at ordinary sizes, against the same answer worked in rational numbers with each root
;;;; enclosed to 2^-200; every report at a place known by hand; refusals; and batches. The tolerance here is a
;;;; blocking one, 2^-44 of the size of the problem; the bounds of the contract come with the last pass.

(in-package #:coalton-geometry/tests)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (sb-ext:add-package-local-nickname "SURFACE" "COALTON-GEOMETRY/SURFACE")
  (sb-ext:add-package-local-nickname "SC" "COALTON-GEOMETRY/TESTS/SURFACE-CALLERS"))

(defun surface-root (q)
  "The root of a rational that is not below zero, to 2^-200 of itself."
  (iv-middle (iv-sqrt (iv q))))

(defun surface-run (call inputs count)
  (let ((out (basis-sentinel (* 7 count))) (reports (rotation-reports count)))
    (assert (= 0 (apply call (append inputs (list out reports)))))
    (values out reports)))

(defun surface-frame (point origin direction)
  "A point about an axis, in rationals: its height along the axis from the origin, its distance from the axis, the
unit vector of the axis, and the unit vector from the axis to the point, or nil for a point on the axis."
  ;; The part across the axis is taken with no root in it, so that a point on the axis has exactly none.
  (let* ((square (exact-dot direction direction)) (long (surface-root square))
         (unit (mapcar (lambda (v) (/ v long)) direction))
         (offset (mapcar #'- point origin)) (step (/ (exact-dot offset direction) square)) (height (* step long))
         (across (mapcar (lambda (r d) (- r (* step d))) offset direction))
         (radial (surface-root (exact-dot across across))))
    (values height radial unit (unless (zerop radial) (mapcar (lambda (a) (/ a radial)) across)))))

(defun surface-hold (label i out reports wanted-report wanted scale)
  "The seven numbers of answer i against a list of seven, of which nil is a place written as not a number."
  (assert (= (aref reports i) wanted-report) () "~A, ~D: report ~D, and ~D was to be." label i (aref reports i) wanted-report)
  (loop :for exact :in wanted :for k :from 0
        :for written := (aref out (+ (* 7 i) k))
        :do (if exact
                (assert (and (basis-finite-p written) (<= (abs (- (rational written) exact)) (* (expt 2 -44) scale))) ()
                        "~A, ~D, place ~D: ~S is written and ~S is its value." label i k written (float exact 1d0))
                (assert (/= written written) () "~A, ~D, place ~D: ~S is written where no number is." label i k written))))

(defun surface-scale (&rest arrays)
  (1+ (reduce #'max (mapcar (lambda (array) (reduce #'max array :key (lambda (x) (abs (rational x))))) arrays))))

(defun surface-sphere-wanted (point sphere)
  (let* ((centre (subseq sphere 0 3)) (radius (fourth sphere)) (offset (mapcar #'- point centre))
         (long (surface-root (exact-dot offset offset))) (normal (mapcar (lambda (r) (/ r long)) offset)))
    (append (list (- long radius)) (mapcar (lambda (c n) (+ c (* radius n))) centre normal) normal)))

(defun surface-cylinder-wanted (point cylinder)
  (multiple-value-bind (height radial unit out) (surface-frame point (subseq cylinder 0 3) (subseq cylinder 3 6))
    (let ((radius (seventh cylinder)))
      (append (list (- radial radius))
              (mapcar (lambda (p u e) (+ p (* height u) (* radius e))) (subseq cylinder 0 3) unit out)
              out))))

(defun surface-cone-wanted (point cone)
  "The seven numbers and the report: the apex is nearest where the point is not ahead of it along the cone's side."
  (multiple-value-bind (height radial unit out) (surface-frame point (subseq cone 0 3) (subseq cone 3 6))
    (let* ((pair (surface-root (+ (expt (seventh cone) 2) (expt (eighth cone) 2))))
           (c (/ (seventh cone) pair)) (s (/ (eighth cone) pair))
           (along (+ (* c height) (* s radial))) (apex (subseq cone 0 3)))
      (if (<= along 0)
          (values (append (list (surface-root (+ (* height height) (* radial radial)))) apex (list nil nil nil))
                  surface:surface-at-apex)
          (values (append (list (- (* c radial) (* s height)))
                          (mapcar (lambda (p u e) (+ p (* along (+ (* c u) (* s e))))) apex unit out)
                          (mapcar (lambda (u e) (- (* c e) (* s u))) unit out))
                  surface:surface-given)))))

(defun surface-circle-wanted (point circle)
  (multiple-value-bind (height radial unit out) (surface-frame point (subseq circle 0 3) (subseq circle 3 6))
    (declare (ignore height radial unit))
    (let* ((radius (seventh circle)) (nearest (mapcar (lambda (p e) (+ p (* radius e))) (subseq circle 0 3) out))
           (from (mapcar #'- point nearest)) (long (surface-root (exact-dot from from))))
      (append (list long) nearest (mapcar (lambda (f) (/ f long)) from)))))

(defun surface-flat-p (out)
  "Every third number written of a point and of a direction is zero exactly, or is not a number."
  (loop :for k :in '(3 6) :always (let ((z (aref out k))) (or (/= z z) (zerop z)))))

(defun surface-general-tests (flat)
  "Every call at 300 problems of ordinary size in the general position. With FLAT, every third number given is zero,
but of a circle's normal, which is then along the third axis: and every third number written is zero exactly."
  (let ((given 0) (apexes 0))
    (dotimes (problem 300)
      (let* ((point (measure-triple 8d0 flat)) (origin (measure-triple 8d0 flat)) (direction (measure-triple 3d0 flat))
             (upright (if flat (list 0d0 0d0 (+ 0.5d0 (abs (measure-number 3d0)))) direction))
             (radius (abs (measure-number 5d0)))
             (angle (* 1.5d0 (/ (1+ (basis-random 99)) 100d0)))
             (points (measure-array (list point)))
             (rational-point (mapcar #'rational point)))
        (assert (notevery #'zerop direction))
        ;; A sphere.
        (let ((spheres (measure-array (list origin (list radius)))))
          (multiple-value-bind (out reports) (surface-run #'sc:point-sphere-code (list points spheres) 1)
            (surface-hold "a sphere" 0 out reports surface:surface-given
                          (surface-sphere-wanted rational-point (rationals-of spheres 0 4)) (surface-scale points spheres))
            (when flat (assert (surface-flat-p out) () "A sphere of the plane: ~S." out))
            (incf given)))
        ;; A cylinder.
        (let ((cylinders (measure-array (list origin direction (list radius)))))
          (multiple-value-bind (out reports) (surface-run #'sc:point-cylinder-code (list points cylinders) 1)
            (surface-hold "a cylinder" 0 out reports surface:surface-given
                          (surface-cylinder-wanted rational-point (rationals-of cylinders 0 7)) (surface-scale points cylinders))
            (when flat (assert (surface-flat-p out) () "A cylinder of the plane: ~S." out))
            (incf given)))
        ;; A cone.
        (let ((cones (measure-array (list origin direction (list (cos angle) (sin angle))))))
          (multiple-value-bind (wanted report) (surface-cone-wanted rational-point (rationals-of cones 0 8))
            (multiple-value-bind (out reports) (surface-run #'sc:point-cone-code (list points cones) 1)
              (surface-hold "a cone" 0 out reports report wanted (surface-scale points cones))
              (when flat (assert (surface-flat-p out) () "A cone of the plane: ~S." out))
              (if (= report surface:surface-given) (incf given) (incf apexes)))))
        ;; A circle.
        (let ((circles (measure-array (list origin upright (list radius)))))
          (multiple-value-bind (out reports) (surface-run #'sc:point-circle-code (list points circles) 1)
            (surface-hold "a circle" 0 out reports surface:surface-given
                          (surface-circle-wanted rational-point (rationals-of circles 0 7)) (surface-scale points circles))
            (when flat (assert (surface-flat-p out) () "A circle of the plane: ~S." out))
            (incf given)))))
    (assert (and (> given 1000) (> apexes 10)) () "The general position: ~D given, ~D at an apex." given apexes)
    (format t "SURFACE-~A-PASS given=~D at-an-apex=~D~%" (if flat "PLANE" "GENERAL") given apexes)))

;;; ---- The places with no single answer, and what is no surface ----------------------------------

(defun surface-shape (label call point surface report wanted)
  "One point against one surface: its report and its seven places, of which nil is one written as not a number."
  (multiple-value-bind (out reports) (surface-run call (list (apply #'doubles point) (apply #'doubles surface)) 1)
    (surface-hold label 0 out reports report wanted 1)))

(defun surface-shape-tests ()
  (let ((none '(nil nil nil nil nil nil nil)) (root-two (surface-root 2)))
    (flet ((alone (distance) (cons distance '(nil nil nil nil nil nil))))
      ;; A sphere: its centre; a radius of nothing, which is a point; a radius below nothing.
      (surface-shape "a sphere's centre" #'sc:point-sphere-code '(1d0 2d0 3d0) '(1d0 2d0 3d0 2d0) surface:surface-many-nearest (alone -2))
      (surface-shape "a sphere of nothing" #'sc:point-sphere-code '(4d0 2d0 3d0) '(1d0 2d0 3d0 0d0) surface:surface-given '(3 1 2 3 1 0 0))
      (surface-shape "a sphere of nothing, at it" #'sc:point-sphere-code '(1d0 2d0 3d0) '(1d0 2d0 3d0 0d0) surface:surface-many-nearest (alone 0))
      (surface-shape "a sphere of less than nothing" #'sc:point-sphere-code '(4d0 2d0 3d0) '(1d0 2d0 3d0 -1d0) surface:surface-no-surface none)
      ;; A cylinder: a point of its axis, and the axis's own point; no axis; a radius below nothing; a radius of nothing.
      (surface-shape "a cylinder's axis" #'sc:point-cylinder-code '(1d0 2d0 8d0) '(1d0 2d0 3d0 0d0 0d0 3d0 2d0) surface:surface-many-nearest (alone -2))
      (surface-shape "a cylinder's own point" #'sc:point-cylinder-code '(1d0 2d0 3d0) '(1d0 2d0 3d0 0d0 0d0 3d0 2d0) surface:surface-many-nearest (alone -2))
      (surface-shape "a cylinder behind its point" #'sc:point-cylinder-code '(1d0 2d0 -8d0) '(1d0 2d0 3d0 0d0 0d0 3d0 2d0) surface:surface-many-nearest (alone -2))
      (surface-shape "a cylinder of no axis" #'sc:point-cylinder-code '(1d0 2d0 8d0) '(1d0 2d0 3d0 0d0 0d0 0d0 2d0) surface:surface-no-direction none)
      (surface-shape "a cylinder of less than nothing" #'sc:point-cylinder-code '(5d0 2d0 8d0) '(1d0 2d0 3d0 0d0 0d0 3d0 -2d0) surface:surface-no-surface none)
      (surface-shape "a cylinder of nothing" #'sc:point-cylinder-code '(5d0 2d0 8d0) '(1d0 2d0 3d0 0d0 0d0 3d0 0d0) surface:surface-given '(4 1 2 8 1 0 0))
      (surface-shape "a cylinder of nothing, on it" #'sc:point-cylinder-code '(1d0 2d0 8d0) '(1d0 2d0 3d0 0d0 0d0 3d0 0d0) surface:surface-many-nearest (alone 0))
      ;; A cone of half a right angle about the third axis from (1, 2, 3). Inside on its axis; its apex; behind it,
      ;; on the axis and off it; where the point is level with the apex along the cone's side; an axis reversed.
      (let ((cone '(1d0 2d0 3d0 0d0 0d0 2d0 3d0 3d0)))
        (surface-shape "a cone's axis inside" #'sc:point-cone-code '(1d0 2d0 7d0) cone surface:surface-many-nearest (alone (* -2 root-two)))
        (surface-shape "a cone's apex" #'sc:point-cone-code '(1d0 2d0 3d0) cone surface:surface-at-apex '(0 1 2 3 nil nil nil))
        (surface-shape "behind a cone on its axis" #'sc:point-cone-code '(1d0 2d0 -1d0) cone surface:surface-at-apex '(4 1 2 3 nil nil nil))
        (surface-shape "behind a cone off its axis" #'sc:point-cone-code '(4d0 2d0 -1d0) cone surface:surface-at-apex '(5 1 2 3 nil nil nil))
        (surface-shape "level with a cone's apex" #'sc:point-cone-code '(2d0 2d0 2d0) cone surface:surface-at-apex (list root-two 1 2 3 nil nil nil))
        (surface-shape "inside a cone" #'sc:point-cone-code '(2d0 2d0 6d0) cone surface:surface-given
                       (list (- root-two) 3 2 5 (/ root-two 2) 0 (- (/ root-two 2))))
        (surface-shape "a cone turned over" #'sc:point-cone-code '(1d0 2d0 -1d0) '(1d0 2d0 3d0 0d0 0d0 -2d0 3d0 3d0)
                       surface:surface-many-nearest (alone (* -2 root-two))))
      (surface-shape "a cone of no axis" #'sc:point-cone-code '(1d0 2d0 7d0) '(1d0 2d0 3d0 0d0 0d0 0d0 3d0 3d0) surface:surface-no-direction none)
      (dolist (pair '((0d0 1d0) (1d0 0d0) (-0.6d0 0.8d0) (0.6d0 -0.8d0) (0d0 0d0)))
        (surface-shape "a cone of no angle" #'sc:point-cone-code '(1d0 2d0 7d0) (append '(1d0 2d0 3d0 0d0 0d0 2d0) pair)
                       surface:surface-no-surface none))
      ;; A circle of radius 2 about (1, 2, 3) across the third axis: its axis and its centre; a point of it; no
      ;; normal; a radius below nothing; and a radius of nothing, which is a point.
      (surface-shape "a circle's axis" #'sc:point-circle-code '(1d0 2d0 6d0) '(1d0 2d0 3d0 0d0 0d0 5d0 2d0) surface:surface-many-nearest
                     (alone (surface-root 13)))
      (surface-shape "a circle's centre" #'sc:point-circle-code '(1d0 2d0 3d0) '(1d0 2d0 3d0 0d0 0d0 5d0 2d0) surface:surface-many-nearest (alone 2))
      (surface-shape "a point of a circle" #'sc:point-circle-code '(1d0 4d0 3d0) '(1d0 2d0 3d0 0d0 0d0 5d0 2d0) surface:surface-on-curve
                     '(0 1 4 3 nil nil nil))
      (surface-shape "inside a circle" #'sc:point-circle-code '(1d0 3d0 3d0) '(1d0 2d0 3d0 0d0 0d0 5d0 2d0) surface:surface-given
                     '(1 1 4 3 0 -1 0))
      (surface-shape "a circle of no normal" #'sc:point-circle-code '(1d0 2d0 6d0) '(1d0 2d0 3d0 0d0 0d0 0d0 2d0) surface:surface-no-direction none)
      (surface-shape "a circle of less than nothing" #'sc:point-circle-code '(1d0 2d0 6d0) '(1d0 2d0 3d0 0d0 0d0 5d0 -2d0) surface:surface-no-surface none)
      (surface-shape "a circle of nothing" #'sc:point-circle-code '(4d0 2d0 7d0) '(1d0 2d0 3d0 0d0 0d0 5d0 0d0) surface:surface-given
                     '(5 1 2 3 3/5 0 4/5))
      (surface-shape "a circle of nothing, on its axis" #'sc:point-circle-code '(1d0 2d0 7d0) '(1d0 2d0 3d0 0d0 0d0 5d0 0d0) surface:surface-given
                     '(4 1 2 3 0 0 1))
      (surface-shape "a circle of nothing, at it" #'sc:point-circle-code '(1d0 2d0 3d0) '(1d0 2d0 3d0 0d0 0d0 5d0 0d0) surface:surface-on-curve
                     '(0 1 2 3 nil nil nil))
      ;; An offset too large to hold, from each.
      (let ((far most-positive-double-float))
        (surface-shape "a sphere too far" #'sc:point-sphere-code (list far 0d0 0d0) (list (- far) 0d0 0d0 1d0) surface:surface-not-held none)
        (surface-shape "a cylinder too far" #'sc:point-cylinder-code (list far 0d0 0d0) (list (- far) 0d0 0d0 0d0 0d0 1d0 1d0) surface:surface-not-held none)
        (surface-shape "a cone too far" #'sc:point-cone-code (list far 0d0 0d0) (list (- far) 0d0 0d0 0d0 0d0 1d0 3d0 3d0) surface:surface-not-held none)
        (surface-shape "a circle too far" #'sc:point-circle-code (list far 0d0 0d0) (list (- far) 0d0 0d0 0d0 0d0 1d0 1d0) surface:surface-not-held none))))
  (format t "SURFACE-SHAPES-PASS~%"))

(defun surface-refusal-tests ()
  "A status that is not success writes nothing, into the answers or the reports."
  (dolist (entry (list (list #'sc:point-sphere-code '(1d0 2d0 3d0) '(0d0 0d0 0d0 2d0))
                       (list #'sc:point-cylinder-code '(1d0 2d0 3d0) '(0d0 0d0 0d0 1d0 1d0 0d0 2d0))
                       (list #'sc:point-cone-code '(1d0 2d0 3d0) '(0d0 0d0 0d0 1d0 1d0 0d0 0.8d0 0.6d0))
                       (list #'sc:point-circle-code '(1d0 2d0 3d0) '(0d0 0d0 0d0 1d0 1d0 0d0 2d0))))
    (destructuring-bind (call point surface) entry
      (flet ((refused (wanted points surfaces out-length report-length)
               (let ((out (basis-sentinel out-length)) (reports (rotation-reports report-length)))
                 (assert (= wanted (funcall call points surfaces out reports)) () "~S and ~S: not status ~D." points surfaces wanted)
                 (assert (and (basis-untouched-p out) (every (lambda (r) (= r 99)) reports)) () "A refusal wrote: ~S ~S." out reports))))
        (let ((points (apply #'doubles point)) (surfaces (apply #'doubles surface)))
          ;; Sizes: a point short, a surface short, an answer short, a report too many, and nothing at all is a success.
          (refused 1 (subseq points 0 2) surfaces 7 1)
          (refused 1 points (subseq surfaces 1) 7 1)
          (refused 1 points surfaces 6 1)
          (refused 1 points surfaces 7 2)
          (assert (= 0 (funcall call (doubles) (doubles) (doubles) (indices))))
          ;; A number that is not finite, in every place of either.
          (dolist (bad (list sb-ext:double-float-positive-infinity sb-ext:double-float-negative-infinity
                             (- sb-ext:double-float-positive-infinity sb-ext:double-float-positive-infinity)))
            (dotimes (k (length points))
              (let ((spoiled (copy-seq points))) (setf (aref spoiled k) bad) (refused 2 spoiled surfaces 7 1)))
            (dotimes (k (length surfaces))
              (let ((spoiled (copy-seq surfaces))) (setf (aref spoiled k) bad) (refused 2 points spoiled 7 1))))))))
  (format t "SURFACE-REFUSALS-PASS~%"))

(defun surface-batch-tests ()
  "Many points in one call are each what it is alone, bit for bit, whatever its neighbours' reports."
  (dolist (entry (list (list #'sc:point-sphere-code
                             '((5d0 0d0 1d0) (1d0 2d0 3d0) (4d0 2d0 3d0) (0.5d0 -3d0 2d0))
                             '((0d0 0d0 0d0 2d0) (1d0 2d0 3d0 2d0) (1d0 2d0 3d0 -1d0) (1d0 1d0 1d0 0.75d0)))
                       (list #'sc:point-cylinder-code
                             '((5d0 0d0 1d0) (1d0 2d0 8d0) (4d0 2d0 3d0) (0.5d0 -3d0 2d0) (1d0 1d0 1d0))
                             '((0d0 0d0 0d0 1d0 2d0 2d0 2d0) (1d0 2d0 3d0 0d0 0d0 3d0 2d0) (1d0 2d0 3d0 0d0 0d0 0d0 1d0)
                               (1d0 1d0 1d0 3d0 -1d0 0.5d0 0.75d0) (0d0 0d0 0d0 1d0 0d0 0d0 -1d0)))
                       (list #'sc:point-cone-code
                             '((5d0 0d0 1d0) (1d0 2d0 7d0) (1d0 2d0 -1d0) (0.5d0 -3d0 2d0) (1d0 1d0 1d0))
                             '((0d0 0d0 0d0 1d0 2d0 2d0 0.8d0 0.6d0) (1d0 2d0 3d0 0d0 0d0 2d0 3d0 3d0) (1d0 2d0 3d0 0d0 0d0 2d0 3d0 3d0)
                               (1d0 1d0 1d0 3d0 -1d0 0.5d0 0.28d0 0.96d0) (0d0 0d0 0d0 1d0 0d0 0d0 0d0 1d0)))
                       (list #'sc:point-circle-code
                             '((5d0 0d0 1d0) (1d0 2d0 6d0) (1d0 4d0 3d0) (0.5d0 -3d0 2d0) (1d0 1d0 1d0))
                             '((0d0 0d0 0d0 1d0 2d0 2d0 2d0) (1d0 2d0 3d0 0d0 0d0 5d0 2d0) (1d0 2d0 3d0 0d0 0d0 5d0 2d0)
                               (1d0 1d0 1d0 3d0 -1d0 0.5d0 0.75d0) (0d0 0d0 0d0 0d0 0d0 0d0 1d0)))))
    (destructuring-bind (call points surfaces) entry
      (let ((count (length points)) (kinds '()))
        (multiple-value-bind (out reports) (surface-run call (list (measure-array points) (measure-array surfaces)) count)
          (loop :for point :in points :for surface :in surfaces :for i :from 0
                :do (multiple-value-bind (one report) (surface-run call (list (apply #'doubles point) (apply #'doubles surface)) 1)
                      (assert (and (same-bits-p one (subseq out (* 7 i) (* 7 (1+ i)))) (= (aref report 0) (aref reports i))) ()
                              "In a batch, answer ~D is ~S under ~D, and alone ~S under ~D." i (subseq out (* 7 i) (* 7 (1+ i)))
                              (aref reports i) one (aref report 0))
                      (pushnew (aref report 0) kinds)))
          (assert (>= (length kinds) 3) () "A batch of one kind of answer: ~S." kinds)))))
  (format t "SURFACE-BATCH-PASS~%"))

(defun surface-known-tests ()
  "Answers known by hand: a point on an axis of coordinates from each surface."
  ;; A sphere of radius 2 about the origin, and a point 5 along x: 3 outside, nearest (2, 0, 0), normal x.
  (multiple-value-bind (out reports) (surface-run #'sc:point-sphere-code (list (doubles 5d0 0d0 0d0) (doubles 0d0 0d0 0d0 2d0)) 1)
    (surface-hold "a sphere by hand" 0 out reports surface:surface-given '(3 2 0 0 1 0 0) 1))
  ;; A cylinder of radius 2 about z, and a point at (0, 1, 7): 1 inside, nearest (0, 2, 7), normal y.
  (multiple-value-bind (out reports)
      (surface-run #'sc:point-cylinder-code (list (doubles 0d0 1d0 7d0) (doubles 0d0 0d0 0d0 0d0 0d0 3d0 2d0)) 1)
    (surface-hold "a cylinder by hand" 0 out reports surface:surface-given '(-1 0 2 7 0 1 0) 1))
  ;; A cone of half a right angle about z from the origin, given by a pair of any length: the point (2, 0, 0) is
  ;; root 2 outside, nearest (1, 0, 1), normal (1, 0, -1) over root 2.
  (multiple-value-bind (out reports)
      (surface-run #'sc:point-cone-code (list (doubles 2d0 0d0 0d0) (doubles 0d0 0d0 0d0 0d0 0d0 1d0 3d0 3d0)) 1)
    (let ((root (surface-root 2)))
      (surface-hold "a cone by hand" 0 out reports surface:surface-given (list root 1 0 1 (/ root 2) 0 (- (/ root 2))) 1)))
  ;; Behind that cone's apex, the apex is nearest: (0, 0, -3) is 3 from it.
  (multiple-value-bind (out reports)
      (surface-run #'sc:point-cone-code (list (doubles 0d0 0d0 -3d0) (doubles 0d0 0d0 0d0 0d0 0d0 1d0 3d0 3d0)) 1)
    (surface-hold "behind a cone" 0 out reports surface:surface-at-apex '(3 0 0 0 nil nil nil) 1))
  ;; A circle of radius 2 about z in the plane z = 0, and the point (5, 0, 4): 5 from (2, 0, 0), along (3, 0, 4) / 5.
  (multiple-value-bind (out reports)
      (surface-run #'sc:point-circle-code (list (doubles 5d0 0d0 4d0) (doubles 0d0 0d0 0d0 0d0 0d0 1d0 2d0)) 1)
    (surface-hold "a circle by hand" 0 out reports surface:surface-given '(5 2 0 0 3/5 0 4/5) 1))
  (format t "SURFACE-KNOWN-PASS~%"))

(defun run-surface-tests ()
  (surface-known-tests)
  (surface-general-tests nil)
  (surface-general-tests t)
  (surface-shape-tests)
  (surface-refusal-tests)
  (surface-batch-tests)
  (format t "SURFACE-PASS~%"))
