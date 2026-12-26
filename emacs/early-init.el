;;; early-init.el --- Vanilla startup -*- lexical-binding: t; -*-

(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)

(defvar zek-editor-directory "emacs-vanilla/")
(require 'xdg)
(when (boundp 'native-comp-eln-load-path)
  (startup-redirect-eln-cache
   (expand-file-name (concat zek-editor-directory "eln-cache") (xdg-cache-home))))
