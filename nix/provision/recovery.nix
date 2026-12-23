# Recovery generation: the first system an installation writes. A console
# login for the managed account with sudo, networking and the tools needed to
# restore credentials and switch to the full host (`make bootstrap`). No Home
# Manager, desktop, personal services or SSH server. Hardware and storage come
# from the host directory, shared with the full system (see mkRecoverySystem).
{
  common,
  lib,
  pkgs,
  ...
}: {
  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  networking = {
    hostName = common.hostname;
    networkmanager.enable = true;
  };

  users.users.${common.username} = {
    uid = 1000;
    isNormalUser = true;
    description = common.userFullName;
    extraGroups = ["wheel" "networkmanager"];
  };

  nix.settings = {
    experimental-features = ["nix-command" "flakes"];
    trusted-users = ["root" common.username];
  };

  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "1password-cli";

  # Bootstrap and doctor prerequisites: checkout, Make, secrets and 1Password.
  environment.systemPackages = with pkgs; [
    git
    gnumake
    age
    sops
    _1password-cli
    jq
    vim
  ];

  # Must match the full system of the same host.
  system.stateVersion = "25.05";
}
