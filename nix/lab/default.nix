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

  # The machine a remote installation converts. Release directories are immutable.
  ubuntu = pkgs.fetchurl {
    url = "https://cloud-images.ubuntu.com/releases/noble/release-20261213/ubuntu-24.04-server-cloudimg-amd64.img";
    sha256 = "ce8aacfc51dca2628edf87901336f21d0443bb9961d8523e727f33d76c2c77e2";
  };

  # Tools the stock installer lacks, carried to offline guests on lab media
  # in place of `nix-shell -p gnumake`.
  guestTools = pkgs.buildEnv {
    name = "lab-guest-tools";
    paths = [pkgs.gnumake];
  };

  launcher = pkgs.writeShellApplication {
    name = "lab";
    # nix, nix-store and git come from the host so they match the installed
    # daemon and the source checkout.
    runtimeInputs = with pkgs; [qemu_kvm coreutils util-linux gnugrep gnused gawk gnutar gnumake diffutils e2fsprogs age sops openssh xorriso tinyproxy];
    # The launcher realises the installer only when a guest needs it, so
    # `lab check` stays read-only and reports what would be downloaded.
    runtimeEnv = {
      LAB_OVMF_CODE = "${pkgs.OVMF.fd}/FV/OVMF_CODE.fd";
      LAB_OVMF_VARS = "${pkgs.OVMF.fd}/FV/OVMF_VARS.fd";
      LAB_INSTALLER_DRV = builtins.unsafeDiscardOutputDependency installer.drvPath;
      LAB_UBUNTU_DRV = builtins.unsafeDiscardOutputDependency ubuntu.drvPath;
      LAB_ONLINE_HOSTS = ./online-hosts;
      LAB_GUEST_TEMPLATES = ./guest;
      LAB_GUEST_TOOLS = guestTools;
    };
    text = builtins.readFile ../../scripts/lab;
  };
in {
  packages = {
    lab = launcher;
    lab-installer = installer;
  };

  # Refusals and lifecycle with stubbed QEMU: no KVM, display or network.
  checks.lab =
    pkgs.runCommand "check-lab" {
      nativeBuildInputs = with pkgs; [bash python3 coreutils util-linux gnugrep gnused gawk gnutar e2fsprogs git age sops openssh shellcheck];
    } ''
      cd ${pkgs.lib.fileset.toSource {
        root = ../..;
        fileset = pkgs.lib.fileset.unions [../../scripts/lab ../../scripts/install-inputs ../../scripts/tests/test_lab.py ./guest];
      }}
      shellcheck scripts/lab
      python3 -B -m unittest discover -s scripts/tests -p test_lab.py -v
      touch $out
    '';
}
