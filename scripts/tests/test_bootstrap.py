"""Recovery identity checks with disposable age keys, no sudo or network."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]


class BootstrapTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.env = dict(os.environ, HOME=tmp.name, XDG_CONFIG_HOME=tmp.name)
        self.target = self.home / ".config/sops/age/keys.txt"
        self.source = self.home / "backup key"
        self.other = self.home / "other"
        self.bash = shutil.which("bash")
        self.bin = self.home / "bin"
        self.bin.mkdir()
        self.env["PATH"] = f"{self.bin}:{self.env['PATH']}"
        self.uses("ssh-config", "aws.yaml", "amp-runner-personal.env", "amp-runner-work.env")

    def stub(self, name, body):
        (self.bin / name).write_text(f"#!{self.bash}\n{body}\n")
        (self.bin / name).chmod(0o755)

    def uses(self, *names):
        self.stub("nix", "printf '%s' '" + "\n".join(names) + "'")

    def command(self, *args, **kwargs):
        return subprocess.run(args, cwd=self.home, env=self.env, capture_output=True,
                              text=True, check=True, **kwargs).stdout.strip()

    def fixtures(self):
        for path in (self.source, self.other):
            self.command("age-keygen", "-o", str(path))
        recipient = self.command("age-keygen", "-y", self.source)
        other = self.command("age-keygen", "-y", self.other)
        (self.home / "secrets").mkdir()
        for name, fmt, value in (
            ("ssh-config", "binary", "PRIVATE_TEST_VALUE"),
            ("aws.yaml", "yaml", "key: PRIVATE_TEST_VALUE"),
            ("amp-runner-personal.env", "dotenv", "KEY=PRIVATE_TEST_VALUE"),
            ("amp-runner-work.env", "dotenv", "KEY=PRIVATE_TEST_VALUE"),
        ):
            # Either key can decrypt; only the named one can restore this host.
            encrypted = self.command("sops", "encrypt", "--age", f"{recipient},{other}",
                                     "--input-type", fmt, "--output-type", fmt,
                                     "/dev/stdin", input=value)
            (self.home / "secrets" / name).write_text(encrypted + "\n")
        (self.home / ".sops.yaml").write_text(f"keys:\n  - &other {other}\n  - &fixture {recipient}\n")

    def restore(self, *args, code=1):
        run = subprocess.run([self.bash, ROOT / "scripts/restore-age", "fixture", *args],
                             cwd=self.home, env=self.env, capture_output=True, text=True)
        self.assertEqual(run.returncode, code, run.stderr)
        self.assertNotIn("AGE-SECRET-KEY", run.stdout + run.stderr)
        self.assertNotIn("PRIVATE_TEST_VALUE", run.stdout + run.stderr)
        return run.stderr

    def test_no_implicit_or_remote_activation(self):
        for args in ([], ["HOST=fixture", "REMOTE=example"]):
            result = subprocess.run(["make", "-s", "bootstrap", *args], cwd=ROOT,
                                    env=dict(self.env, HOST="fixture"), text=True, capture_output=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("local HOST explicitly", result.stderr)

    def test_wrong_recipient_and_damaged_ciphertext_leave_no_key(self):
        self.fixtures()
        self.assertIn("Supply AGE_KEY", self.restore())
        self.assertIn("does not match", self.restore(self.other))
        (self.home / "secrets/aws.yaml").write_text("invalid")
        self.assertIn("Cannot decrypt secrets/aws.yaml", self.restore(self.source))
        self.assertEqual(list(self.target.parent.iterdir()), [])

    def test_only_secrets_the_host_uses_must_decrypt(self):
        self.fixtures()
        (self.home / "secrets/amp-runner-work.env").write_text("not granted to this host")
        self.assertIn("Cannot decrypt secrets/amp-runner-work.env", self.restore(self.source))
        self.uses("ssh-config", "aws.yaml")
        self.restore(self.source, code=0)

    def test_failed_evaluation_installs_nothing(self):
        self.fixtures()
        self.stub("nix", "exit 1")
        self.assertIn("Cannot evaluate", self.restore(self.source))
        self.assertEqual(list(self.target.parent.iterdir()), [])

    def test_restore_from_1password_document(self):
        self.fixtures()
        op = '''case "$*" in
          whoami) [[ -n ${OP_SESSION_test:-} ]] ;;
          "account list") ;;
          "account add --signin") echo "export OP_SESSION_test=1" ;;
          "document get sops-age-fixture") [[ -n ${OP_SESSION_test:-} ]] && cat "%s" ;;
          *) exit 9 ;;
        esac'''
        self.stub("op", "exit 1")
        self.assertIn("sign-in failed", self.restore("1password"))
        self.stub("op", op % self.other)
        self.assertIn("does not match", self.restore("1password"))
        self.assertEqual(list(self.target.parent.iterdir()), [])
        self.stub("op", op % self.source)
        self.restore("1password", code=0)
        self.assertEqual(self.target.read_bytes(), self.source.read_bytes())

    def test_resume_without_media_reuses_verified_key(self):
        self.fixtures()
        self.restore(self.source, code=0)
        self.assertEqual(self.target.read_bytes(), self.source.read_bytes())
        self.assertEqual(self.target.stat().st_mode & 0o777, 0o600)
        inode = self.target.stat().st_ino
        self.source.unlink()
        self.restore(code=0)
        self.assertEqual(self.target.stat().st_ino, inode)
        self.assertEqual(list(self.target.parent.iterdir()), [self.target])

    def test_refuse_existing_unknown_key_and_symlink(self):
        self.fixtures()
        self.target.parent.mkdir(parents=True)
        self.target.symlink_to(self.source)
        self.assertIn("symlink", self.restore(self.source))
        self.target.unlink()
        shutil.copy(self.other, self.target)
        self.assertIn("does not match", self.restore(self.source))
        self.assertTrue(self.target.read_bytes() == self.other.read_bytes())
