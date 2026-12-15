{
  common,
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.services.amp-runners;
  amp = pkgs.callPackage ../packages/amp.nix {};

  # Discovery lists organize the personal and work accounts; both still run as
  # the same OS user rather than providing process isolation.
  runners = {
    personal = {
      discoverDirs = [
        "${common.homeDir}/devel/projects/personal"
        "${common.homeDir}/devel/projects/playground"
        "${common.homeDir}/devel/tools"
      ];
      # Amp has one depth per runner. Exclude tools' grandchildren to keep
      # this root at depth 1 while personal/playground retain depth 2.
      discoverExcludes = ["${common.homeDir}/devel/tools/*/*"];
      dirs = [];
    };
    work = {
      discoverDirs = ["${common.homeDir}/devel/projects/work"];
      discoverExcludes = [];
      dirs = ["${common.homeDir}/Documents/dev.zeko.miracle"];
    };
  };

  secretName = name: "amp-runner-${name}";
  runnerSecretNames = map secretName (builtins.attrNames runners);
  runnerSecretFile = name: ../../../secrets + "/${name}.env";

  runnerArgs = name: runner:
    [
      "--no-tui"
      "--runner-id=${cfg.hostId}-${name}"
      "--remote-control-terminal"
      "--no-serve-cwd"
      "--discover-depth=2"
    ]
    ++ map (dir: "--discover-dirs=${dir}") runner.discoverDirs
    ++ map (pattern: "--discover-exclude=${pattern}") runner.discoverExcludes
    ++ map (dir: "--dir=${dir}") runner.dirs;

  systemPath =
    if common.isDarwin
    then [
      "/etc/profiles/per-user/${common.username}/bin"
      "/nix/var/nix/profiles/default/bin"
      "/run/current-system/sw/bin"
      "/usr/bin"
      "/bin"
      "/usr/sbin"
      "/sbin"
    ]
    else [
      "/run/wrappers/bin"
      "/etc/profiles/per-user/${common.username}/bin"
      "/run/current-system/sw/bin"
    ];

  runnerEnvironment =
    common.sessionVariables
    // lib.optionalAttrs common.isDarwin {HOME = common.homeDir;}
    // cfg.extraEnvironment
    // {
      # Only the SOPS credential file may supply the account token.
      AMP_API_KEY = "";
      PATH = lib.concatStringsSep ":" (config.home.sessionPath ++ systemPath);
    };

  checkRunnerToken = pkgs.writeShellScript "check-amp-runner-token" ''
    if [ -z "''${AMP_API_KEY:-}" ]; then
      echo "The runner's SOPS environment file must set a nonempty AMP_API_KEY." >&2
      exit 1
    fi
  '';

  startRunner = pkgs.writeShellScript "start-amp-runner" ''
    set -euo pipefail
    unset AMP_API_KEY
    secret_file=$1
    shift

    # launchd has no EnvironmentFile or service ordering. Fail closed until
    # SOPS publishes the file; KeepAlive retries. Never source dotenv as code.
    if [[ ! -r "$secret_file" ]]; then
      echo "Waiting for the runner's SOPS credential file." >&2
      exit 1
    fi
    credentials=$(< "$secret_file")
    if [[ ! "$credentials" =~ ^AMP_API_KEY=([^[:space:]]+)$ ]]; then
      echo "The runner credential file must contain one nonempty, unquoted AMP_API_KEY assignment." >&2
      exit 1
    fi
    export AMP_API_KEY="''${BASH_REMATCH[1]}"
    unset credentials
    exec "$@"
  '';

  beforeServiceReload =
    if common.isDarwin
    then "setupLaunchAgents"
    else "reloadSystemd";
in {
  options.services.amp-runners = {
    enable = lib.mkEnableOption "Amp personal and work remote runners";

    hostId = lib.mkOption {
      type = lib.types.str;
      default = common.hostname;
      description = "Host prefix used in each runner's --runner-id (<hostId>-<name>).";
    };

    extraEnvironment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = {};
      description = "Additional environment variables passed to runner services.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !(builtins.hasAttr "AMP_API_KEY" cfg.extraEnvironment);
        message = "services.amp-runners.extraEnvironment must not set AMP_API_KEY; supply runner tokens via SOPS.";
      }
    ];

    # Create empty discovery roots before services load, never project/vault data.
    home.activation.createRunnerDirectories = lib.hm.dag.entryBetween [beforeServiceReload] ["writeBoundary"] ''
      run mkdir -p ${lib.escapeShellArgs (lib.concatMap (runner: runner.discoverDirs) (lib.attrValues runners))}
    '';

    sops = {
      age.keyFile = "${common.homeDir}/.config/sops/age/keys.txt";
      defaultSymlinkPath = lib.mkDefault "${common.homeDir}/.cache/sops-nix/secrets";
      defaultSecretsMountPoint = lib.mkDefault "${common.homeDir}/.cache/sops-nix/secrets.d";
      # Bootstrap without fake credentials. Missing files leave the corresponding
      # service unable to start, rather than using the interactive Amp account.
      secrets =
        lib.genAttrs
        (builtins.filter (name: builtins.pathExists (runnerSecretFile name)) runnerSecretNames)
        (name: {
          sopsFile = runnerSecretFile name;
          format = "dotenv";
          key = "";
          mode = "0600";
        });
    };

    systemd.user.services = lib.mkIf common.isLinux (
      lib.mapAttrs' (name: runner:
        lib.nameValuePair (secretName name) {
          Unit = {
            Description = "Amp ${name} remote runner";
            Requires = ["sops-nix.service"];
            After = ["sops-nix.service"];
          };
          Service = {
            Environment = lib.mapAttrsToList (key: value: "${key}=${value}") runnerEnvironment;
            EnvironmentFile = "%t/secrets/${secretName name}";
            ExecStartPre = checkRunnerToken;
            WorkingDirectory = builtins.head runner.discoverDirs;
            # Do not serve the discovery root itself, only the discovered checkouts.
            ExecStart = lib.concatStringsSep " " (["${amp}/bin/amp"] ++ runnerArgs name runner);
            Restart = "always";
            RestartSec = 5;
          };
          Install.WantedBy = ["default.target"];
        })
      runners
    );

    # LaunchAgents run during the user's login session, unlike NixOS lingering.
    launchd.agents = lib.mkIf common.isDarwin (
      lib.mapAttrs' (name: runner: let
        secret = secretName name;
        secretPath = config.sops.secrets.${secret}.path or "${config.sops.defaultSymlinkPath}/${secret}";
      in
        lib.nameValuePair secret {
          enable = true;
          config = {
            ProgramArguments =
              [
                "${startRunner}"
                secretPath
                "${amp}/bin/amp"
              ]
              ++ runnerArgs name runner;
            EnvironmentVariables = runnerEnvironment;
            WorkingDirectory = builtins.head runner.discoverDirs;
            RunAtLoad = true;
            KeepAlive = true;
            ThrottleInterval = 5;
            Umask = 63; # 0077: runner-created files and logs are private by default.
            StandardOutPath = "${common.homeDir}/Library/Logs/${secret}.log";
            StandardErrorPath = "${common.homeDir}/Library/Logs/${secret}.err.log";
          };
        })
      runners
    );
  };
}
