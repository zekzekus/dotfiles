c: let
  home = c.home-manager.users.zekus;
  others = builtins.filter (name: name != "zekus" && c.users.users.${name}.isNormalUser) (builtins.attrNames c.users.users);
  when = enabled: step:
    if enabled
    then [step]
    else [];
in
  builtins.concatStringsSep "\n" (
    [
      (
        if c.programs._1password.enable
        then "make keys  # restore personal SSH and GPG keys from 1Password"
        else "Restore personal SSH and GPG keys (make keys requires the 1Password CLI; see nix/docs/keys-setup.md)."
      )
    ]
    ++ map (name: "sudo passwd ${name}  # repeat after each recovery boot") others
    ++ when c.services.tailscale.enable "Enroll Tailscale separately: sudo tailscale up"
    ++ when (home.services.rex.enable or false) "Enroll Rex separately: see nix/docs/rex-setup.md"
    ++ when home.services.amp-runners.enable "Check Amp runners: see nix/docs/sops-setup.md#nixos-amp-runners"
  )
