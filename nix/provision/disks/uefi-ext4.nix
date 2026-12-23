# Single-disk UEFI layout: 1 GiB ESP, 8 GiB swap and an ext4 root, owned by
# disko. Import it from a host's disk-config.nix, which names the target by a
# stable ID: disko.devices.disk.main.device = "/dev/disk/by-id/...".
# Unencrypted; confirm sizes and encryption before using it on real hardware.
{disko, ...}: {
  imports = [disko.nixosModules.disko];

  disko.devices.disk.main = {
    type = "disk";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = ["umask=0077"];
          };
        };
        swap = {
          size = "8G";
          content.type = "swap";
        };
        root = {
          size = "100%";
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = "/";
          };
        };
      };
    };
  };
}
