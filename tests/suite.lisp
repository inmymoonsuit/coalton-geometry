(in-package #:coalton-geometry/tests)

(defparameter *tests*
  '(run-representation-tests
    run-spline-basis-tests
    run-spline-curve-tests
    exact-nearest-reference-tests
    run-spline-nearest-tests
    run-foot-derivative-tests
    run-conic-ellipse-tests
    run-held-foot-tests
    run-angle-derivative-tests
    run-ellipse-shape-tests
    run-conic-parabola-tests
    run-spline-end-tests
    run-rotation-tests
    run-rotation-jacobian-tests
    run-rotation-twist-tests
    run-measure-tests
    run-measure-angle-tests
    run-surface-tests
    run-surface-size-tests
    run-aliasing-tests
    run-scale-sweep-tests
    run-test-name-tests
    run-package-tests)
  "Every check of the library after the allocation control, in the order they run.")

(defun chosen-tests ()
  "The members of *tests* named in COALTON_GEOMETRY_TESTS, separated by commas, or nil where it is not set. A name that is no member is an error: a run that silently skipped what was asked for would pass for the wrong reason."
  (let ((asked (uiop:getenv "COALTON_GEOMETRY_TESTS")))
    (when (and asked (string/= asked ""))
      (mapcar (lambda (name)
                (or (find (string-trim " " name) *tests* :test #'string-equal)
                    (error "COALTON_GEOMETRY_TESTS names ~S, which is no test of the suite." name)))
              (uiop:split-string asked :separator ",")))))

(defun run-tests ()
  "Every check of the library, or, where COALTON_GEOMETRY_TESTS names some, the allocation control and those alone. Only the whole suite prints TESTS-PASS. Run through scripts/check.ps1, which pauses the finalizer for the measurements."
  (let ((chosen (chosen-tests)))
    (allocation-control-test)
    (dolist (test (or chosen *tests*))
      (funcall test))
    (if chosen
        (format t "TESTS-CHOSEN-PASS ~D of ~D~%" (length chosen) (length *tests*))
        (format t "TESTS-PASS~%"))))
