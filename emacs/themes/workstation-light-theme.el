;;; workstation-light-theme.el --- Ink on warm paper -*- lexical-binding: t; -*-

(require 'zek-workstation)
(deftheme workstation-light "Lisp Machine paper and ink." :family 'workstation :background-mode 'light)
(zek-workstation-faces 'workstation-light
                       :delimiter "#A89A88"
                       :paper "#EEEADA" :ink "#24261F" :dim "#646458" :rule "#7B7A6A"
                       :soft "#41433A" :builtin "#4D4E43" :value "#58594D" :type "#5E6158"
                       :panel "#DFDCCA" :active "#31332C" :inverse "#FAF7E8"
                       :selection "#CBC8B6" :cursor "#24261F" :badge "#EEEADA" :badge-ink "#24261F")
(provide-theme 'workstation-light)
