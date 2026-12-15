# Linux-only graphical apps and user services. Loaded by the `graphical` profile
# only on Linux hosts. Not headless-safe by design.
{
  lib,
  pkgs,
  ...
}: {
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
