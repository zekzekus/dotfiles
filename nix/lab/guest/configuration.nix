# Keep the workstation and its isolation policy independent of hardware probes.
{
  imports = [./workstation.nix ./disk-config.nix ./lab-guest.nix];
}
