;;; zek-org.el --- Writing, agenda and linked notes -*- lexical-binding: t; -*-

(defun zek-center-writing ()
  "Center the writing area in wide windows, leaving narrow splits alone."
  (dolist (window (get-buffer-window-list nil nil t))
    (pcase-let* ((`(,left . ,right) (window-margins window))
                 (width (+ (window-body-width window) (or left 0) (or right 0)))
                 (margin (max 0 (/ (- width 100) 2))))
      (unless (= margin (or left 0) (or right 0))
        (set-window-margins window margin margin)))))

(defun zek-writing-setup ()
  (visual-line-mode 1)
  (add-hook 'window-configuration-change-hook #'zek-center-writing nil t))

(use-package org
  :hook (org-mode . zek-writing-setup)
  :init
  (setq org-directory (expand-file-name "~/org/")
        org-default-notes-file (expand-file-name "Inbox.org" org-directory)
        org-agenda-files '("~/org/" "~/org/daily/")
        org-todo-keywords '((sequence "TODO(t)" "STARTED(s)" "FOLLOW(f)" "WAITING(w)"
                                     "|" "DONE(d)" "CANCELLED(c)"))
        org-log-done 'time
        org-use-tag-inheritance nil
        org-tags-column -100
        org-refile-targets '((org-agenda-files :maxlevel . 2))
        org-refile-use-outline-path 'file
        org-outline-path-complete-in-steps nil
        org-refile-allow-creating-parent-nodes 'confirm
        org-id-link-to-org-use-id 'create-if-interactive
        org-capture-templates
        '(("t" "Todo [inbox]" entry (file+headline org-default-notes-file "Tasks")
           "* TODO %i%?")
          ("T" "Tickler" entry (file+headline "tickler.org" "Tickler")
           "* %i%?\n%U"))))

(add-hook 'org-capture-mode-hook #'evil-insert-state)

(use-package org-roam
  :commands (org-roam-node-find org-roam-node-insert org-roam-buffer-toggle org-roam-capture)
  :init
  (setq org-roam-directory org-directory
        org-roam-db-location (expand-file-name "org-roam.db" (file-name-directory custom-file))
        org-roam-capture-templates
        '(("d" "default" plain "%?"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+category: ${title}\n\n")
           :unnarrowed t)
          ("p" "project" plain "* Goals\n\n%?\n\n* Tasks\n\n** TODO Add initial tasks\n\n* Dates\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+category: ${title}\n#+filetags: :Project:\n\n")
           :unnarrowed t))
        org-roam-dailies-directory "daily/"
        org-roam-dailies-capture-templates
        '(("d" "default" entry "* %<%I:%M %p>: %?"
           :target (file+head "%<%Y-%m-%d>.org" "#+title: %<%Y-%m-%d>\n"))))
  :config (org-roam-db-autosync-mode 1))

(use-package org-roam-dailies
  :commands (org-roam-dailies-capture-today org-roam-dailies-goto-today))

(provide 'zek-org)
