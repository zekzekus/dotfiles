;;; early-init.el --- Vanilla startup -*- lexical-binding: t; -*-

(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)

(require 'xdg)
(startup-redirect-eln-cache (expand-file-name "emacs-vanilla/eln-cache" (xdg-cache-home)))
