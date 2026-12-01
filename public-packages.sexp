;;; The packages of coalton-geometry, as data. A caller uses the public ones and no other.
;;; tests/packages.lisp holds this file to the sources and to the system's version.
(:library "coalton-geometry"
 :version "0.16.4"
 :public ("coalton-geometry/conic/ellipse"
          "coalton-geometry/conic/parabola"
          "coalton-geometry/measure"
          "coalton-geometry/rotation"
          "coalton-geometry/spline/basis"
          "coalton-geometry/spline/curve"
          "coalton-geometry/spline/nearest"
          "coalton-geometry/surface")
 :internal ("coalton-geometry/internal/scaled"
            "coalton-geometry/internal/turns"
            "coalton-geometry/internal/vectors"))
