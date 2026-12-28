# SSH and GPG Key Restoration

Use the [installation and recovery guide](../README.md) for prerequisites,
cloning, age recovery **before activation**, and first system activation. Return
here after activation and a fresh login. This is not an alternative first-build
sequence. Examples use Nushell.

## How it works

Every machine uses the same SSH keys and GPG signing key. 1Password holds the
backups and is used **once per machine** to copy them out; daily use never
touches it:

- **SSH**: the main key lives in `~/.ssh/id_<type>` with a passphrase.
  `gitlab.com` uses a separate post-quantum `ssh-mldsa44-ed25519` key in
  `~/.ssh/id_mldsa44_ed25519`; SSH offers only that key there and accepts only
  GitLab's hybrid host key. Both platforms use Nix OpenSSH 10.6 or later,
  because macOS's own ssh and agent cannot use the GitLab key. Home Manager
  runs the OpenSSH agent as a systemd user service on Linux and a launchd agent
  on macOS. `AddKeysToAgent yes` loads each key on first use, so each
  passphrase is asked once per login.
- **GPG**: the signing key is imported into `~/.gnupg`. gpg-agent caches its
  passphrase for up to three days (259200 seconds; an agent restart or reboot
  clears it sooner). On macOS, pinentry's **Save in Keychain** checkbox removes
  later prompts.

The private age key used by SOPS is a third, independent credential; see
[age recovery](sops-setup.md#restore-or-enroll-an-age-key).

| Configuration | Responsibility |
| --- | --- |
| `nix/modules/programs/ssh.nix` | Nix OpenSSH, SSH config, OpenSSH agent |
| `nix/profiles/wayland/system.nix` | Disables GCR's competing SSH agent on NixOS desktops |
| `nix/modules/programs/gpg.nix`, `git.nix` | gpg-agent and signing by default with key `2C96706D6F072125` |
| `scripts/restore-keys` (`make keys`) | One-time copy of all keys from 1Password |
| `nix/hosts/nixos/configuration.nix`, `nix/platforms/darwin/configuration.nix` | 1Password app and CLI |

## Restore keys on a new machine

On a fresh NixOS workstation, reboot and log in to the desktop after
`make bootstrap`. `make keys` restores only personal SSH and GPG keys. It
doesn't enroll an age recipient or sign you into Tailscale or Rex.
Requires the 1Password CLI (`op`); headless hosts without it can copy
`~/.ssh/id_*` over from a trusted machine instead. Run from the checkout:

```nu
cd ~/devel/tools/dotfiles
make keys
```

The script signs `op` in if needed: through desktop app integration, or in the
terminal otherwise. It then:

1. Copies the 1Password **SSH Key** item to `~/.ssh/id_<type>` (mode `0600`,
   with its `.pub` beside it). If the vault has several SSH Key items, it
   lists them and stops; rerun with `make keys SSH_ITEM=<ID>`. The exported key
   has no passphrase, so the script asks you to choose one and installs nothing
   without it.
2. Copies the **GitLab SSH Key** Document to `~/.ssh/id_mldsa44_ed25519` and
   its `public key` field to the `.pub` beside it. 1Password SSH Key items
   cannot hold this key type yet, so the Document keeps the key encrypted with
   its own passphrase, the same on every machine; a key without one is
   refused. Set `GITLAB_SSH_DOCUMENT` to the item ID when the title is
   ambiguous.
3. Streams the **GPG Private Key** and **GPG Ownertrust** Documents into
   `gpg --import` and `gpg --import-ownertrust` for git's configured signing
   key. Set `GPG_KEY_DOCUMENT` / `GPG_TRUST_DOCUMENT` to item IDs when titles
   are ambiguous.

Existing keys are skipped; a different key already at the target path stops
the script. Rerunning is safe.

Then test both in a fresh terminal:

```nu
ssh -T git@github.com
ssh -T git@gitlab.com
echo "test" | gpg --local-user 2C96706D6F072125 --clearsign
```

GitHub should say `Hi zekzekus! You've successfully authenticated...` and
GitLab `Welcome to GitLab, @<username>!`. Both commands may exit non-zero
because neither host offers a shell; judge the message. On the first GitLab
connection, accept the host key only if its fingerprint is
`SHA256:GPQejtZppT30ZIAkUg/zDhPJ8CDF7Zrn7bBE0EJO+co` (MLDSA44-ED25519). If
`known_hosts` still holds an older GitLab key, ssh reports **REMOTE HOST
IDENTIFICATION HAS CHANGED** with that fingerprint; run
`ssh-keygen -R gitlab.com` and connect again. `ssh-add -l` afterwards lists
the loaded keys. The signing test must
produce a signed message; a successful rebuild alone cannot prove signing.

File-based SSH keys referenced by the encrypted hosts config are separate;
restore them as described in [SOPS host editing](sops-setup.md#add-or-edit-a-host).
If the 1Password app's **Use the SSH Agent** setting is still on, turn it off;
nothing uses its socket anymore.

## Preparing backups on an existing machine

To back up an existing SSH key, use 1Password's **New Item → SSH Key → Import
from file**. After authenticating `op`, stream GPG exports into new Documents.
Choose unique titles or deliberately update existing items; do not create
ambiguous copies:

```nu
gpg --export-secret-keys --armor 2C96706D6F072125 | op document create - --title "GPG Private Key"
gpg --export-ownertrust | op document create - --title "GPG Ownertrust"
```

Create the GitLab key with a passphrase, back it up as a Document with its
public key in a `public key` field, and add the `.pub` to GitLab under
**Preferences → SSH Keys**:

```nu
ssh-keygen -t mldsa44-ed25519 -C "zekzekus@gmail.com" -f ~/.ssh/id_mldsa44_ed25519
op document create ~/.ssh/id_mldsa44_ed25519 --title "GitLab SSH Key"
op item edit "GitLab SSH Key" $"public key[text]=(open --raw ~/.ssh/id_mldsa44_ed25519.pub | str trim)"
```

Verify that `make keys` can restore all of them on a trusted recovery machine before
retiring any original key. Keep password manager recovery access and the
separate age backup independent of one device.

## Troubleshooting

### Agent unavailable

Check the managed agent and the socket in a fresh login. On macOS, use
`launchctl print gui/(id -u)/org.nix-community.home.ssh-agent` instead of
`systemctl`:

```nu
systemctl --user status ssh-agent
$env.SSH_AUTH_SOCK
ssh-add -l
```

`SSH_AUTH_SOCK` should be `$XDG_RUNTIME_DIR/ssh-agent` on Linux and
`ssh-agent` under `getconf DARWIN_USER_TEMP_DIR` on macOS, unless the session
came in over SSH with agent forwarding, which is kept. `which ssh` should
resolve to a Nix store path, not `/usr/bin/ssh`.

### Asked for the SSH passphrase every time

Check that `ssh-add -l` lists the key after the first use. If it does not,
`SSH_AUTH_SOCK` points at a different or dead agent; open a fresh login. To load
the keys up front, run `ssh-add` (add `~/.ssh/id_mldsa44_ed25519` explicitly
if the default list misses it).

### SSH succeeds but signing fails

List secret keys and repeat the signing test above. Check that pinentry can
reach the terminal or desktop. Desktop Linux uses Qt pinentry and needs a
reachable graphical session; headless Linux uses terminal pinentry; macOS uses
native pinentry.

### Too many authentication failures

Limit which SSH key is offered for the destination in its host block. File-based
PEM hosts should use `IdentitiesOnly yes` as described in
[SOPS host editing](sops-setup.md#add-or-edit-a-host).
