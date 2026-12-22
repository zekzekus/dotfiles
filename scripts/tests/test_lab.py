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
