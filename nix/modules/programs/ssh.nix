{
  config,
  lib,
  pkgs,
  ...
}: let
  # Encrypted SSH host definitions (sops, age-backed). The decrypted snippet is
  # rendered to `sshHostsPath` and pulled in via `Include`. The encrypted file is
  # committed; bootstrap + workflow live in docs/sops-setup.md. Gated on the file
  # existing so the repo (and `make check`) stays green before it is first
  # created and committed — flakes only see git-tracked files, so an uncommitted
  # secret reads as absent here, which is the behaviour we want.
  sshHostsSopsFile = ../../../secrets/ssh-config;
  sshHostsPath = "${config.home.homeDirectory}/.ssh/config.d/hosts";
  hasSshHosts = builtins.pathExists sshHostsSopsFile;
in {
  programs.ssh = {
    enable = true;
    # Nix OpenSSH (10.6+) on every OS: macOS's own ssh and agent cannot use
    # the ssh-mldsa44-ed25519 GitLab key below.
    package = pkgs.openssh;
    enableDefaultConfig = false;
    # `Include` is a no-op until sops renders the file at activation; OpenSSH
    # silently ignores a missing include, so this is safe even mid-bootstrap.
    includes = lib.optional hasSshHosts sshHostsPath;
    settings = {
      # GitHub also offers Ed25519 and ECDSA P-256 host keys. Authenticate it
      # by its RSA host key only, so a forged 256-bit curve key is refused.
      "github.com".HostKeyAlgorithms = ["rsa-sha2-512" "rsa-sha2-256"];

      # GitLab accepts post-quantum hybrid keys; the RSA key is not usable
      # there. Offer only the GitLab key and accept only GitLab's hybrid host
      # key (SHA256:GPQejtZppT30ZIAkUg/zDhPJ8CDF7Zrn7bBE0EJO+co).
      "gitlab.com" = {
        IdentityFile = "~/.ssh/id_mldsa44_ed25519";
        IdentitiesOnly = "yes";
        HostKeyAlgorithms = ["ssh-mldsa44-ed25519"];
      };

      # The first use in a login session asks for the key passphrase and loads
      # the key into the agent; later uses do not prompt.
      "*".AddKeysToAgent = "yes";
    };
  };

  # OpenSSH agent as a systemd user service on Linux and a launchd agent on
  # macOS. The module exports SSH_AUTH_SOCK to shells (and on Linux to
  # systemd and D-Bus), and keeps forwarded agents.
  services.ssh-agent.enable = true;

  # Decrypt the host snippet to a stable path. Explicit, XDG_RUNTIME_DIR-free
  # locations keep this working on macOS, where that variable is normally unset.
  sops = lib.mkIf hasSshHosts {
    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
    defaultSymlinkPath = "${config.home.homeDirectory}/.cache/sops-nix/secrets";
    defaultSecretsMountPoint = "${config.home.homeDirectory}/.cache/sops-nix/secrets.d";
    secrets."ssh-hosts" = {
      sopsFile = sshHostsSopsFile;
      format = "binary";
      path = sshHostsPath;
    };
  };
}
