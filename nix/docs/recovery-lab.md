# Recovery Lab

[Project overview](../../README.md) · [Installation and Recovery](../README.md)

Disposable QEMU/KVM guests for rehearsing installation and recovery on the
Linux desktop without touching its disks, credentials or network identity.
The lab boots the pinned NixOS installer on a blank disk, carries an isolated
copy of the repository to it on read-only media and runs the real commands
there. Stop at the independent recovery console or continue to the desktop
using only the guest's disposable identity. Never restore personal credentials.

The lab is removable test infrastructure. It owns `nix/lab/`, `scripts/lab`,
its tests and this page. Production builders, hosts, modules and provisioning
never refer to it; `make lab-removal-check` proves that.

## Commands

Run these as `zekus` from the checkout in your graphical session. `LAB` names
a disposable VM (lowercase letters, digits and hyphens); it is never a host,
path, block device or SSH destination.

| Command | Effect |
| --- | --- |
| `make lab-check` | Read-only preflight: KVM access, CPU, RAM, disk headroom, display, OpenGL and whether the installer ISO still needs downloading or building. |
| `make lab-new LAB=local` | Create the lab with a blank 128 GiB sparse disk and fresh UEFI variables, then open a QEMU window on the installer. `UBUNTU=1` instead creates a pinned Ubuntu server to convert and does not start it. `REPLACES=old` creates different hardware that takes over the identity of the prepared lab `old`; `ADDS=old` creates a second host beside it. |
| `make lab-prepare LAB=local` | With the guest off: export a revision into an isolated guest snapshot, build its recovery and desktop systems on this host and write the lab's read-only media disk. `REV=<commit>` picks the revision; the default is Git `HEAD`, the parent of a jj working copy. |
| `make lab-online LAB=local LOGIN=nixos` | While it runs, give a guest booted with `SSH=1` a filtered web proxy to the package hosts. |
| `make lab-desktop LAB=local` | With the prepared guest off: package its desktop cache and separate synthetic key disk. Does not rotate the identity. |
| `make lab-boot LAB=local` | Boot the lab's disk. `INSTALLER=1` boots the ISO first; `MEDIA=1` attaches recovery media. Use `DESKTOP=1` and `KEY=1` only without the ISO. `SSH=1` forwards `127.0.0.1:2222` to the guest's SSH server. |
| `make lab-destroy LAB=local` | Show the lab directory and delete it after you type the lab name. Refuses running guests, symlinks and directories the launcher did not create. |
| `make lab-removal-check` | Delete the harness and its wiring in a throwaway copy of `REV`, compare production outputs and dry-run the local and remote install targets. No installation. |

Add `SOFTWARE=1` to `lab-new` or `lab-boot` for plain `virtio-vga` without
VirGL when diagnosing rendering. The make targets wrap `nix run .#lab`.

## Rehearse a local recovery install offline

```nu
make lab-new LAB=local         # then power the guest off: sudo poweroff
make lab-prepare LAB=local
open --raw ~/.local/state/nixos-lab/local/keep.img | hash sha256
make lab-boot LAB=local INSTALLER=1 MEDIA=1
```

In the guest window (bash):

```sh
sudo mount --mkdir -o ro /dev/disk/by-id/virtio-nixlab-media /media
/media/import
cd ~/dotfiles
ls /dev/disk/by-id
make install-plan HOST=nixos DISK=/dev/disk/by-id/virtio-nixlab-...
sudo head -n1 /dev/disk/by-id/virtio-nixlab-keep
make install HOST=nixos DISK=/dev/disk/by-id/virtio-nixlab-... ADMIN_KEY=/media/authorized_key
```

The offline media holds the system prebuilt for exactly this disk and this key;
leaving `ADMIN_KEY` out needs the network-backed route below.


`import` copies the recovery and disko closures, flake inputs and Make into the
live system's store and unpacks the snapshot to `~/dotfiles`. Keep `/mnt` free.
Decline Nix prompts to trust extra caches or keys. The offline install needs
neither. A dirty-tree warning in the temporary clone reflects generated hardware.
Confirm **only** the 128 GiB disk matching the launcher's serial. The small
writable `nixlab-keep` disk and the read-only media must be listed as preserved.
Use a disposable password. To test a retry, interrupt at the password prompt
and run `make install-finish` with the same options without unmounting anything.

After success, run `sudo poweroff` in the guest and `make lab-boot LAB=local`
on the host with neither media flag. Log in as `zekus` and check in guest Bash:

```sh
sudo id -u
lsblk -o NAME,SIZE,SERIAL,FSTYPE,MOUNTPOINTS
sudo head -n1 /dev/disk/by-id/virtio-nixlab-keep
cd ~/devel/tools/dotfiles
git status --short
find . ! -user zekus -print -quit
systemctl --no-pager --failed
sudo poweroff
```

Expect UID 0 from sudo, the same marker, only generated hardware staged, no
foreign-owned file and no failed units. Expect `disk-config.nix` and
`recovery-admin.pub` staged too. Compare the host-side `keep.img` hash
again after shutdown. Re-preparing replaces the snapshot and its synthetic
identity, so use a fresh lab name for another install.

## Rehearse an install over SSH

Each lab has its own SSH key in `ssh/`. Run the install commands from the lab's
prepared checkout, never from this one: only that copy targets the lab disk.
Load the lab key into your agent first and remove it afterwards.

For the live installer, prepare a lab as above, then:

```nu
make lab-boot LAB=local INSTALLER=1 MEDIA=1 SSH=1
```

In the guest, mount the media and run `/media/import`. It authorizes the lab key
and prints the SSH identity to use as `HOST_KEY`. On the host:

```nu
ssh-add ~/.local/state/nixos-lab/local/ssh/id_ed25519
cd ~/.local/state/nixos-lab/local/snapshot/checkout
make install HOST=nixos REMOTE=nixos@127.0.0.1:2222 HOST_KEY=SHA256:... DISK=/dev/disk/by-id/virtio-nixlab-... ADMIN_KEY=../../ssh/id_ed25519.pub
ssh-add -d ~/.local/state/nixos-lab/local/ssh/id_ed25519
```

To convert a running Linux system, create an Ubuntu guest. `lab-new` prints its
SSH identity:

```nu
make lab-new LAB=server UBUNTU=1
make lab-prepare LAB=server
make lab-boot LAB=server MEDIA=1 SSH=1
```

After loading its key, run `make install` from its checkout with
the same options, `REMOTE=ubuntu@127.0.0.1:2222` and `ERASE=1`. Once the in-memory
installer runs, import the media as `root` over SSH (the guest has no internet),
then repeat the command with `REMOTE=root@127.0.0.1:2222`:

```nu
ssh -p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null root@127.0.0.1 "mount --mkdir -o ro /dev/disk/by-id/virtio-nixlab-media /media && /media/import"
```

Finish with the same power-off, cold boot and console checks as the local
install. Boot with `SSH=1` to test the recovery login on port 2222.

## Rehearse a network-backed install

Skip `/media/import`: mount the media only to copy `authorized_key` into
`~/.ssh/authorized_keys`, then unmount it. On the host, keep this running:

```nu
make lab-online LAB=local LOGIN=nixos
```

It carries a proxy into the guest's port 3128 that reaches only the package
hosts listed in `nix/lab/online-hosts`. Point the guest's shells and Nix daemon
at it, then install over SSH as above:

```sh
echo 'export https_proxy=http://127.0.0.1:3128' >>~/.bashrc
sudo mkdir -p /run/systemd/system/nix-daemon.service.d
printf '[Service]\nEnvironment=https_proxy=http://127.0.0.1:3128\n' | sudo tee /run/systemd/system/nix-daemon.service.d/proxy.conf
sudo systemctl daemon-reload
sudo systemctl restart nix-daemon
```

## Restore the desktop offline

After the console checks, with the guest off, run on the host:

```nu
make lab-desktop LAB=local
make lab-boot LAB=local DESKTOP=1 KEY=1
```

In guest Bash, import only the cache this lab prepared. `--no-check-sigs`
trusts its contents. Never use it with untrusted media.

```sh
sudo mount --mkdir -o ro /dev/disk/by-id/virtio-nixlab-desktop /media
sudo mount --mkdir -o ro /dev/disk/by-id/virtio-nixlab-key /key
sudo nix copy --all --no-check-sigs --from file:///media/cache
cd ~/devel/tools/dotfiles
make bootstrap HOST=nixos AGE_KEY=/key/keys.txt
```

To check retry behavior, decline activation, unmount `/key` and run
`make bootstrap HOST=nixos` again. Confirm only in the guest. After the
switch, power off and boot with `make lab-boot LAB=local`, without media.
Do not use `SOFTWARE=1` for the desktop: Niri needs VirGL and stays black
without it. Consoles and SDDM work either way.

To rehearse the fallback, pick Generation 1 in the boot menu. Afterwards reset
the family passwords as described in [Installation and Recovery](../README.md).

## Rehearse a replacement machine

A replacement keeps the `nixos` name, age key and encrypted files, but nothing
else from the old machine. `REPLACES` creates a guest with a 96 GiB NVMe disk and
copies only the prepared lab's age key, `.sops.yaml` and `secrets/`:

```nu
make lab-new LAB=spare REPLACES=local   # then power the guest off
make lab-destroy LAB=local
make lab-prepare LAB=spare
make lab-desktop LAB=spare
```

Install and bootstrap `spare` as above. Its disk is
`/dev/disk/by-id/nvme-QEMU_NVMe_Ctrl_nixlab-...`. Bootstrap must accept the old
key and decrypt the unchanged files.

## Rehearse adding a second host

`ADDS` creates a guest for a new host, `nixos2`, beside the prepared lab `local`,
which stays untouched:

```nu
make lab-new LAB=second ADDS=local   # then power the guest off
make lab-prepare LAB=second
make lab-desktop LAB=second
```

`lab-prepare` follows [Adding a Host](adding-hosts.md) inside the snapshot: it
copies `example-nixos`, declares `nixos2`, generates its own age key and uses the
first lab's key to authorize it for `ssh-config` and `aws.yaml` only. Install and
bootstrap as above with `HOST=nixos2`. Afterwards boot both labs, one at a time.

## What the guest snapshot changes

`lab-prepare` exports the revision's tracked files without history, remote or
Git configuration, then starts a fresh one-commit repository. Only these
files differ from the source revision. `disk-config.nix` and
`recovery-admin.pub` are added only for the prebuild; the install supplies them
again, as on a real machine:

- `nix/hosts/nixos/hardware-configuration.nix` models QEMU for the offline
  build. The installer regenerates it. A snapshot-only `configuration.nix`
  imports the original as `workstation.nix` and adds `lab-guest.nix`, so probing
  cannot remove isolation policy.
- `lab-guest.nix` keeps Tailscale, the Amp runners and Rex off, including
  after an ordinary `make nixos` inside the guest. The Tailscale tray client
  still starts and has no daemon to talk to. Offline guests also skip the
  scheduled Flatpak downloads.
- `.sops.yaml` and every file in `secrets/` are replaced by synthetic values
  with the same keys, encrypted to a fresh lab-only age key. The private key
  stays outside the checkout and caches. `lab-desktop` copies it from
  `identity/keys.txt` to `key.img`, attached read-only only with `KEY=1`.

The source checkout is only read.

## Isolation

- Every guest gets 4 vCPUs, 12 GiB RAM, its own disk serial (`nixlab-…`),
  UEFI variable store and directory under `~/.local/state/nixos-lab/<name>`
  (mode 0700). Prepared guests also have a persistent 16 MiB writable marker
  disk. The installer DVD and the read-only media disks attach separately.
  Emulated HDA output uses a silent backend, with no host microphone or sound.
- QEMU starts with `-nodefaults` and **no network device** by default. There is
  no shared folder, clipboard agent, USB passthrough or host disk.
- `SSH=1` adds a NIC on QEMU's restricted user network and one forward from
  `127.0.0.1:2222` to guest port 22. The guest can answer on that port but
  cannot reach the host, LAN, tailnet or internet.
- `lab-online` adds one exception, only while it runs: an HTTPS proxy on the
  guest's loopback, tunnelled through that SSH port, which refuses every name
  not in `nix/lab/online-hosts`, including all IP addresses.
- QEMU runs under its seccomp sandbox and listens only on a private QMP Unix
  socket inside the lab directory. A lock held by the running QEMU process
  prevents booting a guest twice; prepare and destroy refuse a running guest.
- `serial.log` in the lab directory keeps firmware and boot output. The
  installer's default boot entry does not put a login on the serial port.

QEMU, OVMF and the installer are pinned by `flake.lock`. The installer is the
standard `installation-cd-minimal` image built from the flake's nixpkgs; the
first `lab-new` builds or downloads it, and each lab keeps a GC root to it.
