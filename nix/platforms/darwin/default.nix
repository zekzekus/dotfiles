{
  pkgs,
  config,
  common,
  lib,
  ...
}: let
  sopsCacheDir = "${config.home.homeDirectory}/.cache/sops-nix";
  sopsLogDir = "${config.home.homeDirectory}/Library/Logs/SopsNix";
in {
  imports = [
    ./modules/aerospace.nix
    ./modules/jankyborders.nix
  ];

  home = {
    packages = with pkgs; [
      glibtool
      mas # App Store CLI for `make brew-upgrade`
    ];

    file = {
      ".config/karabiner".source = config.lib.file.mkOutOfStoreSymlink "${common.dotfilesDir}/macosx/karabiner";
      ".config/omniwm/settings.luau".source = config.lib.file.mkOutOfStoreSymlink "${common.dotfilesDir}/macosx/omniwm/settings.luau";
      ".config/omniwm/init.luau".source = config.lib.file.mkOutOfStoreSymlink "${common.dotfilesDir}/macosx/omniwm/init.luau";
      ".hammerspoon/init.lua".source = config.lib.file.mkOutOfStoreSymlink "${common.dotfilesDir}/macosx/hammerspoon/init.lua";
    };

    # sops-install-secrets creates ~/.cache/sops-nix with 0751/0755 before
    # mounting its HFS+ RAM disk at secrets.d. Lock down the cache and log
    # directories, block Spotlight indexing, and set a sticky Time Machine
    # exclusion xattr (requires neither root nor Full Disk Access).
    activation.hardenSopsCache = lib.hm.dag.entryBetween ["setupLaunchAgents" "sops-nix"] ["writeBoundary"] ''
      sops_cache=${lib.escapeShellArg sopsCacheDir}
      sops_logs=${lib.escapeShellArg sopsLogDir}
      run mkdir -p ${lib.escapeShellArg "${config.home.homeDirectory}/.cache"} ${lib.escapeShellArg "${config.home.homeDirectory}/Library/Logs"}
      run install -d -m 700 "$sops_cache" "$sops_logs"
      run chmod 700 "$sops_cache" "$sops_logs"
      run install -m 600 /dev/null "$sops_cache/.metadata_never_index"
      run /usr/bin/tmutil addexclusion "$sops_cache"
    '';

    sessionPath = [
      "/opt/homebrew/bin"
      "/usr/local/bin" # Determinate Nix installs determinate-nixd here.
    ];

    sessionVariables = {
      HOMEBREW_NO_INSTALL_CLEANUP = 1;
    };
  };

  # Run the login-time sops-nix agent with umask 0077 so any directories or
  # logs it creates stay private even if ~/.cache was cleared.
  launchd.agents = lib.mkIf (config.sops.secrets != {}) {
    sops-nix.config.Umask = 63;
  };

  # Copy apps into ~/Applications/Home Manager Apps so Spotlight and Raycast
  # index them; the pinned stateVersion would otherwise default to symlinks.
  targets.darwin = {
    linkApps.enable = false;
    copyApps.enable = true;
  };

  programs.bash.enable = true;
}
