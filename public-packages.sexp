;;; The packages of coalton-geometry, as data. A caller uses the public ones and no other.
;;; tests/packages.lisp holds this file to the sources and to the system's version.
(:library "coalton-geometry"
 :version "0.4.0"
 :public ("coalton-geometry/spline/basis"
          "coalton-geometry/spline/curve"
          "coalton-geometry/spline/nearest")
 :internal ("coalton-geometry/internal/scaled"))
