;;; zek-development.el --- Project tools and interactive development -*- lexical-binding: t; -*-

(use-package magit :commands magit-status)
(use-package markdown-mode :mode "\\.md\\'")
(use-package nix-ts-mode :mode "\\.nix\\'")
(use-package kdl-mode
  :defer t
  :config
  ;; The mode otherwise downloads and builds a parser when treesit isn't ready.
  (advice-add 'kdl-install-tree-sitter-grammar :override
              (lambda () (message "Nix KDL parser unavailable; using basic highlighting"))))

(define-derived-mode zek-jj-description-mode text-mode "JJ description"
  "Edit a Jujutsu change description."
  (setq-local comment-start "JJ: " comment-end "")
  (font-lock-add-keywords nil '(("^JJ:.*$" . font-lock-comment-face))))
(add-to-list 'auto-mode-alist '("\\.jjdescription\\'" . zek-jj-description-mode))

;; Emacs 31 already selects the Go, Rust, TypeScript and TSX modes by grammar.
(dolist (remap '((c-mode . c-ts-mode) (c++-mode . c++-ts-mode)
                 (javascript-mode . js-ts-mode) (lua-mode . lua-ts-mode)
                 (python-mode . python-ts-mode) (ruby-mode . ruby-ts-mode)))
  (add-to-list 'major-mode-remap-alist remap))
(add-to-list 'auto-mode-alist '("\\.[cm]js\\'" . js-ts-mode))
(add-to-list 'auto-mode-alist '("\\.[cm]ts\\'" . typescript-ts-mode))
(add-to-list 'auto-mode-alist '("\\.json\\'" . json-ts-mode))
(add-to-list 'auto-mode-alist '("\\.toml\\'" . toml-ts-mode))
(add-to-list 'auto-mode-alist '("\\.ya?ml\\'" . yaml-ts-mode))
(add-to-list 'auto-mode-alist '("\\.bash\\'" . bash-ts-mode))
(add-to-list 'interpreter-mode-alist '("bash" . bash-ts-mode))

(defun zek-go-indent ()
  "Display Go indentation as four-column tabs."
  (setq-local indent-tabs-mode t tab-width 4))
(dolist (hook '(go-ts-mode-hook go-mod-ts-mode-hook go-work-ts-mode-hook))
  (add-hook hook #'zek-go-indent))

(use-package envrc
  :hook (after-init . envrc-global-mode))

(use-package flymake
  :commands (flymake-show-buffer-diagnostics flymake-goto-next-error flymake-goto-prev-error))

;; Search for definitions when neither Eglot nor CIDER is connected.
(use-package dumb-jump
  :commands dumb-jump-xref-activate
  :init
  (setq dumb-jump-prefer-searcher 'rg)
  (add-hook 'xref-backend-functions #'dumb-jump-xref-activate))

(use-package eglot
  :commands (eglot eglot-format-buffer eglot-rename eglot-code-actions eglot-find-declaration)
  :config
  (add-to-list 'eglot-server-programs
               `(nix-ts-mode . ,(eglot-alternatives '("nixd" "nil")))))

;; By find-file-hook, envrc has populated the buffer's own exec-path.
(defun zek-project-eglot ()
  "Use the project's installed language server for local source files."
  (when (and (not (file-remote-p default-directory))
             (cond ((derived-mode-p 'nix-ts-mode) (or (executable-find "nixd") (executable-find "nil")))
                   ((derived-mode-p 'lua-ts-mode) (executable-find "lua-language-server"))
                   ((derived-mode-p 'go-ts-mode 'go-mod-ts-mode 'go-work-ts-mode) (executable-find "gopls"))
                   ((derived-mode-p 'rust-ts-mode) (executable-find "rust-analyzer"))
                   ((derived-mode-p 'haskell-mode) (executable-find "haskell-language-server-wrapper"))
                   ((derived-mode-p 'python-ts-mode)
                    (seq-some #'executable-find '("basedpyright-langserver" "pyright-langserver"
                                                "pylsp" "ty" "pyrefly" "ruff"))))
             (project-current))
    (eglot-ensure)))
(add-hook 'find-file-hook #'zek-project-eglot)

(defun zek-start-parinfer (&optional _window)
  "Start Parinfer once the buffer is selected, even in a reused window."
  (if (eq (current-buffer) (window-buffer (selected-window)))
      (progn
        (remove-hook 'window-state-change-functions #'zek-start-parinfer t)
        (parinfer-rust-mode 1))
    (add-hook 'window-state-change-functions #'zek-start-parinfer nil t)))

(use-package parinfer-rust-mode
  :commands parinfer-rust-mode
  :hook ((lisp-data-mode clojure-mode scheme-mode racket-mode) . zek-start-parinfer)
  :config
  ;; Parinfer's conflict handler would turn off electric pairs globally.
  (setq parinfer-rust-troublesome-modes
        (remq 'electric-pair-mode parinfer-rust-troublesome-modes))
  (add-hook 'parinfer-rust-mode-hook
            (lambda () (electric-pair-local-mode (if parinfer-rust-mode -1 1)))))

(use-package cider
  :commands (cider-jack-in-clj cider-jack-in-cljs cider-connect-clj
             cider-switch-to-repl-buffer cider-eval-last-sexp cider-eval-defun-at-point
             cider-eval-region cider-pprint-eval-last-sexp cider-macroexpand-1
             cider-inspect-last-sexp cider-ns-refresh cider-restart cider-quit
             cider-load-buffer cider-ns-reload cider-test-run-test cider-test-run-ns-tests
             cider-doc cider-find-var))

;; Autolith edits buffers through this editor's server, so Neomacs and GNU Emacs
;; need separate sockets. A named daemon keeps its own name.
(unless (daemonp)
  (setq server-name (string-trim-right zek-editor-directory "/")))

;; Open agents beside the current window, as terminals do.
(use-package agent-shell
  :defer t
  :custom
  (agent-shell-display-action
   '((display-buffer-reuse-window display-buffer-in-direction) (direction . right))))

(provide 'zek-development)
