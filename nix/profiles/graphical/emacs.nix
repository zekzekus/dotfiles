{
  autolith,
  common,
  config,
  pkgs,
  ...
}: let
  # Upstream's sly and agent-shell integration, from the locked flake input.
  autolithEmacs = epkgs:
    epkgs.melpaBuild {
      pname = "autolith";
      version = pkgs.lib.fileContents "${autolith}/VERSION";
      src = "${autolith}/lodes/emacs";
      files = ''("autolith.el")'';
      packageRequires = with epkgs; [sly agent-shell];
    };
  link = name: config.lib.file.mkOutOfStoreSymlink "${common.dotfilesDir}/emacs/${name}";
  enableNeomacs = pkgs.stdenv.hostPlatform.system == "x86_64-linux";
  deps = config.programs.emacs.finalPackage.deps;
  # Keep both extensions on the same Ghostel, without nixpkgs' Zig build.
  ghostelPackages = epkgs:
    epkgs.overrideScope (_: prev: {
      ghostel = prev.ghostel.overrideAttrs (old: let
        version = "0.69.0";
        asset =
          {
            x86_64-linux = {
              name = "ghostel-module-x86_64-linux.so";
              hash = "sha256-qSAAT26ArCw/mrSfMAtZ9TBItZBi5Ci5j2EvE3cLldM=";
            };
            aarch64-darwin = {
              name = "ghostel-module-aarch64-macos.dylib";
              hash = "sha256-HGYXz7KovK48GiaoBFu+SGe5Y533hkXiAJ7ceLqD7SY=";
            };
          }.${
            pkgs.stdenv.hostPlatform.system
          };
        binary = pkgs.fetchurl {
          url = "https://github.com/dakra/ghostel/releases/download/v${version}/${asset.name}";
          inherit (asset) hash;
        };
      in
        assert pkgs.lib.assertMsg (old.version == version) "Run make update-emacs to match Ghostel to nixpkgs"; {
          zig = null;
          zigDeps = null;
          preBuild = ''
            install -m 555 ${binary} ghostel-module${pkgs.stdenv.hostPlatform.extensions.sharedLibrary}
            echo ${old.version} > ghostel-module.version
          '';
        });
    });

  # parinfer-rust-mode needs the Emacs fork, not pkgs.parinfer-rust.
  parinferVersion = "0.4.7";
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
    extraPackages = epkgs: let
      terminal = ghostelPackages epkgs;
    in
      with epkgs; [
        evil
        evil-collection
        evil-commentary
        evil-surround
        terminal.ghostel
        terminal.evil-ghostel
        terminal.consult-ghostel
        vertico
        orderless
        marginalia
        consult
        corfu
        dirvish
        dumb-jump
        embark
        embark-consult
        magit
        envrc
        sly
        agent-shell
        (autolithEmacs epkgs)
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

  # Autolith's default package bundles the terminal client with the AUI GUI.
  home.packages =
    [autolith.packages.${pkgs.stdenv.hostPlatform.system}.default]
    ++ pkgs.lib.optional enableNeomacs (import ../../modules/packages/neomacs.nix {inherit pkgs;});

  # Link individual entries so each editor writes generated files outside the checkout.
  xdg.configFile = let
    shared = dir: {
      "${dir}/init.el".source = link "init.el";
      "${dir}/lisp".source = link "lisp";
      "${dir}/themes".source = link "themes";
      "${dir}/parinfer-rust/${parinfer.name}".source = pkgs.fetchurl {
        url = "https://github.com/justinbarclay/parinfer-rust-emacs/releases/download/v${parinferVersion}/${parinfer.name}";
        inherit (parinfer) hash;
      };
    };
  in
    shared "emacs"
    // {"emacs/early-init.el".source = link "early-init.el";}
    // {"autolith/init.lisp".source = config.lib.file.mkOutOfStoreSymlink "${common.dotfilesDir}/autolith/init.lisp";}
    // pkgs.lib.optionalAttrs enableNeomacs (shared "neomacs"
      // {
        "neomacs/early-init.el".text = ''
          ;;; early-init.el --- Neomacs startup -*- lexical-binding: t; -*-
          (defvar zek-editor-directory "neomacs/")
          (setq package-directory-list '("${deps}/share/emacs/site-lisp/elpa"))
          (add-to-list 'treesit-extra-load-path "${deps}/lib/")
          (load "${link "early-init.el"}" nil t t)
        '';
      });
}
