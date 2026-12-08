(require :asdf)

;; Requires the YASON Common Lisp JSON library.
(asdf:load-system :yason)

(defun read-safe (path)
  (if (probe-file path)
      (handler-case
          (with-open-file (stream path)
            (string-right-trim
             '(#\Space #\Newline #\Return)
             (read-line stream nil "")))
        (error () "Unknown"))
      "Unknown"))

(defun directory-entries (path)
  (directory (merge-pathnames "*" path)))

(defun pathname-name-string (path)
  (or (pathname-name path)
      (car (last (pathname-directory path)))
      "Unknown"))

(defun detect-nvme-namespaces (controller)
  (let ((namespaces '()))
    (dolist (entry
             (directory-entries
              (merge-pathnames
               (make-pathname :name :wild :type :wild)
               controller)))
      (let ((name (pathname-name-string entry)))
        (when (and (search "n" name)
                   (probe-file entry))
          (push
           (list
            (cons "name" name)
            (cons "device_path" (concatenate 'string "/dev/" name))
            (cons "size_bytes"
                  (read-safe
                   (merge-pathnames "size" entry))))
           namespaces))))
    (nreverse namespaces)))

(defun detect-nvme ()
  (let ((base #p"/sys/class/nvme/")
        (devices '()))
    (when (probe-file base)
      (dolist (entry (directory-entries base))
        (let ((name (pathname-name-string entry)))
          (when (and (search "nvme" name)
                     (probe-file entry))
            (push
             (list
              (cons "controller" name)
              (cons "model"
                    (read-safe
                     (merge-pathnames "model" entry)))
              (cons "serial"
                    (read-safe
                     (merge-pathnames "serial" entry)))
              (cons "firmware_revision"
                    (read-safe
                     (merge-pathnames "firmware_rev" entry)))
              (cons "namespaces"
                    (detect-nvme-namespaces entry)))
             devices))))
    (nreverse devices)))

(defun main ()
  (let* ((devices (detect-nvme))
         (output
           (list
            (cons "benchmark" "motherboard_nvme_inventory")
            (cons "language" "Common Lisp")
            (cons "platform" "Linux")
            (cons "controller_count" (length devices))
            (cons "controllers" devices))))
    (write-string (yason:stringify output))
    (terpri)))

(main)