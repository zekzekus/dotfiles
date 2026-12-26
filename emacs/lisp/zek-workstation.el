;;; zek-workstation.el --- Shared Workstation theme settings -*- lexical-binding: t; -*-

(require 'cl-lib)

(cl-defun zek-workstation-faces (theme &key paper ink dim rule panel active inverse delimiter
                                      selection cursor badge badge-ink soft builtin value type)
  "Apply the Workstation palette and striped buffer header to THEME."
  (custom-theme-set-variables
   theme '(header-line-format '(" ═══  %b  " (:eval (make-string (window-body-width) ?═)))))
  (custom-theme-set-faces
   theme
   `(default ((t (:background ,paper :foreground ,ink))))
   `(cursor ((t (:background ,cursor))))
   `(fringe ((t (:background ,paper :foreground ,dim))))
   `(shadow ((t (:foreground ,dim))))
   `(vertical-border ((t (:foreground ,rule))))
   '(window-divider ((t (:inherit vertical-border))))
   `(header-line ((t (:foreground ,ink :background ,paper :weight bold :box nil :underline ,rule))))
   `(mode-line ((t (:background ,active :foreground ,inverse :box nil))))
   `(mode-line-inactive ((t (:background ,panel :foreground ,ink :box nil))))
   `(zek-evil-state ((t (:background ,badge :foreground ,badge-ink :weight bold))))
   `(region ((t (:background ,selection :extend t))))
   `(highlight ((t (:background ,selection :foreground ,ink))))
   '(match ((t (:inherit highlight :weight bold))))
   `(zek-lisp-delimiter ((t (:foreground ,delimiter))))
   '(show-paren-match ((t (:inherit match))))
   '(lazy-highlight ((t (:inherit highlight))))
   `(isearch ((t (:background ,ink :foreground ,paper :weight bold))))
   '(minibuffer-prompt ((t (:inherit bold))))
   '(link ((t (:foreground unspecified :underline t))))
   '(vertico-current ((t (:inherit highlight :extend t))))
   `(corfu-default ((t (:background ,panel :foreground ,ink))))
   '(corfu-current ((t (:inherit mode-line))))
   ;; Follow Kanagawabones' tonal hierarchy in each palette.
   '(font-lock-comment-face ((t (:inherit shadow :slant italic))))
   '(font-lock-doc-face ((t (:inherit font-lock-comment-face))))
   `(font-lock-keyword-face ((t (:foreground ,ink :weight bold))))
   `(font-lock-builtin-face ((t (:foreground ,builtin :weight bold))))
   `(font-lock-function-name-face ((t (:foreground ,ink))))
   `(font-lock-variable-name-face ((t (:foreground ,soft))))
   `(font-lock-type-face ((t (:foreground ,type))))
   `(font-lock-string-face ((t (:foreground ,value))))
   '(font-lock-constant-face ((t (:inherit font-lock-string-face))))
   '(org-document-title ((t (:inherit bold :height 1.5))))
   '(org-level-1 ((t (:inherit bold :height 1.1))))
   '(org-level-2 ((t (:inherit bold))))
   '(org-level-3 ((t (:inherit italic))))
   '(org-meta-line ((t (:inherit shadow))))
   '(org-code ((t (:inherit font-lock-string-face))))
   `(org-block ((t (:background ,panel :extend t))))))

(provide 'zek-workstation)
