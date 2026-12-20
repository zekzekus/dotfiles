;;; init.el --- Personal Emacs configuration -*- lexical-binding: t; -*-

(require 'xdg)

(setq inhibit-startup-screen t
      initial-scratch-message nil)

;; Keep recovery files private, including when two projects use the same filenames.
(let ((state (expand-file-name "emacs-vanilla/" (xdg-state-home))))
  (with-file-modes #o700
    (make-directory state t))
  (setq custom-file (expand-file-name "custom.el" state)
        backup-directory-alist `(("." . ,(expand-file-name "backups/" state)))
        backup-by-copying t
        auto-save-list-file-prefix (expand-file-name ".saves-" state)
        auto-save-file-name-transforms `((".*" ,state sha256))))

(add-to-list 'load-path (locate-user-emacs-file "lisp"))
(require 'zek-ui)
(require 'zek-editing)
(require 'zek-development)
(require 'zek-org)
(require 'zek-keys)

(load custom-file 'noerror 'nomessage 'nosuffix)
