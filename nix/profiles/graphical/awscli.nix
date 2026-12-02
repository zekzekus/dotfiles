# AWS CLI without plaintext credentials: each IAM user's access key is read
# from 1Password on demand and used only to assume MFA-protected roles. Role
# and MFA ARNs (they contain account IDs) live in sops. See docs/aws-setup.md.
# Graphical-only: `op` authenticates through the 1Password desktop app.
{
  config,
  lib,
  pkgs,
  ...
}: let
  awsSopsFile = ../../../secrets/aws.yaml;
  hasAwsSecrets = builtins.pathExists awsSopsFile;

  # One IAM user per account, whose access key lives in 1Password (`op` is the
  # field-less item reference) and may only assume the account's roles. Each
  # role is a profile; its session name must be what the role's trust policy
  # expects. secrets/aws.yaml holds `<account>/mfa-serial` and
  # `<profile>/role-arn` for every entry here, or the build fails.
  accounts = {
    personal-hey = {
      op = "op://Personal/aws-personal-hey";
      region = "eu-central-1";
      sessionName = config.home.username;
      roles.personal-hey = {};
    };
    # Roles are managed by the account's administrator.
    miracle-genesis = {
      op = "op://Personal/aws-miracle-genesis";
      region = "eu-west-1";
      sessionName = "zekeriya.koc";
      roles = {
        miracle-genesis = {};
        miracle-genesis-ergo = {};
      };
    };
  };

  # credential_process helper. Uses `op` from PATH: on NixOS only the setgid
  # wrapper may talk to the desktop app, and macOS uses the Homebrew cask.
  opCredentials = pkgs.writeShellApplication {
    name = "aws-op-credentials";
    text = ''
      ref="$1"
      shift
      op inject "$@" <<EOF
      {"Version": 1, "AccessKeyId": "{{ $ref/access-key-id }}", "SecretAccessKey": "{{ $ref/secret-access-key }}"}
      EOF
    '';
  };

  secret = name: field: {
    name = "aws-${name}-${field}";
    value = {
      sopsFile = awsSopsFile;
      key = "${name}/${field}";
    };
  };
  placeholder = name: field: config.sops.placeholder.${(secret name field).name};

  awsConfig = lib.generators.toINI {} (lib.concatMapAttrs (name: account:
    {
      # Long-lived key only: its IAM policy allows nothing but assuming roles.
      "profile ${name}-user".credential_process = "${lib.getExe opCredentials} ${account.op}";
    }
    // lib.mapAttrs' (profile: role:
      lib.nameValuePair "profile ${profile}" ({
          source_profile = "${name}-user";
          role_session_name = account.sessionName;
          role_arn = placeholder profile "role-arn";
          mfa_serial = placeholder name "mfa-serial";
          inherit (account) region;
        }
        // lib.optionalAttrs (role ? durationSeconds) {
          duration_seconds = role.durationSeconds;
        }))
    account.roles)
  accounts);
in {
  programs.awscli.enable = true;

  sops = lib.mkIf hasAwsSecrets {
    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
    defaultSymlinkPath = "${config.home.homeDirectory}/.cache/sops-nix/secrets";
    defaultSecretsMountPoint = "${config.home.homeDirectory}/.cache/sops-nix/secrets.d";
    secrets = lib.listToAttrs (lib.concatLists (lib.mapAttrsToList (name: account:
      [(secret name "mfa-serial")]
      ++ map (profile: secret profile "role-arn") (lib.attrNames account.roles))
    accounts));
    templates."aws-config" = {
      content = awsConfig;
      path = "${config.home.homeDirectory}/.aws/config";
    };
  };
}
