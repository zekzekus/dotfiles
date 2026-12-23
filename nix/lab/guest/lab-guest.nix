# DISPOSABLE LAB GUEST: services that would enroll or present a real external
# identity stay off, even after an ordinary `make nixos` inside the guest.
# Secrets in this snapshot are synthetic and encrypted to a lab-only key.
{
  common,
  lib,
  ...
}: {
  services.tailscale.enable = lib.mkForce false;
  # No NIC: keep Flatpak itself, but do not contact external app stores.
  systemd.services.flatpak-managed-install.enable = false;
  systemd.timers.flatpak-managed-install-timer.enable = false;
  home-manager.users.${common.username} = {
    services.amp-runners.enable = lib.mkForce false;
    services.rex.enable = lib.mkForce false;
  };
}
