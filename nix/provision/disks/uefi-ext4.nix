# Single-disk UEFI layout: 1 GiB ESP, 8 GiB swap and an ext4 root, owned by
# disko. Import it from a host's disk-config.nix, which names the target by a
# stable ID: disko.devices.disk.main.device = "/dev/disk/by-id/...".
# Unencrypted; confirm sizes and encryption before using it on real hardware.
{
  config,
  disko,
  ...
}: let
  # Partition labels can collide with those on a second installed disk.
  inherit (config.disko.devices.disk.main) device;
in {
  imports = [disko.nixosModules.disko];

  disko.devices.disk.main = {
    type = "disk";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          priority = 1;
          device = "${device}-part1";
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
          priority = 2;
          device = "${device}-part2";
          size = "8G";
          type = "8200";
          content.type = "swap";
        };
        root = {
          priority = 3;
          device = "${device}-part3";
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
