;;;; Autolith user initialization, live-linked from the dotfiles checkout.

;; Emacs buffer tools and Slynk for M-x autolith-ide. The Nix launcher exports
;; the installed source root, so this follows Autolith updates.
(declare-lode :system "autolith-emacs"
              :source (list :file (uiop:getenv "AUTOLITH_NIX_SOURCE_ROOT")))
