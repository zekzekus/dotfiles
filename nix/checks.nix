{
  nixpkgs,
  supportedSystems,
}: let
  forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
in {
  checks = forAllSystems (
    system: let
      pkgs = nixpkgs.legacyPackages.${system};
      nixFiles = pkgs.lib.fileset.toSource {
        root = ./..;
        fileset = pkgs.lib.fileset.fileFilter (file: file.hasExt "nix") ./..;
      };
      doctorSource = pkgs.lib.fileset.toSource {
        root = ./..;
        fileset = pkgs.lib.fileset.unions [
          ../flake.nix
          ./lib.nix
          ./doctor.nix
          ../Makefile
          ../scripts/doctor
          ../scripts/bootstrap
          ./provision/next-steps.nix
          ../scripts/enroll-age
          ../scripts/host-secrets
          ../scripts/restore-age
          ../scripts/restore-keys
          ../scripts/tests/test_doctor.py
          ../scripts/tests/test_bootstrap.py
        ];
      };
      updaterSource = pkgs.lib.fileset.toSource {
        root = ./..;
        fileset = pkgs.lib.fileset.unions [
          ../Makefile
          ../scripts/update-common.sh
          ../scripts/update-amp
          ../scripts/update-amp-acp
          ../scripts/update-grokbot
          ../scripts/update-helium
          ../scripts/update-neomacs
          ../scripts/update-emacs
          ../scripts/tests/test_updates.py
          ./profiles/graphical/emacs.nix
          ./modules/packages/amp.nix
          ./modules/packages/amp-acp.nix
          ./modules/packages/grokbot.nix
          ./modules/packages/helium.nix
          ./modules/packages/neomacs.nix
        ];
      };
    in {
      formatting = pkgs.runCommand "check-formatting" {buildInputs = [pkgs.alejandra];} ''
        alejandra --check ${nixFiles}
        touch $out
      '';
      deadnix = pkgs.runCommand "check-deadnix" {buildInputs = [pkgs.deadnix];} ''
        deadnix --fail ${nixFiles}
        touch $out
      '';
      statix = pkgs.runCommand "check-statix" {buildInputs = [pkgs.statix];} ''
        statix check ${nixFiles} --config ${./.statix.toml}
        touch $out
      '';
      doctor =
        pkgs.runCommand "check-doctor" {
          nativeBuildInputs = with pkgs; [bash python3 nix sops age git gnumake shellcheck];
        } ''
          export HOME=$TMPDIR/home
          mkdir -p "$HOME"
          cd ${doctorSource}
          shellcheck scripts/doctor scripts/restore-keys scripts/bootstrap scripts/restore-age scripts/host-secrets
          python3 -B -m unittest discover -s scripts/tests -v
          touch $out
        '';
      install-plan =
        pkgs.runCommand "check-install-plan" {
          nativeBuildInputs = with pkgs; [bash python3 jq gnumake git openssh shellcheck];
        } ''
          cd ${pkgs.lib.fileset.toSource {
            root = ./..;
            fileset = pkgs.lib.fileset.unions [../Makefile ../scripts/install-plan ../scripts/install ../scripts/install-inputs ../scripts/tests/test_install_plan.py];
          }}
          shellcheck scripts/install-plan scripts/install scripts/install-inputs
          python3 -B -m unittest discover -s scripts/tests -p test_install_plan.py -v
          touch $out
        '';
      updaters =
        pkgs.runCommand "check-updaters" {
          nativeBuildInputs = with pkgs; [bash python3 curl nix gnumake shellcheck];
        } ''
          export HOME=$TMPDIR/home
          mkdir -p "$HOME"
          cp -r ${updaterSource} source
          chmod -R u+w source
          patchShebangs source/scripts/update-*
          cd source
          shellcheck scripts/update-*
          python3 -B -m unittest discover -s scripts/tests -p test_updates.py -v
          touch $out
        '';
    }
  );

  formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.alejandra);

  devShells = forAllSystems (system: let
    pkgs = nixpkgs.legacyPackages.${system};
  in {
    default = pkgs.mkShellNoCC {
      packages = with pkgs; [
        alejandra
        deadnix
        statix
        nixd
        nil
        lua-language-server
        # entroly (https://github.com/juyterman1000/entroly):
        # `uv tool install entroly` then `entroly go`
        python3
        shellcheck
        sops
        age
        uv
      ];

      shellHook = ''
        export UV_PYTHON=${pkgs.python3}/bin/python3
        export PATH="$HOME/.local/bin:$PATH"
      '';
    };
  });
}
