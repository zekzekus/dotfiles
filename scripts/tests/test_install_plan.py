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
        shutil.copy(ROOT / "scripts/install-plan", self.repo / "scripts/install-plan")
        shutil.copy(ROOT / "scripts/install", self.repo / "scripts/install")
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
                                  (["HOST=fixture", "REMOTE=other"], "Remote installation is not supported")]:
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

    def test_unparseable_evaluation_is_refused(self):
        self.stub("nix", "echo 'warning: not json'")
        self.assertIn("Unexpected layout evaluation output",
                      self.plan("make", "-s", "install-plan", "HOST=fixture"))


if __name__ == "__main__":
    unittest.main()
