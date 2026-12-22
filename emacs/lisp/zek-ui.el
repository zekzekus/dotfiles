;;; zek-ui.el --- Frames, themes and mode line -*- lexical-binding: t; -*-

(add-to-list 'custom-theme-load-path (locate-user-emacs-file "themes"))
(load-theme 'kanagawabones t)

(defun zek-cycle-theme ()
  "Switch between Kanagawabones, Menguless and light Modus."
  (interactive)
  (let ((next (pcase (car custom-enabled-themes)
                ('kanagawabones 'menguless)
                ('menguless 'modus-operandi)
                (_ 'kanagawabones))))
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

(setq-default mode-line-format
              '(" " (:eval (when (bound-and-true-p evil-state)
                             (propertize (upcase (symbol-name evil-state)) 'face 'bold)))
                "  %b" (:eval (cond (buffer-read-only "  RO")
                                    ((buffer-modified-p) "  ●")))
                mode-line-format-right-align
                (vc-mode (" " vc-mode "  ")) mode-name "  %l:%c  "))

(provide 'zek-ui)
