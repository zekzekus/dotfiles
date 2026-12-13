{
  pkgs,
  config,
  common,
  ...
}: {
  programs.neovim = {
    enable = true;
    withRuby = false;
    withPython3 = false;
    sideloadInitLua = true;

    # Remove once our nixpkgs pin includes Neovim 0.13 and its bundled grammars.
    package = let
      parsers = import (pkgs.path + "/pkgs/by-name/ne/neovim-unwrapped/treesitter-parsers.nix") {
        inherit (pkgs) fetchurl;
      };
      neovim = pkgs.neovim-unwrapped.override {
        treesitter-parsers =
          parsers
          // {
            c.src = pkgs.fetchurl {
              url = "https://github.com/tree-sitter-grammars/tree-sitter-c/archive/v0.24.3.tar.gz";
              hash = "sha256:5dfc26299754bfec28fc91db880a16b32c67be28eef728222978b5ae923a00f7";
            };
            diff.src = pkgs.fetchurl {
              url = "https://github.com/tree-sitter-grammars/tree-sitter-diff/archive/v0.2.0.tar.gz";
              hash = "sha256:6092f7fd11e186d96d3c130fdbe8d03cfc426ee9cc62cf4a2112571b1b0372e6";
            };
            markdown.src = pkgs.fetchurl {
              url = "https://github.com/tree-sitter-grammars/tree-sitter-markdown/archive/v0.5.4.tar.gz";
              hash = "sha256:481ce2c1cce7b1130bc8455c186052bd0fa461f1ff488666994c6a3da7fca2ac";
            };
            vimdoc.src = pkgs.fetchurl {
              url = "https://github.com/neovim/tree-sitter-vimdoc/archive/v4.3.0.tar.gz";
              hash = "sha256:4c46119abf86fcb29bc66878eb9a37666a936589769bea2b76308cd2119dfaf5";
            };
          };
      };
    in
      neovim.overrideAttrs (final: _: {
        version = "0.13.0";
        src = pkgs.fetchFromGitHub {
          owner = "neovim";
          repo = "neovim";
          tag = "v${final.version}";
          hash = "sha256-eV7Ur/mQdD7X5rk3MNDKn+If/b/e72tuX1P+AM25z6I=";
        };
        # The pinned Linux wrapper still expects the pre-0.13 desktop filename.
        postInstall = pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
          mv "$out/share/applications/org.neovim.nvim.desktop" "$out/share/applications/nvim.desktop"
        '';
      });

    # Neovim bundles c, diff, lua, markdown, query, vim and vimdoc parsers; other
    # filetypes fall back to regex syntax highlighting.
    plugins = with pkgs.vimPlugins; [
      (nvim-treesitter.withPlugins (p: [
        p.bash
        p.clojure
        p.fish
        p.git_config
        p.git_rebase
        p.gitcommit
        p.gitignore
        p.go
        p.gomod
        p.haskell
        p.javascript
        p.jjdescription
        p.json
        p.kdl
        p.make
        p.nix
        p.nu
        p.python
        p.ruby
        p.rust
        p.toml
        p.tsx
        p.typescript
        p.yaml
      ]))
    ];
  };

  xdg.configFile."nvim" = {
    force = true;
    source = config.lib.file.mkOutOfStoreSymlink "${common.dotfilesDir}/nvim";
  };
}
