;;; zek-ui.el --- Frames, themes and mode line -*- lexical-binding: t; -*-

(add-to-list 'custom-theme-load-path (locate-user-emacs-file "themes"))
(defconst zek-themes '(kanagawabones workstation-light workstation-dark))
(load-theme (car zek-themes) t)

(defun zek-cycle-theme ()
  "Switch to the next theme in `zek-themes'."
  (interactive)
  (let ((next (or (cadr (memq (car custom-enabled-themes) zek-themes))
                  (car zek-themes))))
    (mapc #'disable-theme custom-enabled-themes)
    (load-theme next t)))

(defun zek-frame-font (frame)
  "Use the preferred installed monospace font on graphical FRAMEs."
  (when (display-graphic-p frame)
    (let ((family (seq-find (lambda (name) (find-font (font-spec :family name) frame))
                            '("TX-02" "JetBrains Mono" "Menlo"))))
      (when family
        ;; Larger on macOS, where 14 reads too small.
        (set-frame-font (font-spec :family family
                                   :size (if (eq system-type 'darwin) 18.0 14.0))
                        t (list frame) t)))))

(zek-frame-font (selected-frame))
(add-hook 'after-make-frame-functions #'zek-frame-font)
(when (eq system-type 'darwin)
  (setq ns-command-modifier 'meta
        ns-option-modifier 'super))

(defface zek-evil-state '((t (:inherit bold))) "Active Evil state in the mode line.")

(defface zek-lisp-delimiter '((t nil)) "Structural delimiters in Lisp buffers.")

(defun zek-lisp-delimiters ()
  "Style paired delimiters without overriding strings, comments or other faces."
  (font-lock-add-keywords nil '(("\\s(\\|\\s)" . 'zek-lisp-delimiter)) 'append))

(dolist (hook '(lisp-data-mode-hook clojure-mode-hook scheme-mode-hook
                fennel-mode-hook racket-mode-hook))
  (add-hook hook #'zek-lisp-delimiters))

(setq-default mode-line-format
              '((:eval (if (bound-and-true-p evil-state)
                           (propertize (concat " " (upcase (symbol-name evil-state)) " ")
                                       'face (if (mode-line-window-selected-p) 'zek-evil-state 'bold))
                         "  "))
                " %b" (:eval (cond (buffer-read-only "  RO")
                                   ((buffer-modified-p) "  ●")))
                mode-line-format-right-align
                (vc-mode (" " vc-mode "  ")) mode-name "  %l:%c  "))

(provide 'zek-ui)
