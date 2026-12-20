;;; menguless-theme.el --- Mostly colorless teal -*- lexical-binding: t; -*-
;; Copyright (C) 2020 Zekeriya Koc
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Adapted from the original Menguless theme in misc/emacs/doom.

(deftheme menguless "Warm paper text on deep teal.")
(custom-theme-set-faces
 'menguless
 '(default ((t (:background "#053330" :foreground "#F4EDDC"))))
 '(cursor ((t (:background "#F4EDDC"))))
 '(fringe ((t (:inherit default))))
 '(shadow ((t (:foreground "#86A5A8"))))
 '(region ((t (:background "#F4EDDC" :foreground "#053330" :extend t))))
 '(mode-line ((t (:background "#022120" :foreground "#F4EDDC" :box nil))))
 '(mode-line-inactive ((t (:background "#053837" :foreground "#86A5A8" :box nil))))
 '(highlight ((t (:background "#275451" :foreground "#F4EDDC"))))
 '(vertico-current ((t (:inherit highlight :extend t))))
 '(corfu-default ((t (:inherit mode-line))))
 '(corfu-current ((t (:inherit highlight))))
 '(minibuffer-prompt ((t (:inherit bold))))
 '(isearch ((t (:background "#78F94D" :foreground "#022120"))))
 '(match ((t (:background "#CEC040" :foreground "#022120"))))
 '(show-paren-match ((t (:inherit match))))
 '(link ((t (:inherit default :underline t))))
 '(font-lock-comment-face ((t (:inherit shadow :slant italic))))
 '(font-lock-doc-face ((t (:inherit shadow))))
 '(font-lock-keyword-face ((t (:inherit bold))))
 '(font-lock-constant-face ((t (:inherit bold))))
 '(font-lock-builtin-face ((t (:inherit default))))
 '(font-lock-function-name-face ((t (:inherit default))))
 '(font-lock-variable-name-face ((t (:inherit default))))
 '(font-lock-type-face ((t (:inherit default))))
 '(font-lock-string-face ((t (:inherit italic))))
 '(org-document-title ((t (:inherit bold :height 1.5))))
 '(org-level-1 ((t (:inherit bold :height 1.1))))
 '(org-level-2 ((t (:inherit bold))))
 '(org-level-3 ((t (:inherit italic))))
 '(org-meta-line ((t (:inherit shadow)))))

(provide-theme 'menguless)
