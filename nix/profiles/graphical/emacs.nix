{
  common,
  config,
  pkgs,
  ...
}: let
  link = name: config.lib.file.mkOutOfStoreSymlink "${common.dotfilesDir}/emacs/${name}";
  # parinfer-rust-mode needs the Emacs fork, not pkgs.parinfer-rust.
  parinfer =
    {
      x86_64-linux = {
        name = "parinfer-rust-linux.so";
        hash = "sha256-updXagsnsqsBVYMZ1GvBWcp8X7jGdo89ai9aiE7tI6Y=";
      };
      aarch64-darwin = {
        name = "parinfer-rust-darwin.so";
        hash = "sha256-6RyisAv6QoLgREB00qGUNqCcnGhDkOc3UYo+iJn31dU=";
      };
    }.${
      pkgs.stdenv.hostPlatform.system
    };
in {
  programs.emacs = {
    enable = true;
    package =
      if common.isLinux
      then pkgs.emacs-pgtk
      else pkgs.emacs;
    extraPackages = epkgs:
      with epkgs; [
        evil
        evil-collection
        vertico
        orderless
        marginalia
        consult
        corfu
        magit
        envrc
        clojure-mode
        parinfer-rust-mode
        cider
        fish-mode
        git-modes
        haskell-mode
        kdl-mode
        markdown-mode
        nix-ts-mode
        nushell-mode
        org-roam
        vimrc-mode
        (treesit-grammars.with-grammars (g: [
          g.tree-sitter-bash
          g.tree-sitter-c
          g.tree-sitter-cpp
          g.tree-sitter-go
          g.tree-sitter-gomod
          g.tree-sitter-gowork
          g.tree-sitter-javascript
          g.tree-sitter-jsdoc
          g.tree-sitter-json
          g.tree-sitter-kdl
          g.tree-sitter-lua
          g.tree-sitter-nix
          g.tree-sitter-python
          g.tree-sitter-ruby
          g.tree-sitter-rust
          g.tree-sitter-toml
          g.tree-sitter-tsx
          g.tree-sitter-typescript
          g.tree-sitter-yaml
        ]))
      ];
  };

  # Link individual entries so Emacs writes generated files outside the checkout.
  xdg.configFile = {
    "emacs/early-init.el".source = link "early-init.el";
    "emacs/init.el".source = link "init.el";
    "emacs/lisp".source = link "lisp";
    "emacs/themes".source = link "themes";
    "emacs/parinfer-rust/${parinfer.name}".source = pkgs.fetchurl {
      url = "https://github.com/justinbarclay/parinfer-rust-emacs/releases/download/v0.4.7/${parinfer.name}";
      inherit (parinfer) hash;
    };
  };
}
