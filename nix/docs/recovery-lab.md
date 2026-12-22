# Recovery Lab

[Project overview](../../README.md) · [Installation and Recovery](../README.md)

Disposable QEMU/KVM guests for rehearsing installation and recovery on the
Linux desktop without touching its disks, credentials or network identity.
The lab currently boots the pinned NixOS minimal installer on a blank disk;
formatting, installation and bootstrap are not implemented yet.

## Commands

Run these as `zekus` from the checkout in your graphical session. `LAB` names
a disposable VM (lowercase letters, digits and hyphens); it is never a host,
path, block device or SSH destination.

| Command | Effect |
| --- | --- |
| `make lab-check` | Read-only preflight: KVM access, CPU, RAM, disk headroom, display, OpenGL and whether the installer ISO still needs downloading or building. |
| `make lab-new LAB=local` | Create the lab with a blank 128 GiB sparse disk and fresh UEFI variables, then open a QEMU window on the installer. |
| `make lab-boot LAB=local` | Boot the lab's disk. Add `INSTALLER=1` to attach the installer ISO and boot it first. |
| `make lab-destroy LAB=local` | Show the lab directory and delete it after you type the lab name. Refuses running guests, symlinks and directories the launcher did not create. |

Add `SOFTWARE=1` to `lab-new` or `lab-boot` for plain `virtio-vga` without
VirGL when diagnosing rendering. The make targets wrap `nix run .#lab`.

## Isolation

- Every guest gets 4 vCPUs, 12 GiB RAM, its own disk serial (`nixlab-…`),
  UEFI variable store and directory under `~/.local/state/nixos-lab/<name>`
  (mode 0700). The guest sees only that virtio disk and the installer DVD.
- QEMU starts with `-nodefaults` and **no network device**. There is no NIC,
  port forward, shared folder, clipboard agent, USB passthrough or host disk.
  Unprivileged QEMU user networking cannot block the LAN, tailnet or host
  services, so the lab stays offline until a filtered backend is reviewed.
- QEMU runs under its seccomp sandbox and listens only on a private QMP Unix
  socket inside the lab directory. A lock held by the running QEMU process
  prevents booting or destroying a guest twice.
- `serial.log` in the lab directory keeps firmware and boot output. The
  installer's default boot entry does not put a login on the serial port.

QEMU, OVMF and the installer are pinned by `flake.lock`. The installer is the
standard `installation-cd-minimal` image built from the flake's nixpkgs; the
first `lab-new` builds or downloads it, and each lab keeps a GC root to it.
