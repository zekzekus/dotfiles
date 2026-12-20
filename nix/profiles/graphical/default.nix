# Graphical profile: opt-in role for any host with a display (GUI apps).
# Selected per-host via `profiles = ["graphical"]`. Cross-platform GUI bits live
# here; Linux-only GUI apps are gated into ./linux. Keep Wayland session/compositor
# config out of here — that belongs in the `wayland` profile.
#
# Note: the Linux gate uses `common.isLinux` (a specialArg) rather than
# `pkgs.stdenv.hostPlatform.isLinux`, because branching `imports` on a regular module arg
# (pkgs/config) triggers infinite recursion.
{
  lib,
  common,
  pkgs,
  ...
}: {
  imports =
    [
      ./acme.nix
      ./awscli.nix
      ./emacs.nix
      ./ghostty.nix
      ./obsidian.nix
      ./zed-editor.nix
    ]
    ++ lib.optional common.isLinux ./linux;

  home.packages = with pkgs; [
    localsend
    spotify
  ];
}
