# DISPOSABLE LAB GUEST: services that would enroll or present a real external
# identity stay off, even after an ordinary `make nixos` inside the guest.
# Secrets in this snapshot are synthetic and encrypted to a lab-only key.
{
  common,
  lib,
  options,
  ...
}: {
  config = lib.mkMerge [
    {services.tailscale.enable = lib.mkForce false;}
    # The recovery generation has no Home Manager; the full system does.
    (lib.optionalAttrs (options ? home-manager) {
      home-manager.users.${common.username} = {
        services.amp-runners.enable = lib.mkForce false;
        services.rex.enable = lib.mkForce false;
      };
    })
  ];
}
