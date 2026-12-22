# Disposable QEMU/KVM recovery lab (Linux controller only). Everything is
# pinned by flake.lock: QEMU, OVMF firmware and the standard minimal installer.
{nixpkgs}: let
  system = "x86_64-linux";
  pkgs = nixpkgs.legacyPackages.${system};

  installer =
    (nixpkgs.lib.nixosSystem {
      modules = [
        "${nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
        {nixpkgs.hostPlatform = system;}
      ];
    })
    .config
    .system
    .build
    .isoImage;
in {
  inherit installer;

  launcher = pkgs.writeShellApplication {
    name = "lab";
    # nix-store comes from the host so it matches the installed daemon.
    runtimeInputs = with pkgs; [qemu_kvm coreutils util-linux gnugrep gnused gawk];
    # The launcher realises the installer only when a guest needs it, so
    # `lab check` stays read-only and reports what would be downloaded.
    runtimeEnv = {
      LAB_OVMF_CODE = "${pkgs.OVMF.fd}/FV/OVMF_CODE.fd";
      LAB_OVMF_VARS = "${pkgs.OVMF.fd}/FV/OVMF_VARS.fd";
      LAB_INSTALLER_DRV = builtins.unsafeDiscardOutputDependency installer.drvPath;
    };
    text = builtins.readFile ../../scripts/lab;
  };

  # Refusals and lifecycle with stubbed QEMU: no KVM, display or network.
  check =
    pkgs.runCommand "check-lab" {
      nativeBuildInputs = with pkgs; [bash python3 coreutils util-linux gnugrep gnused gawk shellcheck];
    } ''
      cd ${pkgs.lib.fileset.toSource {
        root = ../..;
        fileset = pkgs.lib.fileset.unions [../../scripts/lab ../../scripts/tests/test_lab.py];
      }}
      shellcheck scripts/lab
      python3 -B -m unittest discover -s scripts/tests -p test_lab.py -v
      touch $out
    '';
}
