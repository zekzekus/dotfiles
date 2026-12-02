# AWS CLI without plaintext credentials. Each profile assumes an MFA-protected
# role, sourcing the IAM user's access key from 1Password on demand. Role and
# MFA ARNs (they contain account IDs) live in sops; see docs/aws-setup.md.
# Graphical-only: `op` authenticates through the 1Password desktop app.
{
  config,
  lib,
  pkgs,
  ...
}: let
  awsSopsFile = ../../../secrets/aws.yaml;
  hasAwsSecrets = builtins.pathExists awsSopsFile;

  # One IAM user (key stored in 1Password) per account; `op` is the field-less
  # item reference. Add accounts here and matching keys to secrets/aws.yaml.
  accounts = {
    personal-hey = {
      op = "op://Personal/aws-personal-hey";
      region = "eu-central-1";
    };
    # Enable once its IAM role, 1Password item, and sops keys exist; every
    # account listed here must have keys in secrets/aws.yaml or the build fails.
    # miracle-genesis = {
    #   op = "op://Personal/aws-miracle-genesis";
    #   region = "eu-central-1";
    # };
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

  secretName = name: field: "aws-${name}-${field}";
  awsSecretFields = ["role-arn" "mfa-serial"];

  awsConfig = lib.generators.toINI {} (lib.concatMapAttrs (name: account: {
      # Long-lived key only: its IAM policy allows nothing but assuming the role.
      "profile ${name}-user".credential_process = "${lib.getExe opCredentials} ${account.op}";
      "profile ${name}" = {
        source_profile = "${name}-user";
        # Names the session in CloudTrail instead of botocore-session-<n>.
        role_session_name = config.home.username;
        role_arn = config.sops.placeholder.${secretName name "role-arn"};
        mfa_serial = config.sops.placeholder.${secretName name "mfa-serial"};
        inherit (account) region;
      };
    })
    accounts);
in {
  programs.awscli.enable = true;

  sops = lib.mkIf hasAwsSecrets {
    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
    defaultSymlinkPath = "${config.home.homeDirectory}/.cache/sops-nix/secrets";
    defaultSecretsMountPoint = "${config.home.homeDirectory}/.cache/sops-nix/secrets.d";
    secrets = lib.listToAttrs (lib.concatMap (name:
      map (field:
        lib.nameValuePair (secretName name field) {
          sopsFile = awsSopsFile;
          key = "${name}/${field}";
        })
      awsSecretFields)
    (lib.attrNames accounts));
    templates."aws-config" = {
      content = awsConfig;
      path = "${config.home.homeDirectory}/.aws/config";
    };
  };
}
