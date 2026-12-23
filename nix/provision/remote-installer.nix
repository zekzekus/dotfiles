# In-memory NixOS installer that `make install REMOTE=...` starts with kexec on
# a machine running another Linux. The nixos-images module carries that
# machine's SSH host keys, authorized keys and addresses into the installer.
# Upstream replaces its release files in place, so build from flake.lock.
{
  nixpkgs,
  nixos-images,
}:
(nixpkgs.lib.nixosSystem {
  modules = [
    "${nixos-images}/nix/kexec-installer/module.nix"
    ({pkgs, ...}: {
      nixpkgs.hostPlatform = "x86_64-linux";
      environment.systemPackages = [pkgs.git];
      # The pinned netboot module picks up pkgs.symlinks as this argument.
      # Drop once nixos/modules/installer/netboot/netboot.nix passes it itself.
      nixpkgs.overlays = [(_: prev: {makeInitrdNG = args: prev.makeInitrdNG ({symlinks = {};} // args);})];
    })
  ];
})
.config
.system
.build
.kexecInstallerTarball
