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
        self.env = dict(PATH=os.environ["PATH"], HOME=tmp.name, XDG_CONFIG_HOME=tmp.name,
                        NIX_REMOTE="dummy://")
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
        rules = "".join(
            f"  - path_regex: secrets/{pattern}$\n    key_groups:\n      - age:\n"
            "          - *fixture\n          - *other\n"
            for pattern in (r"amp-runner-(personal|work)\.env", "ssh-config", r"aws\.yaml")
        )
        (self.home / ".sops.yaml").write_text(
            f"keys:\n  - &other {other}\n  - &fixture {recipient}\n\ncreation_rules:\n{rules}"
        )

    def enrollment(self):
        self.fixtures()
        shutil.copy(ROOT / "Makefile", self.home)
        (self.home / "scripts").mkdir()
        for script in ("enroll-age", "host-secrets"):
            shutil.copy(ROOT / "scripts" / script, self.home / "scripts")
        self.command("age-keygen", "-pq", "-o", "new")
        (self.home / "new.pub").write_text(self.command("age-keygen", "-y", "new") + "\n")
        self.env["SOPS_AGE_KEY_FILE"] = str(self.source)

    def test_enroll_only_consumed_files(self):
        self.enrollment()
        # Exercise the shared Nix selector with multiple secrets in one file.
        self.stub("nix", f'''[[ $5 == .#nixosConfigurations.nixos2.config.home-manager.users.zekus.sops.secrets ]] || exit 1
          exec {shutil.which("nix")} --extra-experimental-features nix-command eval --raw --expr '{{
            ssh.sopsFile = "/fixture/ssh-config";
            arn.sopsFile = "/fixture/aws.yaml";
            mfa.sopsFile = "/fixture/aws.yaml";
            runner.sopsFile = "/fixture/amp-runner-personal.env";
          }}' --apply "$7"''')
        excluded = self.home / "secrets/amp-runner-work.env"
        before = excluded.read_bytes()
        self.command("make", "enroll-age", "HOST=nixos2", "RECIPIENT=new.pub")
        self.assertEqual(before, excluded.read_bytes())
        for key in (self.source, self.other, self.home / "new"):
            self.env["SOPS_AGE_KEY_FILE"] = str(key)
            for path in (self.home / "secrets").iterdir():
                if key.name == "new" and path == excluded:
                    with self.assertRaises(subprocess.CalledProcessError):
                        self.command("sops", "decrypt", path)
                else:
                    self.assertIn("PRIVATE_TEST_VALUE", self.command("sops", "decrypt", path))
        self.command(self.bash, ROOT / "scripts/restore-age", "nixos2", "new")

    def test_enrollment_refusals_leave_checkout_untouched(self):
        self.enrollment()
        paths = [self.home / ".sops.yaml", *(self.home / "secrets").iterdir()]
        before = [p.read_bytes() for p in paths]
        for host, public, key, reason in (
            ("fixture", "new.pub", self.source, "already registered"),
            ("", "new.pub", self.source, "Use make enroll-age"),
            ("nixos2", "new", self.source, "one public"),
            ("nixos2", "new.pub", self.home / "new", "Cannot decrypt"),
        ):
            self.env["SOPS_AGE_KEY_FILE"] = str(key)
            with self.assertRaises(subprocess.CalledProcessError) as failure:
                self.command("make", "enroll-age", f"HOST={host}", f"RECIPIENT={public}")
            self.assertIn(reason, failure.exception.stderr)
            self.assertNotIn("AGE-SECRET-KEY", failure.exception.stderr)
            self.assertEqual(before, [p.read_bytes() for p in paths])

    def test_next_steps_follow_desktop_configuration(self):
        for enabled in ("true", "false"):
            config = f'''{{
              users.users = {{ zekus.isNormalUser = true; daemon.isNormalUser = false;
                              guest.isNormalUser = {enabled}; }};
              programs._1password.enable = {enabled};
              services.tailscale.enable = {enabled};
              home-manager.users.zekus.services.amp-runners.enable = {enabled};
            }}'''
            steps = self.command(shutil.which("nix"), "--extra-experimental-features", "nix-command",
                                 "eval", "--impure", "--raw", "--expr", config,
                                 "--apply", f"import {ROOT}/nix/provision/next-steps.nix")
            self.assertEqual(steps.startswith("make keys"), enabled == "true")
            self.assertNotIn("passwd zekus", steps)
            self.assertNotIn("passwd daemon", steps)
            for item in ("passwd guest", "tailscale up", "Amp runners"):
                self.assertEqual(item in steps, enabled == "true")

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
