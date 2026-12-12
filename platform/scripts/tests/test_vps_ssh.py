# Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published
# by the Free Software Foundation, version 3.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# Tests for platform/scripts/vps_ssh.sh: which login a deploy uses, the fallback, and the one sudoers line.
# ssh, ssh-keygen, ssh-keyscan and sshpass are stubs on PATH; the real vps_ssh.sh and the real repo files run.
import base64
import hashlib
import os
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent.parent
FAKE_KEY = "-----BEGIN OPENSSH PRIVATE KEY-----\nZmFrZQ==\n-----END OPENSSH PRIVATE KEY-----\n"
SUDOERS_LINE = "rokct-deploy ALL=(root) NOPASSWD: /usr/local/sbin/rokct-deploy-run *"

STUB_SSH = """#!/usr/bin/env bash
printf 'ssh %s\\n' "$*" >> "$FAKE_LOG"
cat >/dev/null
case "$*" in
  *rokct-deploy@*" version"*)
    if [ "${FAKE_DEPLOY_OK:-0}" = 1 ]; then printf '%s\\n' "$FAKE_VERSION_HASH"; exit 0; fi
    exit 255 ;;
esac
exit 0
"""
STUB_SSHPASS = """#!/usr/bin/env bash
printf 'sshpass %s\\n' "$1" >> "$FAKE_LOG"
[ "$1" = -e ] && shift
exec "$@"
"""
STUB_OK = "#!/usr/bin/env bash\nexit 0\n"


class VpsSshTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        root = Path(self.tmp.name)
        self.repo = root / "repo"
        (self.repo / "platform" / "scripts").mkdir(parents=True)
        for name in ["vps_ssh.sh", "rokct_deploy_run.sh", "deploy_master_control_plane.sh",
                     "rokct_deploy_bootstrap.sh", "rokct_deploy.pub"]:
            shutil.copy(SCRIPTS / name, self.repo / "platform" / "scripts" / name)
        (self.repo / "overrides" / "occultation" / ".env").mkdir(parents=True)
        self.bin = root / "bin"
        self.bin.mkdir()
        for name, body in [("ssh", STUB_SSH), ("sshpass", STUB_SSHPASS), ("ssh-keygen", STUB_OK),
                           ("ssh-keyscan", STUB_OK), ("sudo", STUB_OK)]:
            stub = self.bin / name
            stub.write_text(body)
            stub.chmod(0o755)
        self.workspace = root / "workspace"
        self.workspace.mkdir()
        self.log = root / "calls.log"
        self.home = root / "home"
        self.home.mkdir()
        self.expected_hash = hashlib.sha256(
            (SCRIPTS / "rokct_deploy_run.sh").read_bytes() + (SCRIPTS / "deploy_master_control_plane.sh").read_bytes()
        ).hexdigest()

    def tearDown(self):
        self.tmp.cleanup()

    def write_env(self, lines):
        (self.repo / "overrides" / "occultation" / ".env" / "production.env").write_text("\n".join(lines) + "\n")

    def deploy(self, deploy_ok, version_hash=None, script="RUN prepare-static"):
        self.log.write_text("")
        env = {
            "PATH": f"{self.bin}:/usr/bin:/bin",
            "HOME": str(self.home),
            "GITHUB_WORKSPACE": str(self.workspace),
            "SECRET_SSH_HOST": "203.0.113.10",
            "SECRET_SSH_KEY": "",
            "FAKE_LOG": str(self.log),
            "FAKE_DEPLOY_OK": "1" if deploy_ok else "0",
            "FAKE_VERSION_HASH": self.expected_hash if version_hash is None else version_hash,
        }
        result = subprocess.run(
            ["bash", "-e", "-c", f". platform/scripts/vps_ssh.sh; {script}; echo FINISHED"],
            cwd=self.repo, env=env, capture_output=True, text=True, stdin=subprocess.DEVNULL, timeout=60,
        )
        return result, self.log.read_text()

    def key_b64(self):
        return base64.b64encode(FAKE_KEY.encode()).decode()

    def test_deploy_key_set_and_login_works_uses_restricted_account_only(self):
        self.write_env(["MASTER_VPS_USER=ubuntu", "MASTER_VPS_PASSWORD=test-admin-password",
                        f"MASTER_VPS_DEPLOY_KEY_B64={self.key_b64()}"])
        result, calls = self.deploy(deploy_ok=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("FINISHED", result.stdout)
        self.assertIn("ssh -i ", calls)
        self.assertIn("rokct-deploy@203.0.113.10 sudo -n /usr/local/sbin/rokct-deploy-run prepare-static", calls)
        self.assertNotIn("ubuntu@", calls)
        self.assertNotIn("sshpass", calls)
        self.assertNotIn("bootstrap", calls)
        self.assertNotIn("::warning title=Master VPS deploy login", result.stdout)

    def test_deploy_key_set_but_login_refused_falls_back_to_admin_with_warning(self):
        self.write_env(["MASTER_VPS_USER=ubuntu", "MASTER_VPS_PASSWORD=test-admin-password",
                        f"MASTER_VPS_DEPLOY_KEY_B64={self.key_b64()}"])
        result, calls = self.deploy(deploy_ok=False)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("::warning title=Master VPS deploy login::", result.stdout)
        self.assertIn("sshpass -e", calls)
        self.assertIn("ubuntu@203.0.113.10 sudo -n bash -c", calls)
        self.assertIn("rokct_deploy_bootstrap.sh", calls)
        self.assertIn("ubuntu@203.0.113.10 sudo -n /usr/local/sbin/rokct-deploy-run prepare-static", calls)
        # The only call to the deploy account is the version probe.
        self.assertEqual([l for l in calls.splitlines() if "rokct-deploy@" in l and " version" not in l], [])

    def test_stale_wrapper_on_server_also_falls_back_and_refreshes(self):
        self.write_env(["MASTER_VPS_USER=ubuntu", "MASTER_VPS_PASSWORD=test-admin-password",
                        f"MASTER_VPS_DEPLOY_KEY_B64={self.key_b64()}"])
        result, calls = self.deploy(deploy_ok=True, version_hash="0" * 64)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("::warning title=Master VPS deploy login::", result.stdout)
        self.assertIn("rokct_deploy_bootstrap.sh", calls)
        self.assertNotIn("rokct-deploy@203.0.113.10 sudo -n /usr/local/sbin/rokct-deploy-run prepare-static", calls)

    def test_no_deploy_key_uses_admin_login_as_before_and_bootstraps_the_wrapper(self):
        self.write_env(["MASTER_VPS_USER=ubuntu", "MASTER_VPS_PASSWORD=test-admin-password"])
        result, calls = self.deploy(deploy_ok=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertNotIn("rokct-deploy@", calls)
        self.assertNotIn("::warning title=Master VPS deploy login", result.stdout)
        self.assertIn("sshpass -e", calls)
        self.assertIn("rokct_deploy_bootstrap.sh", calls)
        self.assertIn("ubuntu@203.0.113.10 sudo -n /usr/local/sbin/rokct-deploy-run prepare-static", calls)

    def test_root_admin_login_runs_the_wrapper_without_sudo(self):
        self.write_env(["MASTER_VPS_USER=root", "MASTER_VPS_PASSWORD=test-admin-password"])
        result, calls = self.deploy(deploy_ok=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("root@203.0.113.10 /usr/local/sbin/rokct-deploy-run prepare-static", calls)

    def test_invalid_deploy_key_is_ignored_with_warning(self):
        bad = base64.b64encode(b"not a key").decode()
        self.write_env(["MASTER_VPS_USER=ubuntu", "MASTER_VPS_PASSWORD=test-admin-password",
                        f"MASTER_VPS_DEPLOY_KEY_B64={bad}"])
        result, calls = self.deploy(deploy_ok=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("::warning title=Master VPS deploy key::", result.stdout)
        self.assertNotIn("rokct-deploy@", calls)

    def test_no_credentials_at_all_fails_loudly(self):
        self.write_env(["MASTER_VPS_USER=ubuntu"])
        result, _ = self.deploy(deploy_ok=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("::error title=Master VPS deploy cannot run::", result.stdout)

    def test_sudoers_line_is_exact_and_limited_to_the_wrapper(self):
        text = (SCRIPTS / "rokct_deploy_bootstrap.sh").read_text()
        found = re.findall(r"^SUDOERS_LINE='(.*)'$", text, flags=re.MULTILINE)
        self.assertEqual(found, [SUDOERS_LINE])
        self.assertIn("visudo -cf", text)
        self.assertIn('install -m 0440 -o root -g root "$SRC/sudoers" /etc/sudoers.d/rokct-deploy', text)

    def test_deploy_user_key_is_restricted_and_password_is_locked(self):
        text = (SCRIPTS / "rokct_deploy_bootstrap.sh").read_text()
        self.assertIn("usermod -p '!' \"$DEPLOY_USER\"", text)
        self.assertIn("printf 'restrict %s\\n'", text)

    def test_shell_scripts_parse(self):
        for name in ["vps_ssh.sh", "rokct_deploy_run.sh", "deploy_master_control_plane.sh", "rokct_deploy_bootstrap.sh"]:
            r = subprocess.run(["bash", "-n", str(SCRIPTS / name)], capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, f"{name}: {r.stderr}")

    def test_wrapper_refuses_unknown_action(self):
        r = subprocess.run(["bash", str(SCRIPTS / "rokct_deploy_run.sh"), "bogus"], capture_output=True, text=True)
        self.assertNotEqual(r.returncode, 0)


if __name__ == "__main__":
    unittest.main()
