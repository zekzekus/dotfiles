;;; zek-editing.el --- Modal editing and completion -*- lexical-binding: t; -*-

(setq-default indent-tabs-mode nil)
(setq shell-file-name (executable-find "bash"))
(global-auto-revert-mode 1)
(save-place-mode 1)
(savehist-mode 1)
(electric-pair-mode 1)
(editorconfig-mode 1)
(which-key-mode 1)
(winner-mode 1)
(setq recentf-max-saved-items 200)
(recentf-mode 1)
(setq use-short-answers t
      help-window-select t
      scroll-margin 3
      scroll-conservatively 101)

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

(use-package evil-commentary
  :after evil
  :config (evil-commentary-mode 1))

(use-package evil-surround
  :after evil
  :config (global-evil-surround-mode 1))

(use-package ghostel
  :commands (ghostel ghostel-new)
  :init
  (setq ghostel-shell (executable-find "nu")
        ghostel-module-auto-install nil)
  :config
  ;; TX-02 lacks rounded corners and graph nodes. Keep the whole grid in one font.
  (when (display-graphic-p)
    (when-let* ((family (seq-find (lambda (name) (find-font (font-spec :family name)))
                                  '("JetBrainsMono Nerd Font Mono" "JetBrains Mono" "Menlo"))))
      (set-face-attribute 'ghostel-default nil :family family))))

(use-package ghostel-project :commands ghostel-project)
(use-package consult-ghostel :commands consult-ghostel)
(use-package evil-ghostel :hook (ghostel-mode . evil-ghostel-mode))

(defun zek-display-terminal (buffer alist)
  "Focus terminal BUFFER if visible, or split a lone window to show it.
Otherwise return nil, so Ghostel replaces the selected window."
  ;; Consult previews terminals from the minibuffer; those stay in place.
  (unless (active-minibuffer-window)
    (or (display-buffer-reuse-window buffer alist)
        (and (one-window-p t)
             (display-buffer-in-direction buffer '((direction . right)))))))
(add-to-list 'display-buffer-alist '((derived-mode . ghostel-mode) zek-display-terminal))

(defun zek-toggle-terminal ()
  "Open the project's Nushell terminal, or hide the selected one."
  (interactive)
  (cond ((derived-mode-p 'ghostel-mode) (quit-restore-window))
        ((project-current) (ghostel-project))
        (t (ghostel))))

(defvar consult-ghostel-sources)
(defun zek-switch-terminal ()
  "Switch terminals, creating new ones at the project root when possible."
  (interactive)
  (require 'consult-ghostel)
  (if-let* ((project (project-current)))
      (let ((default-directory (project-root project))
            (consult-ghostel-sources '(consult-ghostel-source consult-ghostel-project-source-new)))
        (consult-ghostel))
    (consult-ghostel)))

(use-package dirvish
  :init (dirvish-override-dired-mode)
  :custom
  (dirvish-attributes '(subtree-state file-size))
  (dirvish-hide-cursor nil)
  :config
  (evil-define-key 'normal dirvish-mode-map
    (kbd "TAB") #'dirvish-subtree-toggle
    "q" #'dirvish-quit))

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
             consult-imenu consult-ripgrep consult-xref)
  :init
  (setq xref-prompt-for-identifier nil
        xref-show-xrefs-function #'consult-xref
        xref-show-definitions-function #'consult-xref))

(use-package embark
  :commands embark-act
  :bind (:map vertico-map
              ("C-." . embark-act)
              ("C-c C-e" . embark-export)))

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
