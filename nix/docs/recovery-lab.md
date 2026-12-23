# Recovery Lab

[Project overview](../../README.md) · [Installation and Recovery](../README.md)

Disposable QEMU/KVM guests for rehearsing installation and recovery on the
Linux desktop without touching its disks, credentials or network identity.
The lab boots the pinned NixOS installer on a blank disk, carries an isolated
copy of the repository to it on read-only media and runs the real commands
there. Today that is `make install-plan`; formatting, installation and
bootstrap are not implemented yet.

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
| `make lab-new LAB=local` | Create the lab with a blank 128 GiB sparse disk and fresh UEFI variables, then open a QEMU window on the installer. |
| `make lab-prepare LAB=local` | With the guest off: export a revision into an isolated guest snapshot, build its recovery and desktop systems on this host and write the lab's read-only media disk. `REV=<commit>` picks the revision; the default is Git `HEAD`, the parent of a jj working copy. |
| `make lab-boot LAB=local` | Boot the lab's disk. `INSTALLER=1` attaches the installer ISO and boots it first; `MEDIA=1` attaches the prepared media. |
| `make lab-destroy LAB=local` | Show the lab directory and delete it after you type the lab name. Refuses running guests, symlinks and directories the launcher did not create. |
| `make lab-removal-check` | Delete the harness and its wiring in a throwaway copy of `REV` and prove every production output evaluates identically and `install-plan` still works. Evaluation only. |

Add `SOFTWARE=1` to `lab-new` or `lab-boot` for plain `virtio-vga` without
VirGL when diagnosing rendering. The make targets wrap `nix run .#lab`.

## Rehearse an installation plan offline

```nu
make lab-new LAB=local         # then power the guest off: sudo poweroff
make lab-prepare LAB=local
make lab-boot LAB=local INSTALLER=1 MEDIA=1
```

In the guest window (bash):

```sh
sudo mkdir -p /mnt/media
sudo mount -o ro /dev/disk/by-id/virtio-nixlab-media /mnt/media
/mnt/media/import
cd ~/dotfiles
make install-plan HOST=nixos
```

`import` is lab transport only. It copies the recovery closure, the flake
inputs and Make into the live system's store and unpacks the snapshot to
`~/dotfiles`; a real installation fetches these online instead.

## What the guest snapshot changes

`lab-prepare` exports the revision's tracked files without history, remote or
Git configuration, then starts a fresh one-commit repository. Only these
files differ from the source revision:

- `nix/hosts/nixos/hardware-configuration.nix` describes QEMU hardware and
  imports `disk-config.nix` and `lab-guest.nix` (templates in `nix/lab/guest`).
- `disk-config.nix` points the shared `uefi-ext4` layout at the lab disk's
  generated serial.
- `lab-guest.nix` keeps Tailscale, the Amp runners and Rex off, including
  after an ordinary `make nixos` inside the guest. The Tailscale tray client
  still starts and has no daemon to talk to.
- `.sops.yaml` and every file in `secrets/` are replaced by synthetic values
  with the same keys, encrypted to a fresh lab-only age key. The private key
  stays in the lab directory under `identity/`, outside the snapshot and media.

The source checkout is only read.

## Isolation

- Every guest gets 4 vCPUs, 12 GiB RAM, its own disk serial (`nixlab-…`),
  UEFI variable store and directory under `~/.local/state/nixos-lab/<name>`
  (mode 0700). The guest sees only that virtio disk, the installer DVD and,
  with `MEDIA=1`, the read-only media disk.
- QEMU starts with `-nodefaults` and **no network device**. There is no NIC,
  port forward, shared folder, clipboard agent, USB passthrough or host disk.
  Unprivileged QEMU user networking cannot block the LAN, tailnet or host
  services, so the lab stays offline until a filtered backend is reviewed.
- QEMU runs under its seccomp sandbox and listens only on a private QMP Unix
  socket inside the lab directory. A lock held by the running QEMU process
  prevents booting a guest twice; prepare and destroy refuse a running guest.
- `serial.log` in the lab directory keeps firmware and boot output. The
  installer's default boot entry does not put a login on the serial port.

QEMU, OVMF and the installer are pinned by `flake.lock`. The installer is the
standard `installation-cd-minimal` image built from the flake's nixpkgs; the
first `lab-new` builds or downloads it, and each lab keeps a GC root to it.
