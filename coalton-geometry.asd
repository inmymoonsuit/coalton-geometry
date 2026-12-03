(asdf:defsystem "coalton-geometry"
  :description "A general-purpose geometry library in Coalton: B-spline basis functions and curves with their derivatives, and the nearest parameter of a curve to a point with its derivatives, the feet of a point on an ellipse and its shape at an angle, a parabola by its focus and vertex, and rotations of space as unit quaternions. See ROADMAP.md for what follows."
  :version "0.16.5"
  :license "MIT"
  :defsystem-depends-on ("coalton-asdf")
  :depends-on ("coalton")
  :in-order-to ((asdf:test-op (asdf:test-op "coalton-geometry/tests")))
  :around-compile
  (lambda (compile)
    (let ((sb-ext:*derive-function-types* t)
          (sb-ext:*block-compile-default* :specified))
      (funcall compile)))
  ;; A module is added here as a :ct-file once it has a contract and a consumer, and the two
  ;; rosters then read it from the sources.
  :components ((:module "src" :serial t
                :components ((:ct-file "scaled") (:ct-file "vectors") (:ct-file "turns")
                             (:module "spline" :serial t
                              :components ((:ct-file "basis") (:ct-file "curve") (:ct-file "nearest")))
                             (:module "conic" :serial t
                              :components ((:ct-file "ellipse") (:ct-file "parabola")))
                             (:ct-file "rotation") (:ct-file "measure") (:ct-file "surface")))))

(asdf:defsystem "coalton-geometry/tests"
  :description "Each module against its contract, the two rosters over every exported call, and how a point can be stored, measured."
  :depends-on ("coalton-geometry")
  :serial t
  :around-compile
  (lambda (compile)
    (let ((sb-ext:*derive-function-types* t)
          (sb-ext:*block-compile-default* :specified))
      (funcall compile)))
  :components ((:module "tests" :serial t
                :components ((:file "support")
                             (:ct-file "representation-subject") (:ct-file "representation-callers")
                             (:file "representation")
                             (:ct-file "spline-basis-callers") (:file "spline-basis")
                             (:ct-file "spline-curve-callers") (:file "spline-curve")
                             (:file "spline-nearest-reference")
                             (:ct-file "spline-nearest-callers") (:file "spline-nearest")
                             (:file "spline-foot-derivatives")
                             (:ct-file "conic-ellipse-callers") (:file "conic-ellipse") (:file "conic-ellipse-held") (:file "conic-ellipse-derivatives") (:file "conic-ellipse-shape")
                             (:ct-file "conic-parabola-callers") (:file "conic-parabola")
                             (:file "spline-curve-end")
                             (:ct-file "rotation-callers") (:file "rotation") (:file "rotation-jacobians") (:file "rotation-twist")
                             (:ct-file "measure-callers") (:file "measure") (:file "measure-angles")
                             (:ct-file "surface-callers") (:file "surface") (:file "surface-sizes")
                             (:file "aliasing") (:file "scale-sweep") (:file "packages")
                             (:file "suite"))))
  :perform (asdf:test-op (operation system)
             (declare (ignore operation system))
             (uiop:symbol-call :coalton-geometry/tests :run-tests)))
