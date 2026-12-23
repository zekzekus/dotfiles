"""Exercise install-plan refusals with a stubbed Nix evaluation and no disks."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]


class InstallPlanTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.base = Path(self.tmp.name)
        self.repo = self.base / "checkout"
        (self.repo / "nix/hosts/fixture").mkdir(parents=True)
        (self.repo / "nix/hosts/fixture/configuration.nix").write_text("{}")
        (self.repo / "flake.nix").write_text("{}")
        shutil.copy(ROOT / "Makefile", self.repo / "Makefile")
        (self.repo / "scripts").mkdir()
        for name in ("install-plan", "install", "install-remote"):
            shutil.copy(ROOT / "scripts" / name, self.repo / "scripts" / name)
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.evaluated = self.base / "evaluated"
        self.layout(None)
        self.stub("lsblk", 'echo \'{"blockdevices": []}\'')
        self.stub("findmnt", "exit 1")
        self.env = dict(os.environ, PATH=f"{self.bin}:{os.environ['PATH']}")
        self.env.pop("HOST", None)

    def stub(self, name, body):
        path = self.bin / name
        path.write_text(f"#!{shutil.which('bash')}\n" + body + "\n")
        path.chmod(0o755)

    def layout(self, value):
        # Real evaluations print warnings on stderr next to the JSON result.
        self.stub("nix", f"touch {self.evaluated}; echo 'warning: Git tree is dirty' >&2; "
                         f"echo '{json.dumps(value)}'")

    def plan(self, *args, code=2, env=None):
        result = subprocess.run(args, cwd=self.repo, env=env or self.env, text=True,
                                capture_output=True)
        self.assertEqual(result.returncode, code, result.stdout + result.stderr)
        self.assertIn("Nothing was written", result.stdout)
        return result.stdout

    def test_host_must_be_named_on_the_command_line(self):
        self.assertIn("No host selected", self.plan("make", "-s", "install-plan"))
        # A hostname inherited from the environment is not a selection either.
        env = dict(self.env, HOST="fixture")
        self.assertIn("No host selected", self.plan("make", "-s", "install-plan", env=env))
        self.assertFalse(self.evaluated.exists())

    def test_rejects_invalid_and_unknown_hosts_before_evaluating(self):
        self.assertIn("Invalid host name", self.plan("make", "-s", "install-plan", "HOST=../fixture"))
        self.assertIn("No host 'other'", self.plan("make", "-s", "install-plan", "HOST=other"))
        self.assertFalse(self.evaluated.exists())

    def test_local_install_and_retry_require_an_explicit_provisionable_host(self):
        for target in ("install", "install-finish"):
            for args, refusal in [([], "explicit HOST"), (["HOST=fixture"], "No disko storage"),
                                  (["HOST=fixture", "REMOTE=other"], "Use REMOTE=user@address")]:
                result = subprocess.run(["make", "-s", target, *args], cwd=self.repo,
                                        env=dict(self.env, HOST="fixture"), text=True, capture_output=True)
                self.assertEqual(result.returncode, 2)
                self.assertIn(refusal, result.stderr)
        self.assertFalse(self.evaluated.exists())

    def test_rejects_host_without_disko_storage(self):
        out = self.plan("make", "-s", "install-plan", "HOST=fixture")
        self.assertTrue(self.evaluated.exists())
        self.assertIn("declares no disko storage", out)

    def test_rejects_unstable_and_absent_targets(self):
        partitions = {"root": {"size": "100%", "type": None, "kind": "filesystem",
                               "format": "ext4", "mountpoint": "/"}}
        self.layout({"main": {"device": "/dev/sda", "partitions": partitions}})
        self.assertIn("stable /dev/disk/by-id path", self.plan("make", "-s", "install-plan", "HOST=fixture"))
        self.layout({"main": {"device": "/dev/disk/by-id/virtio-no-such-serial-0000",
                              "partitions": partitions}})
        self.assertIn("is not attached (wrong or missing disk serial)",
                      self.plan("make", "-s", "install-plan", "HOST=fixture"))

    def used_disk(self, fstype="ext4", kind="part", mounted="", installer=True):
        """A target machine whose layout disk is /dev/vda with one child device."""
        device = "/dev/disk/by-id/virtio-fixture"
        self.layout({"main": {"device": device, "partitions": {}}})
        inventory = {"blockdevices": [{"name": "vda", "type": "disk", "size": "64G", "model": None,
                                       "serial": "fixture", "ro": False, "tran": "virtio"}]}
        self.stub("target", f"""case "$*" in
          "grep "*) {"true" if installer else "false"} ;;
          "findmnt "*) exit 1 ;;
          "readlink "*) echo /dev/vda ;;
          "lsblk -J "*) echo '{json.dumps(inventory)}' ;;
          *MOUNTPOINTS*) echo "{mounted}" ;;
          *PTTYPE*) echo gpt ;;
          *TYPE,FSTYPE*) printf 'disk \\n{kind} {fstype}\\n' ;;
          *NAME,FSTYPE*) printf 'vda\\nvda1 {fstype}\\n' ;;
          "test "* | "sh "*) true ;;
          *) echo "unexpected: $*" >&2; exit 99 ;;
        esac""")
        return dict(self.env, INSTALL_TARGET=str(self.bin / "target"))

    def test_used_disk_needs_erase_and_must_stand_alone(self):
        def plan(env, code, **extra):
            result = subprocess.run(["bash", "scripts/install-plan", "--host", "fixture"], cwd=self.repo,
                                    env=dict(env, **extra), text=True, capture_output=True)
            self.assertEqual(result.returncode, code, result.stdout + result.stderr)
            return result.stdout

        env = self.used_disk()
        self.assertIn("Not a blank disk", plan(env, 1))
        self.assertIn("ERASE accepts only 1", plan(env, 1, INSTALL_ERASE="yes"))
        self.assertIn("ERASE /dev/vda and everything on it", plan(env, 0, INSTALL_ERASE="1"))
        for member in (self.used_disk("LVM2_member"), self.used_disk("linux_raid_member"),
                       self.used_disk("ext4", kind="crypt")):
            self.assertIn("Remove it from that set first", plan(member, 1, INSTALL_ERASE="1"))
        # A disk in use blocks the installer, but not the preview of a machine
        # that has yet to restart into it.
        self.assertIn("ERROR /dev/vda has mounted", plan(self.used_disk(mounted="/"), 1, INSTALL_ERASE="1"))
        self.assertIn("OPEN  /dev/vda has mounted",
                      plan(self.used_disk(mounted="/", installer=False), 0, INSTALL_ERASE="1"))

    def test_erase_is_only_accepted_on_the_command_line(self):
        self.stub("bash", 'echo "erase=$INSTALL_ERASE"')
        make = lambda *args: subprocess.run(["make", "-s", "install", "HOST=fixture", *args], cwd=self.repo,
                                            env=dict(self.env, ERASE="1"), text=True, capture_output=True).stdout
        self.assertEqual(make(), "erase=\n")
        self.assertEqual(make("ERASE=1"), "erase=1\n")

    def test_remote_identity_is_verified_before_any_login(self):
        (self.repo / "nix/hosts/fixture/disk-config.nix").write_text("{}")
        keys = []
        for name in ("server", "other"):
            subprocess.run(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-f", str(self.base / name)], check=True)
            line = subprocess.run(["ssh-keygen", "-lf", str(self.base / f"{name}.pub")], check=True,
                                  text=True, capture_output=True).stdout
            keys.append(line.split()[1])
        public = " ".join((self.base / "server.pub").read_text().split()[:2])
        self.stub("ssh-keyscan", f"echo '# server:22 SSH-2.0-OpenSSH'; echo 'server {public}'")
        calls = self.base / "ssh-calls"
        self.stub("ssh", f'printf "%s\\n" "$@" >> {calls}; exit 255')
        env = dict(self.env, INSTALL_TOOLS="1")

        def remote(*args):
            result = subprocess.run(["make", "-s", "install-plan", "HOST=fixture", "REMOTE=root@server", *args],
                                    cwd=self.repo, env=env, text=True, capture_output=True)
            self.assertEqual(result.returncode, 2)
            return result.stderr

        self.assertIn("Set HOST_KEY=", remote())
        self.assertIn("does not match HOST_KEY", remote(f"HOST_KEY={keys[1]}"))
        self.assertFalse(calls.exists())
        self.assertIn("Cannot log in", remote(f"HOST_KEY={keys[0]}"))
        # ssh keeps the first value given for an option.
        options = [arg for arg in calls.read_text().splitlines() if "=" in arg]
        self.assertEqual(next(o for o in options if o.startswith("StrictHostKeyChecking")),
                         "StrictHostKeyChecking=yes")
        self.assertFalse(self.evaluated.exists())

    def test_unparseable_evaluation_is_refused(self):
        self.stub("nix", "echo 'warning: not json'")
        self.assertIn("Unexpected layout evaluation output",
                      self.plan("make", "-s", "install-plan", "HOST=fixture"))


if __name__ == "__main__":
    unittest.main()
