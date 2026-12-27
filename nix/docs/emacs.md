# Vanilla Emacs

Run `emacs` after applying the graphical profile, or `emacs -nw` for a terminal.
Before first activation, move any existing Doom checkout out of `~/.config/emacs/`.
Older startup paths such as `~/.emacs` and `~/.emacs.d/` take precedence, so
move those aside too if present.

To share buffers between frames, start a named server with `emacs --daemon=vanilla`.
Use `emacsclient -s vanilla -c` for a GUI frame or `emacsclient -s vanilla -t`
for a terminal. The server is optional and doesn't start at login.

## Neomacs on x86-64 Linux

Launch **NEO Emacs** from the app launcher or run `neomacs` for the experimental
[GPU frontend](https://github.com/eval-exec/neomacs). Use `neomacs -nw` for a
terminal. `emacs` and `emacsclient` still run GNU Emacs. `make update-neomacs`
refreshes just the Neomacs pin. To include Wayland window warnings about optional
protocols when troubleshooting, run `RUST_LOG=warn neomacs`.

Both editors share live Lisp, themes, Nix packages, grammars and `~/org/` notes.
Neomacs keeps history in `~/.config/neomacs/` and its recovery files, locks,
customizations and Org-roam database in `~/.local/state/neomacs/`. Avoid editing
the same file in both editors because their locks are separate.

## Autolith

The graphical profile installs [Autolith](https://lambda-symbolics.com/autolith/docs),
a self-modifying agent that runs inside a live Common Lisp image. The package
provides the `autolith` terminal client and `aui`, its graphical client. Sign in
once with `autolith auth <provider>`, such as `anthropic` or `chatgpt`.

In Emacs or Neomacs, `SPC o a` opens a conversation through agent-shell to the
right of the current window, with access to your buffers through the editor's
server. `SPC o A` (`M-x autolith-ide`) also connects a sly REPL to the agent's
own Lisp image, then puts code on the left, the agent on the right and the REPL
along the bottom. The first start compiles Slynk and takes a while. After an
Autolith checkpoint, run `M-x autolith-ide-reconnect`.

Both need the `autolith-emacs` lode, which the [live-linked
`init.lisp`](../../autolith/init.lisp) declares. Autolith keeps a world
running in the background and reads `init.lisp` and the Slynk settings only
when it starts one. If sly doesn't connect, close the Autolith buffers, run
`(stop-server)` in `autolith`, and press `SPC o A` again.

GNU Emacs and Neomacs start separate servers, `emacs-vanilla` and `neomacs`,
so the agent edits the editor that launched it.

Nix fetches Autolith from its upstream CI cache, which the NixOS host trusts.
`make update` refreshes it with the other flake inputs; `nix flake update autolith`
refreshes just Autolith.

## Space is the leader

In normal or visual state, press Space and pause to see named groups in
which-key. `SPC m` shows commands for the current mode where available.

| Keys after Space | Action |
| --- | --- |
| `:`, `h`, `x` | Run a command, help, scratch buffer |
| `SPC`, `.` or `f f`, `f s` | Find in project, find anywhere, save |
| `f t`, `f d` | Toggle the project file tree, browse a directory |
| `,`, `b b`, `` ` `` | Project buffers, all buffers, last buffer |
| `/`, `*`, `'` | Search project, search for symbol at point, repeat last Vertico session |
| `s s`, `s i`, `s B` | Search lines, jump to symbol, search all buffers |
| `p p`, `p c`, `g g` | Switch project, compile project, Magit status |
| `o t`, `o T`, `o l` | Toggle project terminal, start a new terminal here, switch terminals |
| `o a`, `o A` | Talk to Autolith, open the Autolith IDE with sly |
| `w`, `t l`, `t t` | Window commands, line numbers, cycle Kanagawabones / Workstation Light / Workstation Dark |
| `w u`, `w U`, `a` | Undo or redo a window layout change, act on the item at point |
| `t p`, `m p` | Toggle Parinfer (also `C-,` in normal state), select algorithm while active |
| `c l`, `c f`, `c x`, `c c` | Start Eglot, format, show diagnostics, compile |
| `c d`, `c D`, `c r`, `c a` | Definition, references, rename, code actions |
| `m i`, `m j`, `m c`, `m z` in Clojure | Start Clojure or ClojureScript, connect, switch to REPL |
| `m e`, `m d`, `m t`, `m T` in Clojure | Evaluate expression or definition, test at point or namespace |
| `m r`, `m P`, `m m`, `m I` in Clojure | Evaluate region, pretty-print, macroexpand once, inspect last expression |
| `m b`, `m l`, `m n`, `m R`, `m q` in Clojure | Load buffer, reload namespace, refresh namespaces, restart or quit REPL |
| `X` or `n c`, `n a` | Capture (`t` for Inbox, `T` for Tickler), agenda |
| `n f`, `n i`, `n n`, `n b` | Find, insert, capture a Roam node, toggle backlinks |
| `n d`, `n j` | Open today’s daily note, append an entry |
| `m t`, `m s`, `m d`, `m w` in Org | Change status, schedule, set deadline, refile |

In normal state, `gd` jumps to a definition, `gD` asks Eglot for the declaration
and `gr` finds references. Without Eglot or CIDER, dumb-jump searches the project
for definitions. `gcc` or `gc` with a motion toggles comments; `ys`, `cs` and `ds`
add, change and delete surrounding pairs. In Org insert state, `C-c C-r` inserts
a Roam node. Dired buffers use Dirvish: `TAB` expands or collapses a folder in
place and `q` closes the session.

`SPC a` lists actions for the item at point; in the minibuffer use `C-.`. To edit
search results in bulk, press `C-c C-e` in a `SPC /` search, then `i` to edit
and `ZZ` to apply. Save the changed files with `:wa`.

Org uses `~/org/` and `~/org/daily/`. Finish captures with `C-c C-c` or
cancel with `C-c C-k`. The first Roam command indexes notes locally.

## Terminals

`SPC o t` opens Nushell at the project root or resumes the project's most
recent terminal. Outside a project it uses the default Ghostel terminal.
Terminals open on the right when the frame has one window. In a split they
replace the active window, or take focus if already visible.
Press Ctrl + backtick to hide the terminal without closing the shell, or press
`Esc` for Evil normal state and use `SPC o t`. Press `i` to type again.
Use `SPC o T` for a fresh shell in the current directory, and `SPC o l` to
preview and select terminals with Consult. Terminals created from that list
start at the project root when there is one. Emacs subprocesses still use Bash.

Ghostel prefers JetBrainsMono Nerd Font Mono, then JetBrains Mono or Menlo,
so table corners and graph symbols fit the terminal grid. Kanagawabones uses
a Ghostty-inspired ANSI palette with lighter gray for muted `jj` IDs.

Nix supplies prebuilt [Ghostel](https://github.com/dakra/ghostel) and Parinfer
modules. [`make update`](maintenance.md#updating-dependencies) refreshes both
after updating nixpkgs. Use `make update-emacs` to refresh just the modules.
Restart Emacs after applying the new system configuration.

## Packages and project tools

[Home Manager](../profiles/graphical/emacs.nix) supplies Emacs, Lisp packages
and Tree-sitter grammars. Restart Emacs after editing the [live Lisp](../../emacs/).
Graphical frames prefer TX-02, then JetBrains Mono or Menlo.

Nix supplies Tree-sitter parsers for Bash, C/C++, Go (including `go.mod` and
`go.work`), JavaScript/JSX, TypeScript/TSX, JSON, KDL, Lua, Nix, Python, Ruby,
Rust, TOML and YAML. Lisp modes handle Fish, Git files, Haskell, Jujutsu
descriptions, Markdown, Nushell and Vimscript. Go uses four-column tabs.

Parinfer starts in Smart mode for Emacs Lisp (including `*scratch*`), Common
Lisp, Scheme, Clojure, ClojureScript, `.cljc`, EDN and, if installed, Racket
mode. Changing indentation can move closing delimiters. Turning Parinfer off
restores electric pairing in that buffer. Nix pins the prebuilt Emacs module
for x86-64 Linux and Apple Silicon macOS.

`envrc` uses the project's authorized direnv environment. Eglot starts in local
projects when the buffer's path provides `gopls`,
`haskell-language-server-wrapper`, `lua-language-server`, `nixd` or `nil`,
`rust-analyzer`, or a supported Python server. In Clojure projects, start it
with `SPC c l` when wanted. Eglot uses one Python server
at a time, preferring `ty` to `ruff` when both are available. After changing
an environment, run `M-x envrc-reload` and restart the server. CIDER connects
separately when requested.
