;;; zek-keys.el --- Space leader and mode-specific commands -*- lexical-binding: t; -*-

(keymap-set evil-window-map "u" #'winner-undo)
(keymap-set evil-window-map "U" #'winner-redo)

(defvar-keymap zek-leader-map
  "a" #'embark-act
  "SPC" #'zek-find-file
  ":" #'execute-extended-command
  "." #'find-file
  "`" #'evil-switch-to-windows-last-buffer
  "," #'zek-switch-buffer
  "/" #'consult-ripgrep
  "*" #'zek-search-symbol
  "'" #'vertico-repeat
  "x" #'scratch-buffer
  "X" #'org-capture
  "w" evil-window-map
  "h" help-map
  "f" (define-keymap
        "f" #'find-file "s" #'save-buffer "d" #'dired "t" #'dirvish-side)
  "b" (define-keymap
        "b" #'consult-buffer "d" #'kill-current-buffer "i" #'ibuffer)
  "s" (define-keymap
        "s" #'consult-line "i" #'consult-imenu "B" #'zek-search-all-buffers "/" #'consult-ripgrep)
  "p" (define-keymap
        "p" #'project-switch-project "f" #'project-find-file "b" #'consult-project-buffer
        "/" #'consult-ripgrep "k" #'project-kill-buffers "c" #'project-compile)
  "g g" #'magit-status
  "o" (define-keymap
        "t" #'zek-toggle-terminal "T" #'ghostel-new "l" #'zek-switch-terminal
        "a" #'autolith-agent-shell "A" #'autolith-ide)
  "c" (define-keymap
        "l" #'eglot "f" #'eglot-format-buffer "x" #'flymake-show-buffer-diagnostics
        "d" #'xref-find-definitions "D" #'xref-find-references
        "r" #'eglot-rename "a" #'eglot-code-actions "c" #'compile)
  "t" (define-keymap
        "t" #'zek-cycle-theme "l" #'display-line-numbers-mode "f" #'flymake-mode
        "c" #'corfu-mode "w" #'visual-line-mode "p" #'parinfer-rust-mode)
  "n" (define-keymap
        "a" #'org-agenda "c" #'org-capture "f" #'org-roam-node-find
        "i" #'org-roam-node-insert "b" #'org-roam-buffer-toggle "n" #'org-roam-capture
        "d" #'org-roam-dailies-goto-today "j" #'org-roam-dailies-capture-today)
  "q q" #'save-buffers-kill-terminal)

(which-key-add-key-based-replacements
  "SPC b" "Buffers"  "SPC c" "Code"     "SPC f" "Files"   "SPC g" "Git"
  "SPC h" "Help"     "SPC m" "Lisp"     "SPC n" "Notes"   "SPC p" "Projects"
  "SPC o" "Terminals and agents"
  "SPC q" "Quit"     "SPC s" "Search"   "SPC t" "Toggles" "SPC w" "Windows"
  "SPC SPC" "Find project file" "SPC ," "Project buffers" "SPC `" "Last buffer"
  "SPC a" "Act on target" "SPC :" "Run command" "SPC ." "Find file" "SPC /" "Search project"
  "SPC *" "Search symbol" "SPC '" "Resume search" "SPC x" "Scratch" "SPC X" "Capture")

;; Match commands so aliases share labels and local leaders can reuse keys.
(defconst zek-leader-labels
  '((find-file . "Find file") (save-buffer . "Save file") (dired . "Browse directory")
    (dirvish-side . "Toggle file tree")
    (consult-buffer . "Switch buffer") (kill-current-buffer . "Kill buffer")
    (ibuffer . "Manage buffers") (consult-line . "Search lines")
    (consult-imenu . "Jump to symbol") (zek-search-all-buffers . "Search all buffers")
    (consult-ripgrep . "Search project") (project-switch-project . "Switch project")
    (project-find-file . "Find project file") (consult-project-buffer . "Project buffers")
    (project-kill-buffers . "Kill project buffers") (project-compile . "Compile project")
    (magit-status . "Git status") (save-buffers-kill-terminal . "Quit Emacs")
    (zek-toggle-terminal . "Toggle project terminal")
    (ghostel-new . "New terminal here") (zek-switch-terminal . "Switch terminal")
    (autolith-agent-shell . "Talk to Autolith") (autolith-ide . "Autolith IDE with sly")

    (eglot . "Start language server") (eglot-format-buffer . "Format buffer")
    (flymake-show-buffer-diagnostics . "Show diagnostics")
    (xref-find-definitions . "Go to definition") (xref-find-references . "Find references")
    (eglot-rename . "Rename symbol") (eglot-code-actions . "Code actions") (compile . "Compile")
    (zek-cycle-theme . "Cycle theme") (display-line-numbers-mode . "Line numbers")
    (flymake-mode . "Diagnostics") (corfu-mode . "Completion popup")
    (visual-line-mode . "Word wrap") (parinfer-rust-mode . "Parinfer")
    (parinfer-rust-switch-mode . "Choose Parinfer mode")

    (cider-jack-in-clj . "Start Clojure REPL") (cider-jack-in-cljs . "Start ClojureScript REPL")
    (cider-connect-clj . "Connect to REPL") (cider-switch-to-repl-buffer . "Switch to REPL")
    (cider-eval-last-sexp . "Evaluate last expression") (cider-eval-defun-at-point . "Evaluate definition")
    (cider-load-buffer . "Load buffer") (cider-ns-reload . "Reload namespace")
    (cider-eval-region . "Evaluate selection") (cider-pprint-eval-last-sexp . "Pretty-print expression")
    (cider-macroexpand-1 . "Expand macro once") (cider-inspect-last-sexp . "Inspect last expression")
    (cider-ns-refresh . "Refresh namespaces") (cider-restart . "Restart REPL") (cider-quit . "Quit REPL")
    (cider-test-run-test . "Run test at point") (cider-test-run-ns-tests . "Run namespace tests")
    (cider-doc . "Show documentation") (cider-find-var . "Go to definition")

    (org-agenda . "Open agenda") (org-capture . "Capture task")
    (org-roam-node-find . "Find note") (org-roam-node-insert . "Insert note link")
    (org-roam-buffer-toggle . "Toggle backlinks") (org-roam-capture . "Capture note")
    (org-roam-dailies-goto-today . "Open today's note")
    (org-roam-dailies-capture-today . "Add to today's note")
    (org-todo . "Change task status") (org-schedule . "Schedule task")
    (org-deadline . "Set deadline") (org-refile . "Refile subtree")
    (org-priority . "Set priority") (org-sparse-tree . "Filter outline")
    (org-archive-subtree . "Archive subtree")

    (evil-window-left . "Focus left") (evil-window-right . "Focus right")
    (evil-window-up . "Focus above") (evil-window-down . "Focus below")
    (evil-window-move-far-left . "Move to left edge") (evil-window-move-far-right . "Move to right edge")
    (evil-window-move-very-top . "Move to top") (evil-window-move-very-bottom . "Move to bottom")
    (evil-window-top-left . "First window") (evil-window-bottom-right . "Last window")
    (evil-window-prev . "Previous window") (evil-window-next . "Next window")
    (evil-window-mru . "Last used window") (evil-window-exchange . "Swap windows")
    (evil-window-split . "Split top and bottom") (evil-window-vsplit . "Split side by side")
    (evil-window-rotate-upwards . "Rotate up") (evil-window-rotate-downwards . "Rotate down")
    (winner-undo . "Undo layout change") (winner-redo . "Redo layout change")
    (evil-window-new . "New window") (evil-window-delete . "Close window")
    (delete-other-windows . "Close other windows") (balance-windows . "Balance windows")
    (evil-window-set-height . "Set height") (evil-window-set-width . "Set width")
    (evil-window-increase-width . "Widen") (evil-window-decrease-width . "Narrow")
    (evil-window-increase-height . "Make taller") (evil-window-decrease-height . "Make shorter")
    (evil-window-digit-argument . "Enter count") (evil-ex . "Ex command") (evil-quit . "Quit")
    (ffap-other-window . "Open file at point") (tab-window-detach . "Detach tab")
    (tab-bar-switch-to-prev-tab . "Previous tab") (evil-tab-next . "Next tab")

    (help-quit . "Close help") (describe-command . "Describe command") (where-is . "Find shortcut")
    (describe-variable . "Describe variable") (help-with-tutorial . "Start tutorial")
    (describe-syntax . "Show syntax table") (info-display-manual . "Choose manual")
    (info-emacs-manual . "Emacs manual") (describe-package . "Describe package")
    (finder-by-keyword . "Browse packages") (view-emacs-news . "What's new")
    (describe-symbol . "Describe symbol") (describe-mode . "Describe mode")
    (view-lossage . "Recent keystrokes") (describe-key . "Describe key")
    (info . "Browse manuals") (apropos-user-option . "Search options")
    (view-hello-file . "Language samples") (describe-gnu-project . "About GNU")
    (describe-function . "Describe function") (view-echo-area-messages . "View messages")
    (apropos-documentation . "Search documentation") (describe-key-briefly . "Identify key")
    (describe-bindings . "List keybindings") (apropos-command . "Search commands")
    (info-lookup-symbol . "Look up symbol") (describe-language-environment . "Language settings")
    (Info-goto-emacs-key-command-node . "Key in manual") (describe-input-method . "Describe input method")
    (Info-goto-emacs-command-node . "Command in manual") (describe-coding-system . "Describe encoding")
    (describe-no-warranty . "Warranty") (view-emacs-todo . "Emacs plans")
    (search-forward-help-for-help . "Search help") (help-quick-toggle . "Toggle quick help")
    (view-emacs-problems . "Known problems") (describe-distribution . "Distribution terms")
    (view-order-manuals . "Order manuals") (view-emacs-FAQ . "Emacs FAQ")
    (view-external-packages . "External packages") (view-emacs-debugging . "Debugging guide")
    (describe-copying . "License") (about-emacs . "About Emacs") (help-for-help . "Help overview")
    (display-local-help . "Help at point") (help-find-source . "Find source")
    (info-other-window . "Browse manuals")))

(defun zek-which-key-label (binding)
  "Label a nested leader BINDING without changing the command it runs."
  (if-let* ((label (alist-get (intern-soft (cdr binding)) zek-leader-labels)))
      (cons (car binding) label)
    binding))

(add-to-list 'which-key-replacement-alist '(("\\`SPC [^ ]+ ") . zek-which-key-label))
(which-key-add-key-based-replacements "SPC w g" "Tabs" "SPC h 4" "Other window")

(evil-define-key '(normal visual motion) 'global (kbd "SPC") zek-leader-map)
(keymap-global-set "C-`" #'zek-toggle-terminal)
(evil-define-key 'normal 'global
  (kbd "DEL") #'evil-ex-nohighlight
  (kbd "C-,") #'parinfer-rust-mode
  (kbd "g d") #'xref-find-definitions
  (kbd "g D") #'eglot-find-declaration
  (kbd "g r") #'xref-find-references
  (kbd "] q") #'flymake-goto-next-error
  (kbd "[ q") #'flymake-goto-prev-error
  (kbd "K") #'eldoc-doc-buffer)

(with-eval-after-load 'parinfer-rust-mode
  (evil-define-key '(normal visual) parinfer-rust-mode-map
    (kbd "SPC m p") #'parinfer-rust-switch-mode))

(with-eval-after-load 'clojure-mode
  (dolist (mode '(clojure-mode clojurescript-mode clojurec-mode))
    (which-key-add-major-mode-key-based-replacements mode "SPC m" "Clojure"))
  (evil-define-key '(normal visual) clojure-mode-map (kbd "SPC m")
    (define-keymap
      "i" #'cider-jack-in-clj "j" #'cider-jack-in-cljs "c" #'cider-connect-clj
      "z" #'cider-switch-to-repl-buffer "e" #'cider-eval-last-sexp
      "d" #'cider-eval-defun-at-point "b" #'cider-load-buffer "l" #'cider-ns-reload
      "r" #'cider-eval-region "P" #'cider-pprint-eval-last-sexp
      "m" #'cider-macroexpand-1 "I" #'cider-inspect-last-sexp
      "n" #'cider-ns-refresh "R" #'cider-restart "q" #'cider-quit
      "t" #'cider-test-run-test "T" #'cider-test-run-ns-tests
      "h" #'cider-doc "f" #'cider-find-var)))

(with-eval-after-load 'org
  (which-key-add-major-mode-key-based-replacements 'org-mode "SPC m" "Org")
  (evil-define-key 'insert org-mode-map (kbd "C-c C-r") #'org-roam-node-insert)
  (evil-define-key '(normal visual) org-mode-map (kbd "SPC m")
    (define-keymap
      "t" #'org-todo "s" #'org-schedule "d" #'org-deadline "w" #'org-refile
      "a" #'org-agenda "p" #'org-priority "/" #'org-sparse-tree
      "$" #'org-archive-subtree "i" #'org-roam-node-insert)))

(provide 'zek-keys)
