# Only the reviewed single-disk layout can be written. Check disko's effective
# partition and filesystem devices too, not just the parent shown in the plan.
c: let
  inherit (c.disko) devices;
  inherit (devices.disk.main) device content;
  inherit (content) partitions;
  used = builtins.filter (k: builtins.substring 0 1 k != "_" && devices.${k} != {}) (builtins.attrNames devices);
  onDisk = p: n: p.device == "${device}-part${toString n}" && p.content.device == p.device;
in
  assert used == ["disk"] && builtins.attrNames devices.disk == ["main"];
  assert c.disko.rootMountPoint == "/mnt" && content.type == "gpt" && content.device == device;
  assert builtins.attrNames partitions == ["ESP" "root" "swap"];
  assert onDisk partitions.ESP 1 && onDisk partitions.swap 2 && onDisk partitions.root 3;
  assert partitions.ESP.type == "EF00" && partitions.swap.content.type == "swap";
  assert builtins.attrNames c.fileSystems == ["/" "/boot"];
  assert c.fileSystems."/".device == partitions.root.device && c.fileSystems."/".fsType == "ext4";
  assert c.fileSystems."/boot".device == partitions.ESP.device && c.fileSystems."/boot".fsType == "vfat"; device
