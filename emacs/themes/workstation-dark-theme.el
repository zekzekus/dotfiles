;;; workstation-dark-theme.el --- Cream on petroleum -*- lexical-binding: t; -*-

(require 'zek-workstation)
(deftheme workstation-dark "Engineering workstation with amber indicators." :family 'workstation :background-mode 'dark)
(zek-workstation-faces 'workstation-dark
                       :delimiter "#5C636B"
                       :paper "#152125" :ink "#E1DFCB" :dim "#9AA8A6" :rule "#627376"
                       :soft "#C2C1B1" :builtin "#B6B6A7" :value "#ACAD9F" :type "#A1ACAA"
                       :panel "#202F33" :active "#36494D" :inverse "#F1EFDC"
                       :selection "#41595D" :cursor "#EDB76D" :badge "#EDB76D" :badge-ink "#152125")
(provide-theme 'workstation-dark)
