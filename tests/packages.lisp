;;;; public-packages.sexp against the sources. A consumer's own checks read that file to know which packages they
;;;; may use, so it is held to what the sources define: a package is public when it exports a name and is not under
;;;; internal/, and the version is the system's.

(in-package #:coalton-geometry/tests)

(defun packages-in-sources ()
  "The packages the library's sources define, as (public internal), each a sorted list of names."
  (let ((public '()) (internal '()) (root (asdf:system-source-directory "coalton-geometry")))
    (dolist (path (append (directory (merge-pathnames "src/*.ct" root)) (directory (merge-pathnames "src/*/*.ct" root))))
      (let* ((text (uiop:read-file-string path :external-format :utf-8))
             (start (+ (search "(cl:defpackage #:" text) (length "(cl:defpackage #:")))
             (name (subseq text start (position-if #'alias-whitespace-p text :start start)))
             (form (alias-balanced text (search "(cl:defpackage #:" text))))
        (if (and (search "(:export" form) (not (search "/internal/" name)))
            (push name public)
            (push name internal))))
    (list (sort public #'string<) (sort internal #'string<))))

(defun packages-differences (listed found)
  "What the list says that the sources do not, and the reverse, for the public and the internal packages."
  (loop :for name :in '(:public :internal) :for sources :in found
        :for stated := (sort (copy-list (getf listed name)) #'string<)
        :unless (equal stated sources)
          :collect (list name :listed stated :in-the-sources sources)))

(defun run-package-tests ()
  (let* ((root (asdf:system-source-directory "coalton-geometry"))
         (listed (with-open-file (stream (merge-pathnames "public-packages.sexp" root) :external-format :utf-8)
                   (let ((*read-eval* nil)) (read stream))))
         (found (packages-in-sources)))
    (assert (equal (getf listed :library) "coalton-geometry"))
    (assert (equal (getf listed :version) (asdf:component-version (asdf:find-system "coalton-geometry"))) ()
            "public-packages.sexp is of version ~S and the system of ~S." (getf listed :version)
            (asdf:component-version (asdf:find-system "coalton-geometry")))
    (assert (null (packages-differences listed found)) ()
            "public-packages.sexp and the sources differ: ~S." (packages-differences listed found))
    ;; Every public package exists once the library is loaded.
    (dolist (name (getf listed :public))
      (assert (find-package (string-upcase name)) () "The public package ~A is not defined." name))
    ;; Controls: a public package left out of the list, and an internal one listed as public, are each found.
    (assert (packages-differences (list :public (rest (first found)) :internal (second found)) found))
    (assert (packages-differences (list :public (append (first found) (second found)) :internal '()) found))
    (format t "PUBLIC-PACKAGES-PASS public=~D internal=~D~%" (length (first found)) (length (second found)))))
