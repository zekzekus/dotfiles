{
  pkgs,
  common,
  ...
}: let
  geforceNowWaylandDesktop = pkgs.writeTextFile {
    name = "geforcenow-wayland.desktop";
    executable = true;
    text = ''
      [Desktop Entry]
      Type=Application
      Name=GeForce NOW (Wayland test)
      Comment=Launch GeForce NOW using native Wayland
      Icon=com.nvidia.geforcenow
      Exec=${pkgs.coreutils}/bin/env NIXOS_OZONE_WL=1 ELECTRON_OZONE_PLATFORM_HINT=wayland ${pkgs.flatpak}/bin/flatpak run com.nvidia.geforcenow
      Terminal=false
      Categories=Game;
    '';
  };
in {
  imports = [
    ./hardware-configuration.nix
    ./flatpak.nix
  ];

  boot = {
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };

    # v4l2loopback for OBS virtual camera
    extraModulePackages = [
      (pkgs.linuxPackages.v4l2loopback.overrideAttrs (old: {
        # Temporary workaround: upstream installs depmod maps that collide
        # with the kernel's. NixOS generates them for the combined module tree.
        makeFlags = old.makeFlags ++ ["DEPMOD=true"];
      }))
    ];
    kernelModules = ["v4l2loopback"];
    extraModprobeConfig = ''
      options v4l2loopback devices=1 video_nr=1 card_label="OBS Cam" exclusive_caps=1
    '';
  };

  virtualisation = {
    podman = {
      enable = true;
      # `docker` -> `podman` alias; runs rootless as the invoking user.
      dockerCompat = true;
      # No rootful dockerSocket: docker-compose talks to the rootless user
      # socket via DOCKER_HOST (see the host Home Manager config), so the
      # `docker` CLI and docker-compose share one rootless namespace.
    };
  };

  networking = {
    hostName = common.hostname;
    networkmanager = {
      enable = true;
      plugins = with pkgs; [
        networkmanager-openvpn
      ];
    };
    firewall = {
      trustedInterfaces = ["tailscale0"];
      allowedTCPPorts = [53317]; # LocalSend
      allowedUDPPorts = [53317]; # LocalSend
      allowedUDPPortRanges = [
        {
          from = 60000;
          to = 60010;
        } # mosh on all interfaces (UDP, stateless - safe)
      ];
    };
  };

  # amd-pstate-epp: the performance governor also sets EPP to performance.
  powerManagement.cpuFreqGovernor = "performance";

  time.timeZone = "Europe/Istanbul";

  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "tr_TR.UTF-8";
      LC_IDENTIFICATION = "tr_TR.UTF-8";
      LC_MEASUREMENT = "tr_TR.UTF-8";
      LC_MONETARY = "tr_TR.UTF-8";
      LC_NAME = "tr_TR.UTF-8";
      LC_NUMERIC = "tr_TR.UTF-8";
      LC_PAPER = "tr_TR.UTF-8";
      LC_TELEPHONE = "tr_TR.UTF-8";
      LC_TIME = "tr_TR.UTF-8";
    };
  };

  fonts = {
    enableDefaultPackages = true;
    fontconfig = {
      enable = true;
      antialias = true;
      hinting = {
        enable = true;
        style = "slight";
      };
      subpixel = {
        rgba = "rgb";
        lcdfilter = "default";
      };
    };
    packages = with pkgs; [
      jetbrains-mono
      nerd-fonts.jetbrains-mono
      inter
    ];
  };

  console.useXkbConfig = true;

  services = {
    # NetworkManager hands DNS to resolved, so /etc/resolv.conf stays a fixed
    # 127.0.0.53 stub instead of being rewritten by resolvconf on every update.
    resolved.enable = true;
    kanata = {
      enable = true;
      keyboards = {
        logitech = {
          devices = [
            "/dev/input/by-id/usb-Logitech_USB_Receiver-event-kbd"
          ];
          extraDefCfg = "process-unmapped-keys yes";
          config = ''
            (defsrc caps)
            (deflayer default @caps-ctrl-esc)
            (defalias caps-ctrl-esc (tap-hold 200 200 esc lctl))
          '';
        };
      };
    };
    udev.extraRules = ''
      # Rules for Oryx web flashing and live training
      KERNEL=="hidraw*", ATTRS{idVendor}=="16c0", MODE="0660", GROUP="plugdev"
      KERNEL=="hidraw*", ATTRS{idVendor}=="3297", MODE="0660", GROUP="plugdev"

      # Legacy rules for live training over webusb (Not needed for firmware v21+)
      SUBSYSTEM=="usb", ATTR{idVendor}=="3297", MODE="0660", GROUP="plugdev"
      SUBSYSTEM=="usb", ATTR{idVendor}=="3297", ATTR{idProduct}=="1969", MODE="0660", GROUP="plugdev"
      SUBSYSTEM=="usb", ATTR{idVendor}=="feed", ATTR{idProduct}=="1307", MODE="0660", GROUP="plugdev"
      SUBSYSTEM=="usb", ATTR{idVendor}=="feed", ATTR{idProduct}=="6060", MODE="0660", GROUP="plugdev"

      # Wally Flashing rules for the Ergodox EZ
      ATTRS{idVendor}=="16c0", ATTRS{idProduct}=="04[789B]?", ENV{ID_MM_DEVICE_IGNORE}="1"
      ATTRS{idVendor}=="16c0", ATTRS{idProduct}=="04[789A]?", ENV{MTP_NO_PROBE}="1"
      SUBSYSTEMS=="usb", ATTRS{idVendor}=="16c0", ATTRS{idProduct}=="04[789ABCD]?", MODE="0660", GROUP="plugdev"
      KERNEL=="ttyACM*", ATTRS{idVendor}=="16c0", ATTRS{idProduct}=="04[789B]?", MODE="0660", GROUP="plugdev"

      # Keymapp / Wally Flashing rules for the Moonlander and Planck EZ
      SUBSYSTEMS=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="df11", MODE="0660", GROUP="plugdev", SYMLINK+="stm32_dfu"
      # Keymapp Flashing rules for the Voyager
      SUBSYSTEMS=="usb", ATTRS{idVendor}=="3297", MODE="0660", GROUP="plugdev", SYMLINK+="ignition_dfu"
    '';
    tailscale.enable = true;
    openssh = {
      enable = true;
      openFirewall = false; # only allow via Tailscale, not on LAN/WAN
      settings = {
        PermitRootLogin = "no";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        X11Forwarding = false;
        MaxAuthTries = 3;
        ClientAliveInterval = 300;
        ClientAliveCountMax = 2;
      };
      listenAddresses = [
        {
          addr = "0.0.0.0"; # will be restricted by firewall
          port = 22;
        }
      ];
    };
    xserver = {
      enable = true;
      xkb = {
        layout = "tr";
        variant = "alt";
      };
    };
    # Keep Niri as the host-wide fallback for SDDM. SDDM does not provide a
    # declarative per-user default session; Asya and Mehmet can select Plasma
    # (Wayland) in the session chooser when they first log in.
    displayManager.defaultSession = "niri";
    desktopManager.plasma6.enable = true;
    # Always-on-AC desktop: no power profiles. Plasma enables the daemon by
    # default, and its power-saver profile disables CPU boost, which starves
    # software video encoding in browser calls.
    power-profiles-daemon.enable = false;
    printing.enable = true;
    pipewire = {
      alsa.support32Bit = true;
      # Keep Bluetooth headphones on A2DP; switch to HSP/HFP manually when the
      # headset mic is needed. AAC (Apple/Beats native) ships with PipeWire's
      # bluez5 codec plugins and is negotiated without extra settings.
      wireplumber.extraConfig."51-bluetooth-a2dp" = {
        "monitor.bluez.properties" = {
          "bluez5.enable-sbc-xq" = true;
          "bluez5.enable-hw-volume" = true;
        };
        "wireplumber.settings"."bluetooth.autoswitch-to-headset-profile" = false;
      };
    };
    blueman.enable = true;
    pcscd.enable = true;
  };

  hardware = {
    bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings = {
        General = {
          Experimental = true;
          FastConnectable = true;
        };
        Policy = {
          AutoEnable = true;
        };
      };
    };
    enableAllFirmware = true;
    firmware = [pkgs.linux-firmware];
    i2c.enable = true;
  };

  xdg.portal = {
    extraPortals = [pkgs.kdePackages.xdg-desktop-portal-kde];
    config = {
      kde.default = ["kde" "gtk"];
      plasma.default = ["kde" "gtk"];
    };
  };

  programs = {
    gpu-screen-recorder.enable = true;
    nix-ld.enable = true;
    ssh.askPassword = pkgs.lib.mkForce "${pkgs.seahorse.out}/libexec/seahorse/ssh-askpass";
    _1password.enable = true;
    _1password-gui = {
      enable = true;
      polkitPolicyOwners = [common.username];
    };
  };

  # Increase file descriptor limits to prevent "Too many open files" during Nix builds
  systemd.services.nix-daemon.serviceConfig.LimitNOFILE = 1048576;
  systemd.tmpfiles.rules = [
    "d /home/mehmet/Desktop 0755 mehmet users -"
    "L+ /home/mehmet/Desktop/geforcenow-wayland.desktop - mehmet users - ${geforceNowWaylandDesktop}"
  ];
  security.pam.loginLimits = [
    {
      domain = "*";
      type = "soft";
      item = "nofile";
      value = "131072";
    }
    {
      domain = "*";
      type = "hard";
      item = "nofile";
      value = "131072";
    }
  ];

  users = {
    groups.plugdev = {};

    users = {
      asya = {
        isNormalUser = true;
        description = "Asya";
      };

      mehmet = {
        isNormalUser = true;
        description = "Mehmet";
      };

      ${common.username} = {
        uid = 1000;
        isNormalUser = true;
        description = common.userFullName;
        linger = true;
        extraGroups = [
          "networkmanager"
          "wheel"
          "input"
          "i2c"
          "plugdev"
          "kvm"
          "dialout"
        ];
        packages = with pkgs; [
          fish
          nushell
        ];
        shell = pkgs.nushell;
      };
    };
  };

  nixpkgs.config.allowUnfree = true;

  nix = {
    settings = {
      experimental-features = ["nix-command" "flakes"];
      trusted-users = ["root" common.username];
      # Autolith's CI cache serves its prebuilt SBCL images (graphical profile).
      extra-substituters = [
        "https://install.determinate.systems"
        "https://devenv.cachix.org"
        "https://ci.chakany.systems/projects/autolith/nix-cache"
      ];
      extra-trusted-public-keys = [
        "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM="
        "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
        "ci.chakany.systems-1:ddcAi38+Jg66LGr9n74yz4Qb5iBTRdBxMWk6exKKJyc="
      ];
      cores = 0;
      eval-cores = 0;
      keep-outputs = true;
      keep-derivations = true;
      auto-optimise-store = true;
      download-attempts = 3;
      fallback = true;
      http-connections = 50;
      max-substitution-jobs = 32;
      fsync-metadata = false;
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  environment = {
    systemPackages = with pkgs; [
      vim
      git
      unzip
      gnumake
      home-manager
      ddcutil
      docker-compose
    ];
  };

  system.stateVersion = "25.05";
}
