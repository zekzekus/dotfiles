# DISPOSABLE LAB GUEST: written by `lab prepare` into an isolated snapshot in
# place of the physical host's file. QEMU q35 hardware, storage owned by disko
# (disk-config.nix) and the lab's isolation overrides (lab-guest.nix). Both the
# recovery and the full system import this file, so a rebuild inside the guest
# keeps all three.
{modulesPath, ...}: {
  imports = [
    (modulesPath + "/profiles/qemu-guest.nix")
    ./disk-config.nix
    ./lab-guest.nix
  ];

  boot.initrd.availableKernelModules = ["ahci" "xhci_pci" "virtio_pci" "virtio_blk" "sr_mod"];
  nixpkgs.hostPlatform = "x86_64-linux";
}
