;;;; The surface module against docs/surface.md, as far as its first pass goes: every call in the general position,
;;;; at ordinary sizes, against the same answer worked in rational numbers with each root enclosed to 2^-200. The
;;;; tolerance here is a blocking one, 2^-44 of the size of the problem; the bounds of the contract come with the
;;;; last pass, and the places with no single answer with the second.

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
  (let* ((unit (let ((long (surface-root (exact-dot direction direction)))) (mapcar (lambda (v) (/ v long)) direction)))
         (offset (mapcar #'- point origin)) (height (exact-dot offset unit))
         (across (mapcar (lambda (r u) (- r (* height u))) offset unit))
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

(defun surface-general-tests ()
  "Every call at 300 problems of ordinary size in the general position."
  (let ((given 0) (apexes 0))
    (dotimes (problem 300)
      (let* ((point (measure-triple 8d0)) (origin (measure-triple 8d0)) (direction (measure-triple 3d0))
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
            (incf given)))
        ;; A cylinder.
        (let ((cylinders (measure-array (list origin direction (list radius)))))
          (multiple-value-bind (out reports) (surface-run #'sc:point-cylinder-code (list points cylinders) 1)
            (surface-hold "a cylinder" 0 out reports surface:surface-given
                          (surface-cylinder-wanted rational-point (rationals-of cylinders 0 7)) (surface-scale points cylinders))
            (incf given)))
        ;; A cone.
        (let ((cones (measure-array (list origin direction (list (cos angle) (sin angle))))))
          (multiple-value-bind (wanted report) (surface-cone-wanted rational-point (rationals-of cones 0 8))
            (multiple-value-bind (out reports) (surface-run #'sc:point-cone-code (list points cones) 1)
              (surface-hold "a cone" 0 out reports report wanted (surface-scale points cones))
              (if (= report surface:surface-given) (incf given) (incf apexes)))))
        ;; A circle.
        (let ((circles (measure-array (list origin direction (list radius)))))
          (multiple-value-bind (out reports) (surface-run #'sc:point-circle-code (list points circles) 1)
            (surface-hold "a circle" 0 out reports surface:surface-given
                          (surface-circle-wanted rational-point (rationals-of circles 0 7)) (surface-scale points circles))
            (incf given)))))
    (assert (and (> given 1000) (> apexes 10)) () "The general position: ~D given, ~D at an apex." given apexes)
    (format t "SURFACE-GENERAL-PASS given=~D at-an-apex=~D~%" given apexes)))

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
  (surface-general-tests)
  (format t "SURFACE-PASS~%"))
