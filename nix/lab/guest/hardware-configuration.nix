# Match the pinned installer's q35 probe for the offline prebuild. Installation
# replaces this file, so it must not carry storage or isolation policy.
{modulesPath, ...}: {
  imports = [(modulesPath + "/profiles/qemu-guest.nix")];

  boot.initrd.availableKernelModules = ["virtio_pci" "xhci_pci" "ahci" "sr_mod" "virtio_blk"];
  nixpkgs.hostPlatform = "x86_64-linux";
}
