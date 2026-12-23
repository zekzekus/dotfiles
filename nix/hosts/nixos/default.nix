# Host-specific Home Manager config for the `nixos` workstation.
#
# The Wayland desktop session (Hyprland/Niri/Noctalia/stylix/…) lives in the
# reusable `wayland` profile, GUI apps in `graphical`, and Amp remote runners
# in `services.amp-runners`. Put only genuinely machine-specific Home Manager
# overrides here.
{
  common,
  lib,
  ...
}: let
  dockerHost = "unix:///run/user/1000/podman/podman.sock";
in {
  imports = [./qmd.nix];

  services.amp-runners = {
    enable = true;
    extraEnvironment.DOCKER_HOST = dockerHost;
  };

  # The NixOS account already has linger enabled, so this personal server starts
  # at boot and survives logout. Only its enrolling Tailscale owner may connect.
  services.rex = {
    enable = true;
    tailscale = {
      enable = true;
      hostname = "${common.hostname}-rex";
      allowTailnetMembers = false;
    };
  };

  # This is intentionally user-scoped: the rootless Podman socket belongs to
  # Zekus (uid 1000), not to the other local accounts.
  home.sessionVariables.DOCKER_HOST = dockerHost;

  sops = {
    age.keyFile = "${common.homeDir}/.config/sops/age/keys.txt";
    # Override the cross-platform cache paths: plaintext belongs on runtime
    # tmpfs on this host. Existing SSH Include paths remain stable symlinks.
    defaultSymlinkPath = lib.mkForce "%r/secrets";
    defaultSecretsMountPoint = lib.mkForce "%r/secrets.d";
  };
}
