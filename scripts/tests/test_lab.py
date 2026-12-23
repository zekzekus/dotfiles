"""Exercise the lab launcher's refusals and lifecycle with stubbed QEMU."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]


class LabTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.base = Path(self.tmp.name)
        self.state = self.base / "state"
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.argv = self.base / "qemu-argv"
        firmware = self.base / "firmware"
        firmware.mkdir()
        (firmware / "CODE.fd").write_text("code")
        vars_template = firmware / "VARS.fd"
        vars_template.write_text("pristine")
        vars_template.chmod(0o444)
        iso = self.base / "installer-out/iso"
        iso.mkdir(parents=True)
        (iso / "nixos-minimal.iso").write_text("iso")
        self.env = dict(os.environ, XDG_STATE_HOME=str(self.state),
                        LAB_OVMF_CODE=str(firmware / "CODE.fd"),
                        LAB_OVMF_VARS=str(vars_template),
                        LAB_INSTALLER_DRV="/nix/store/fixture-installer.drv",
                        PATH=f"{self.bin}:{os.environ['PATH']}")
        self.stub("qemu-system-x86_64", f'printf "%s\\n" "$@" > {self.argv}')
        self.stub("qemu-img", 'touch "${@: -2:1}"')
        self.stub("nix-store", f'''[ "$1" = --realise ] || exit 1
            ln -sfn {self.base / "installer-out"} "$4"; echo {self.base / "installer-out"}''')

    def stub(self, name, body):
        path = self.bin / name
        path.write_text(f"#!{shutil.which('bash')}\n" + body + "\n")
        path.chmod(0o755)

    def lab(self, *args, code=0, stdin=""):
        result = subprocess.run([shutil.which("bash"), str(ROOT / "scripts/lab"), *args],
                                env=self.env, cwd=self.base, text=True,
                                capture_output=True, input=stdin)
        self.assertEqual(result.returncode, code, result.stdout + result.stderr)
        return result.stdout + result.stderr

    def qemu_args(self):
        args = self.argv.read_text().splitlines()
        self.argv.unlink()
        return args

    def test_refuses_paths_devices_and_ssh_targets_without_side_effects(self):
        for args in (["new", "/dev/sda"], ["new", "../escape"], ["new", "zekus@nixos"],
                     ["new", "Local"], ["new", "local", "--installer"],
                     ["boot", "local", "--ubuntu"], ["new", "local", "--ssh"], ["new", "local", "--replaces"],
                     ["new", "local", "--ubuntu", "--replaces", "old"], ["boot", "local", "--replaces", "old"],
                     ["new", "local", "--adds", "old", "--replaces", "old"],
                     ["boot", "local", "/dev/nvme0n1"], ["boot", "local", "--ssh=root@host"],
                     ["destroy", "local", "extra"], ["new"]):
            with self.subTest(args=args):
                self.assertNotEqual(subprocess.run(
                    [shutil.which("bash"), str(ROOT / "scripts/lab"), *args],
                    env=self.env, capture_output=True).returncode, 0)
        self.assertFalse(self.state.exists())
        self.assertFalse(self.argv.exists())

    def test_lifecycle_and_qemu_boundary(self):
        self.lab("new", "local")
        args = self.qemu_args()
        joined = "\n".join(args)
        lab = self.state / "nixos-lab/local"
        self.assertEqual(lab.stat().st_mode & 0o777, 0o700)
        self.assertEqual(lab.parent.stat().st_mode & 0o777, 0o700)
        self.assertIn("-nodefaults", args)
        self.assertEqual(args[args.index("-nic") + 1], "none")
        for forbidden in ("-netdev", "hostfwd", "-virtfs", "/dev/", "vdagent", "usb-host"):
            self.assertNotIn(forbidden, joined)
        self.assertIn(f"file={lab}/OVMF_VARS.fd", joined)
        self.assertIn("media=cdrom", joined)
        self.assertIn("virtio-vga-gl", joined)
        serial = (lab / "lab.env").read_text().split("serial=")[1].split()[0]
        self.assertRegex(serial, r"^nixlab-[0-9a-f]{8}$")
        self.assertIn(f"serial={serial}", joined)
        self.assertEqual((lab / "OVMF_VARS.fd").read_text(), "pristine")
        self.assertTrue(os.access(lab / "OVMF_VARS.fd", os.W_OK))

        self.lab("boot", "local", "--ssh")
        args = self.qemu_args()
        self.assertNotIn("-nic", args)
        self.assertEqual([args[i + 1] for i, arg in enumerate(args) if arg == "-netdev"],
                         ["user,id=net0,restrict=on,hostfwd=tcp:127.0.0.1:2222-:22"])

        self.lab("new", "remote")
        self.qemu_args()
        other = self.state / "nixos-lab/remote"
        self.assertNotIn(f"serial={serial}", (other / "lab.env").read_text())

        self.assertIn("already exists", self.lab("new", "local", code=1))
        self.assertFalse(self.argv.exists())

        self.lab("boot", "local", "--software")
        args = "\n".join(self.qemu_args())
        self.assertNotIn("media=cdrom", args)
        self.assertIn("gl=off", args)
        self.assertNotIn("virtio-vga-gl", args)
        self.lab("boot", "local", "--installer")
        self.assertIn("media=cdrom", "\n".join(self.qemu_args()))

        # A running guest holds its lock; boot and destroy must both refuse.
        holder = subprocess.Popen(["flock", "--no-fork", str(lab / "lock"), "sleep", "30"])
        self.addCleanup(holder.kill)
        for _ in range(50):
            if subprocess.run(["flock", "-n", str(lab / "lock"), "true"]).returncode:
                break
            subprocess.run(["sleep", "0.1"])
        self.assertIn("already running", self.lab("boot", "local", code=1))
        self.assertIn("is running", self.lab("destroy", "local", code=1, stdin="local\n"))
        holder.kill()
        holder.wait()

        self.assertIn("did not match", self.lab("destroy", "local", code=1, stdin="remote\n"))
        self.assertTrue(lab.exists())
        self.lab("destroy", "local", stdin="local\n")
        self.assertFalse(lab.exists())
        self.assertTrue((other / "disk.qcow2").exists())
        self.assertTrue(self.base.joinpath("installer-out/iso/nixos-minimal.iso").exists())

    def test_prepare_isolates_secrets_history_and_source(self):
        secret = "PRODUCTION_PLAINTEXT_MUST_NOT_LEAK"
        src = self.base / "source"
        host = src / "nix/hosts/nixos"
        host.mkdir(parents=True)
        (src / "secrets").mkdir()
        (src / "flake.nix").write_text("    hosts = {\n    };\n    nixosConfigurations = {\n    };\n")
        example = src / "nix/hosts/example-nixos"
        example.mkdir()
        (example / "configuration.nix").write_text('networking.hostName = "example-nixos";\n  system.stateVersion = "26.05";\n')
        (example / "hardware-configuration.nix").write_text("# fixture")
        (src / "scripts").mkdir()
        shutil.copy(ROOT / "scripts/install-inputs", src / "scripts/install-inputs")
        for name in ("configuration.nix", "hardware-configuration.nix"):
            (host / name).write_text("# physical " + name)
        prod_key = self.base / "prod-key.txt"
        subprocess.run(["age-keygen", "-pq", "-o", str(prod_key)], check=True, capture_output=True)
        prod = subprocess.run(["age-keygen", "-y", str(prod_key)], check=True,
                              capture_output=True, text=True).stdout.strip()
        plaintexts = {"aws.yaml": ("yaml", f"acct:\n    role-arn: {secret}\n"),
                      "amp-runner-work.env": ("dotenv", f"AMP_API_KEY={secret}\n"),
                      "ssh-config": ("binary", f"Host {secret}\n")}
        for name, (fmt, text) in plaintexts.items():
            out = subprocess.run(["sops", "--encrypt", "--age", prod, "--input-type", fmt,
                                  "--output-type", fmt, "/dev/stdin"], input=text, check=True,
                                 capture_output=True, text=True, cwd=self.base).stdout
            (src / "secrets" / name).write_text(out)
        git = ["git", "-c", "user.name=t", "-c", "user.email=t@t", "-c", "commit.gpgsign=false"]
        subprocess.run(["git", "init", "-q", str(src)], check=True)
        subprocess.run(["git", "-C", str(src), "remote", "add", "origin", "https://example.invalid/prod"], check=True)
        subprocess.run(["git", "-C", str(src), "add", "-A"], check=True)
        subprocess.run(git + ["-C", str(src), "commit", "-q", "-m", "prod"], check=True)
        before = subprocess.run(["git", "-C", str(src), "status", "--porcelain", "--ignored"],
                                capture_output=True, text=True).stdout
        self.stub("nix", '''case "$1" in
          build) flake=${5%%#*}; cat "${flake#git+file://}"/nix/hosts/nixos*/{disk-config.nix,recovery-admin.pub} 2>/dev/null > ''' + str(self.base / "built") + '''
                 echo "${5#*#}" > "$4.target"; ln -sfn "$4.target" "$4" ;;
          copy) dir=${3#file://}; dir=${dir%%\\?*}; mkdir -p "$dir"
                shift 3; for path in "$@"; do cat "$path" >> "$dir/paths" || exit 1; done ;;
          flake) dir=${4#file://}; mkdir -p "${dir%%\\?*}" ;;
        esac''')
        self.env["LAB_GUEST_TEMPLATES"] = str(ROOT / "nix/lab/guest")
        self.env["LAB_GUEST_TOOLS"] = str(self.base / "tools")
        (self.base / "tools").write_text("fixture-tools")
        self.lab("new", "local")
        lab = self.state / "nixos-lab/local"
        result = subprocess.run([shutil.which("bash"), str(ROOT / "scripts/lab"), "prepare", "local"],
                                env=self.env, cwd=src, text=True, capture_output=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

        checkout = lab / "snapshot/checkout"
        log = subprocess.run(["git", "-C", str(checkout), "log", "--format=%s"],
                             capture_output=True, text=True).stdout.splitlines()
        self.assertEqual(len(log), 1)
        self.assertEqual(subprocess.run(["git", "-C", str(checkout), "remote"],
                                        capture_output=True, text=True).stdout, "")
        serial = (lab / "lab.env").read_text().split("serial=")[1].split()[0]
        # Prebuilt with this lab's disk and key, which the install must then supply.
        built = (self.base / "built").read_text()
        self.assertIn(f"/dev/disk/by-id/virtio-{serial}", built)
        self.assertIn(" ".join((lab / "ssh/id_ed25519.pub").read_text().split()[:2]), built)
        self.assertFalse((checkout / "nix/hosts/nixos/disk-config.nix").exists())
        self.assertFalse((checkout / "nix/hosts/nixos/recovery-admin.pub").exists())
        self.assertNotIn("# physical hardware-configuration.nix",
                         (checkout / "nix/hosts/nixos/hardware-configuration.nix").read_text())
        wrapper = (checkout / "nix/hosts/nixos/configuration.nix").read_text()
        for name in ("workstation.nix", "lab-guest.nix"):
            self.assertIn(f"./{name}", wrapper)
        self.assertEqual((checkout / "nix/hosts/nixos/workstation.nix").read_text(),
                         "# physical configuration.nix")
        with (lab / "keep.img").open("rb") as disk:
            self.assertEqual(disk.readline(), f"preserve {serial}\n".encode())
        for media in (True, False):
            self.lab("boot", "local", *(["--media"] if media else []))
            args = self.qemu_args()
            self.assertIn(f"if=none,id=keep,format=raw,file={lab}/keep.img", args)
            self.assertEqual(f"if=none,id=media,format=raw,readonly=on,file={lab}/media.img" in args, media)
        for name, (fmt, _) in plaintexts.items():
            path = str(checkout / "secrets" / name)
            dec = lambda key: subprocess.run(
                ["sops", "--decrypt", "--input-type", fmt, "--output-type", fmt, path],
                env=dict(self.env, SOPS_AGE_KEY_FILE=str(key)), capture_output=True, text=True)
            lab_plain = dec(lab / "identity/keys.txt")
            self.assertEqual(lab_plain.returncode, 0, lab_plain.stderr)
            self.assertNotIn(secret, lab_plain.stdout)
            self.assertNotEqual(dec(prod_key).returncode, 0)
        for path in [*checkout.rglob("*"), lab / "media.img"]:
            if path.is_file():
                data = path.read_bytes()
                self.assertNotIn(secret.encode(), data, path)
                self.assertNotIn(prod.encode(), data, path)
                self.assertNotIn(b"example.invalid", data, path)
        self.lab("desktop", "local")
        key = (lab / "identity/keys.txt").read_bytes()
        ciphertext = {p.name: p.read_bytes() for p in (checkout / "secrets").iterdir()}
        self.assertTrue(key in (lab / "key.img").read_bytes())
        desktop = (lab / "desktop.img").read_bytes()
        self.assertTrue(b"nixosConfigurations.nixos.config.system.build.toplevel" in desktop)
        self.assertTrue(b"nixosConfigurations.nixos.pkgs.base16-schemes" in desktop)
        for image in ("media.img", "desktop.img"):
            self.assertFalse(b"AGE-SECRET-KEY" in (lab / image).read_bytes())
        for option in ("--key", "--desktop"):
            self.lab("boot", "local", "--installer", option, code=1)
        self.lab("boot", "local", "--desktop")
        self.assertNotIn("key.img", " ".join(self.qemu_args()))
        self.lab("boot", "local", "--desktop", "--key")
        args = self.qemu_args()
        for image in ("key", "desktop"):
            self.assertIn(f"if=none,id={image},format=raw,readonly=on,file={lab}/{image}.img", args)
        self.assertEqual(before, subprocess.run(["git", "-C", str(src), "status", "--porcelain", "--ignored"],
                                                capture_output=True, text=True).stdout)

        self.lab("new", "blank")
        def prepare(name):
            result = subprocess.run([shutil.which("bash"), str(ROOT / "scripts/lab"), "prepare", name],
                                    env=self.env, cwd=src, text=True, capture_output=True)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            return self.state / "nixos-lab" / name / "snapshot/checkout"

        # A second host gets its own key and reads only the files it was granted.
        self.lab("new", "second", "--adds", "local")
        added = prepare("second")
        own = self.state / "nixos-lab/second/identity/keys.txt"
        self.assertNotEqual(own.read_bytes(), key)
        for keyfile, granted in ((own, {"aws.yaml", "ssh-config"}), (lab / "identity/keys.txt", set(plaintexts))):
            readable = {name for name, (fmt, _) in plaintexts.items() if subprocess.run(
                ["sops", "--decrypt", "--input-type", fmt, "--output-type", fmt, str(added / "secrets" / name)],
                env=dict(self.env, SOPS_AGE_KEY_FILE=str(keyfile)), capture_output=True).returncode == 0}
            self.assertEqual(readable, granted)
        self.assertIn('hostName = "nixos2"', (added / "nix/hosts/nixos2/workstation.nix").read_text())
        self.assertIn("nixos2 = mkNixosSystem hosts.nixos2;", (added / "flake.nix").read_text())
        self.assertEqual({p.name: p.read_bytes() for p in (checkout / "secrets").iterdir()}, ciphertext)
        self.assertIn("not a nixos guest", self.lab("new", "third", "--adds", "second", code=1))

        # Different hardware takes over the same identity once the original is gone.
        self.assertIn("run 'prepare' on it first", self.lab("new", "spare", "--replaces", "blank", code=1))
        self.lab("new", "spare", "--replaces", "local")
        self.lab("destroy", "local", stdin="local\n")
        prepare("spare")
        spare = self.state / "nixos-lab/spare"
        self.assertEqual((spare / "identity/keys.txt").read_bytes(), key)
        self.assertEqual({p.name: p.read_bytes() for p in (spare / "snapshot/checkout/secrets").iterdir()}, ciphertext)
        serial = (spare / "lab.env").read_text().split("serial=")[1].split()[0]
        self.assertIn(f"/dev/disk/by-id/nvme-QEMU_NVMe_Ctrl_{serial}", (self.base / "built").read_text())
        self.lab("boot", "spare")
        self.assertIn(f"nvme,drive=disk0,serial={serial},bootindex=1", self.qemu_args())

    def test_destroy_refuses_symlinks_and_foreign_directories(self):
        outside = self.base / "precious"
        outside.mkdir()
        (outside / "lab.env").write_text("name=evil\n")
        root = self.state / "nixos-lab"
        root.mkdir(parents=True, mode=0o700)
        (root / "evil").symlink_to(outside)
        self.assertIn("symlinks are refused", self.lab("destroy", "evil", code=1, stdin="evil\n"))
        (root / "plain").mkdir(mode=0o700)
        self.assertIn("not a lab", self.lab("destroy", "plain", code=1, stdin="plain\n"))
        self.assertTrue((outside / "lab.env").exists())
        self.assertTrue((root / "plain").exists())


if __name__ == "__main__":
    unittest.main()
