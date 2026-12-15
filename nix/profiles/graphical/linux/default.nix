# Linux-only graphical apps and user services. Loaded by the `graphical` profile
# only on Linux hosts. Not headless-safe by design.
{
  delta-nix,
  lib,
  pkgs,
  ...
}: let
  deltaPkg = delta-nix.packages.${pkgs.stdenv.hostPlatform.system}.delta;
  # Expose Zed's Delta CLI as `delta-editor` so it does not collide with
  # `git-delta` (`programs.delta`) on `$PATH/delta`, while preserving the
  # official desktop entry, icons, and wrapped runtime environment.
  deltaEditor = pkgs.runCommand "delta-editor-${deltaPkg.version}" {} ''
    mkdir -p "$out/bin" "$out/share/applications"
    cat > "$out/bin/delta-editor" <<'EOF'
    #!${pkgs.runtimeShell}
    exec "${deltaPkg}/bin/delta" "$@"
    EOF
    chmod +x "$out/bin/delta-editor"
    if [ -e "${deltaPkg}/bin/delta-app" ]; then
      ln -s "${deltaPkg}/bin/delta-app" "$out/bin/delta-app"
    fi
    ln -s "${deltaPkg}/share/icons" "$out/share/icons"
    for f in "${deltaPkg}"/share/applications/*.desktop; do
      ln -s "$f" "$out/share/applications/$(basename "$f")"
    done
  '';
in {
  imports = [
    ./media.nix
  ];

  # Signing from non-interactive clients can prompt on the desktop.
  services.gpg-agent.pinentry.package = pkgs.pinentry-qt;

  programs = {
    chromium.enable = true;

    obs-studio = {
      enable = true;
      plugins = with pkgs.obs-studio-plugins; [
        obs-pipewire-audio-capture # PipeWire audio capture
        droidcam-obs
      ];
    };
  };

  home.packages = with pkgs;
    [
      deltaEditor
      llm-agents.amp-desktop
      llm-agents.claude-desktop
      chatgpt
      appimage-run
      showmethekey
      droidcam
      cameractrls-gtk4
    ]
    ++ lib.optionals (pkgs.stdenv.hostPlatform.system == "x86_64-linux") [
      slack
      (callPackage ../../../modules/packages/amp-acp.nix {})
      (callPackage ../../../modules/packages/grokbot.nix {})
      (callPackage ../../../modules/packages/helium.nix {})
    ];

  # 1Password GUI autostart (moved out of the shared ssh module so headless
  # hosts don't pull in the GUI package).
  systemd.user.services.onepassword = {
    Unit = {
      Description = "1Password";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "${pkgs._1password-gui}/bin/1password --silent";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install.WantedBy = ["graphical-session.target"];
  };
}
