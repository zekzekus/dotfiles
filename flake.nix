{
  description = "Flake based multi-platform-host setup of zekus";

  nixConfig = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://hyprland.cachix.org"
      "https://devenv.cachix.org"
      "https://ci.chakany.systems/projects/autolith/nix-cache"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      "ci.chakany.systems-1:ddcAi38+Jg66LGr9n74yz4Qb5iBTRdBxMWk6exKKJyc="
    ];
  };

  inputs = {
    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/*";
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/preview.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hey-cli = {
      url = "github:basecamp/hey-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    basecamp-cli = {
      url = "github:basecamp/basecamp-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    delta-nix = {
      url = "github:zed-industries/delta-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Keep upstream nixpkgs pins so the binary caches match (see nixConfig).
    devenv.url = "github:cachix/devenv/latest";
    autolith.url = "github:lambda-symbolics/autolith";

    # Encrypted secrets (age-backed). Provides the home-manager `sops` module,
    # wired into the base layer in nix/lib.nix so every host can decrypt secrets.
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-homebrew.url = "github:zhaofengli-wip/nix-homebrew";

    hyprland.url = "github:hyprwm/Hyprland";

    stylix = {
      url = "github:danth/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    practicalli-clojure-cli-config = {
      url = "github:practicalli/clojure-cli-config";
      flake = false;
    };

    nix-flatpak.url = "github:gmodena/nix-flatpak?ref=latest";

    # Declarative partitioning for hosts whose storage is installed from
    # nix/provision (a host's disk-config.nix); existing UUID mounts are untouched.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    nixpkgs,
    home-manager,
    rex,
    hey-cli,
    basecamp-cli,
    devenv,
    llm-agents,
    delta-nix,
    autolith,
    sops-nix,
    determinate,
    nix-darwin,
    nix-homebrew,
    stylix,
    hyprland,
    practicalli-clojure-cli-config,
    nix-flatpak,
    disko,
    ...
  }: let
    overlays = [
      (import ./nix/temporary-overlays.nix)
      llm-agents.overlays.shared-nixpkgs
    ];

    # Profile registry: named, opt-in role bundles selected per-host via
    # `profiles = [ ... ]`. Orthogonal to OS family (darwin/linux) and management
    # target (nixos/darwin/generic-linux). A profile may contribute homeModules,
    # homeSpecialArgs, systemModules and systemSpecialArgs.
    profileRegistry = {
      # Any host with a display. Cross-platform GUI apps; Linux-only GUI gated inside.
      graphical.homeModules = [./nix/profiles/graphical];

      # Hyprland/Niri/Noctalia home configuration plus NixOS session prerequisites.
      # Requires Linux + "graphical"; foreign distros must supply the OS side.
      wayland = {
        homeModules = [
          stylix.homeModules.stylix
          ./nix/profiles/wayland
        ];
        homeSpecialArgs = {inherit hyprland;};
        systemModules = [./nix/profiles/wayland/system.nix];
        systemSpecialArgs = {inherit hyprland;};
      };
    };

    lib = import ./nix/lib.nix {
      inherit
        nixpkgs
        home-manager
        sops-nix
        nix-darwin
        nix-homebrew
        disko
        overlays
        profileRegistry
        ;
      extraHomeSpecialArgs = {inherit hey-cli basecamp-cli devenv delta-nix autolith practicalli-clojure-cli-config;};
    };

    inherit (lib) mkNixosSystem mkRecoverySystem mkDarwinSystem mkHomeConfiguration;

    # Disposable VM lab tooling; never part of `hosts` or `lib.setup`.
    lab = import ./nix/lab {inherit nixpkgs;};

    ci = import ./nix/checks.nix {
      inherit nixpkgs;
      supportedSystems = ["x86_64-linux" "aarch64-darwin"];
    };

    # Hosts: one entry per machine — the single source of truth for its system,
    # profiles, and system-level wiring. Every output below derives from this,
    # so a machine that appears in several outputs (e.g. `nixos` in both
    # nixosConfigurations and homeConfigurations) can never drift. Every entry
    # declares hostname, system and profiles (use [] for headless).
    hosts = {
      nixos = {
        hostname = "nixos";
        system = "x86_64-linux";
        profiles = ["graphical" "wayland"];
        homeModules = [rex.homeManagerModules.default];
        systemModules = [
          determinate.nixosModules.default
          nix-flatpak.nixosModules.nix-flatpak
        ];
      };

      mac-machine = {
        hostname = "mac-machine";
        system = "aarch64-darwin";
        profiles = ["graphical"];
      };
    };

    # Copy the matching directory and entry into `hosts` for a real machine.
    # Kept separate so doctor/activation cannot select fixture hardware.
    exampleHosts = {
      example-nixos = {
        hostname = "example-nixos";
        system = "x86_64-linux";
        profiles = ["graphical" "wayland"];
      };
      example-darwin = {
        hostname = "example-darwin";
        system = "aarch64-darwin";
        profiles = ["graphical"];
      };
      example-headless = {
        hostname = "example-headless";
        system = "x86_64-linux";
        profiles = [];
      };
    };

    examplePackages = {
      example-nixos = (mkNixosSystem exampleHosts.example-nixos).config.system.build.toplevel;
      example-darwin = (mkDarwinSystem exampleHosts.example-darwin).system;
      example-headless = (mkHomeConfiguration exampleHosts.example-headless).activationPackage;
    };

    nixosConfigurations = {
      nixos = mkNixosSystem hosts.nixos;
    };

    # The installable first generation of each NixOS host (nix/provision).
    # A separate output so doctor and normal rebuilds never select it.
    recoveryConfigurations =
      builtins.mapAttrs (name: _: mkRecoverySystem hosts.${name}) nixosConfigurations;

    darwinConfigurations = {
      mac-machine = mkDarwinSystem hosts.mac-machine;
    };

    homeConfigurations = {
      "zekus@nixos" = mkHomeConfiguration {
        inherit (hosts.nixos) hostname system profiles homeModules;
        target = "nixos"; # standalone HM on NixOS — do NOT enable genericLinux
      };
    };

    # `nix flake check` evaluates nixosConfigurations on its own, but skips the
    # non-standard darwinConfigurations/homeConfigurations outputs. These checks
    # force full evaluation (instantiation only — nothing is built) so eval
    # breakage in those configs surfaces in `make check`.
    mkEvalCheck = system: name: drv: let
      pkgs = nixpkgs.legacyPackages.${system};
    in
      pkgs.runCommand "eval-${name}" {} ''
        echo ${builtins.unsafeDiscardStringContext drv.drvPath} > $out
      '';

    evalChecks = {
      x86_64-linux =
        {
          eval-recovery-nixos =
            mkEvalCheck "x86_64-linux" "recovery-nixos"
            recoveryConfigurations.nixos.config.system.build.toplevel;
          eval-home-zekus-nixos =
            mkEvalCheck "x86_64-linux" "home-zekus-nixos"
            homeConfigurations."zekus@nixos".activationPackage;
          eval-home-headless-linux =
            mkEvalCheck "x86_64-linux" "home-headless-linux"
            (mkHomeConfiguration {
              hostname = "eval-headless";
              system = "x86_64-linux";
              profiles = [];
            }).activationPackage;
          eval-home-graphical-linux =
            mkEvalCheck "x86_64-linux" "home-graphical-linux"
            (mkHomeConfiguration {
              hostname = "eval-graphical";
              system = "x86_64-linux";
              profiles = ["graphical"];
            }).activationPackage;
        }
        // lab.checks;
      aarch64-darwin.eval-darwin-mac-machine =
        mkEvalCheck "aarch64-darwin" "darwin-mac-machine"
        darwinConfigurations.mac-machine.system;
    };
  in {
    inherit nixosConfigurations recoveryConfigurations darwinConfigurations homeConfigurations;

    # Dependency-free setup facts. doctor imports outputs with unused inputs
    # left empty, so keep this projection independent of module/package eval.
    lib.setup = {
      hosts =
        builtins.mapAttrs (_: host: {
          inherit (host) hostname system profiles;
          common = lib.mkCommon host.system;
        })
        hosts;
      outputs = {
        darwin = builtins.attrNames darwinConfigurations;
        nixos = builtins.attrNames nixosConfigurations;
        home = builtins.attrNames homeConfigurations;
      };
      profiles = builtins.attrNames profileRegistry;
    };

    # Evaluate EVERY copyable example on either supported check platform,
    # including Darwin on Linux. drvPath forces system assertions and package
    # instantiation, but does not build the target closure or run activation.
    checks = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-darwin"] (system:
      ci.checks.${system}
      // evalChecks.${system}
      // nixpkgs.lib.mapAttrs' (name: drv:
        nixpkgs.lib.nameValuePair "eval-${name}" (mkEvalCheck system name drv))
      examplePackages);
    packages = {
      x86_64-linux =
        {
          inherit (examplePackages) example-nixos example-headless;
        }
        // lab.packages;
      aarch64-darwin = {inherit (examplePackages) example-darwin;};
    };
    inherit (ci) formatter devShells;
  };
}
