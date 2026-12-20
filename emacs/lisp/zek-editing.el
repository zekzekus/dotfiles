;;; zek-editing.el --- Modal editing and completion -*- lexical-binding: t; -*-

(setq-default indent-tabs-mode nil)
(setq shell-file-name (executable-find "bash"))
(global-auto-revert-mode 1)
(save-place-mode 1)
(savehist-mode 1)
(electric-pair-mode 1)
(editorconfig-mode 1)
(which-key-mode 1)

(use-package evil
  :init
  (setq evil-want-keybinding nil
        evil-undo-system 'undo-redo
        evil-symbol-word-search t)
  :config
  (evil-mode 1))

(use-package evil-collection
  :after evil
  :config (evil-collection-init))

(use-package vertico
  :bind (:map vertico-map
              ("C-j" . vertico-next)
              ("C-k" . vertico-previous))
  :init (vertico-mode 1))

(use-package vertico-repeat
  :commands vertico-repeat
  :hook (minibuffer-setup . vertico-repeat-save))

(use-package marginalia
  :init (marginalia-mode 1))

(use-package orderless
  :init
  (setq completion-styles '(orderless basic)
        completion-category-defaults nil
        completion-category-overrides '((file (styles partial-completion)))))

(use-package corfu
  :init
  (setq corfu-auto t
        corfu-auto-delay 0.3
        corfu-cycle t)
  (global-corfu-mode 1))

(use-package consult
  :commands (consult-project-buffer consult-buffer consult-line consult-line-multi
             consult-imenu consult-ripgrep))

(defun zek-search-symbol ()
  "Start a project search with the symbol at point."
  (interactive)
  (consult-ripgrep nil (thing-at-point 'symbol t)))

(defun zek-search-all-buffers ()
  "Search lines across all open buffers, including other projects."
  (interactive)
  (consult-line-multi t))

(defun zek-find-file ()
  "Find a project file, or use the current directory outside projects."
  (interactive)
  (call-interactively (if (project-current) #'project-find-file #'find-file)))

(defun zek-switch-buffer ()
  "Switch buffers within the current project when possible."
  (interactive)
  (call-interactively (if (project-current) #'consult-project-buffer #'consult-buffer)))

(provide 'zek-editing)
