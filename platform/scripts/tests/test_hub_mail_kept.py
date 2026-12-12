# Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
# SPDX-License-Identifier: AGPL-3.0-only
"""Hub deploys leave a running, unchanged hub-mail alone (Ray 2026-12-12: a deploy that takes mail down needs his
yes), and renewed certificates still reach Exim without a restart (refresh_certs.sh)."""
import os
import pathlib
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[3]
BUILD = (ROOT / ".github/workflows/build.yml").read_text()
REFRESH = ROOT / "platform/mail/refresh_certs.sh"


class DeployKeepsMail(unittest.TestCase):
    def test_hub_mail_removed_only_when_changed(self):
        self.assertIn('if [ \\"\\$mail_keep\\" = no ]; then (docker compose rm -sf hub-mail', BUILD)
        self.assertNotIn("            (docker compose rm -sf hub-mail >/dev/null 2>&1 || true) &&", BUILD)
        for check in ("{{.State.Running}}", "rokct/hub-mail:local", "com.docker.compose.config-hash",
                      "docker compose config --hash hub-mail"):
            self.assertIn(check, BUILD)

    def test_entrypoint_refreshes_certs_in_background(self):
        entry = (ROOT / "platform/mail/entrypoint.sh").read_text()
        self.assertIn("/usr/local/bin/refresh_certs.sh", entry)
        self.assertIn("COPY mail/refresh_certs.sh", (ROOT / "platform/mail/Dockerfile").read_text())


class RefreshCerts(unittest.TestCase):
    def run_refresh(self, le, tls):
        env = dict(os.environ, LE=le, TLS=tls, PRIMARY_HOSTNAME="mail.a.test", EXIM_USER=str(os.getgid()))
        return subprocess.run(["bash", str(REFRESH)], env=env, capture_output=True, text=True, check=True).stdout

    def test_copies_renewed_certs_and_skips_unchanged(self):
        with tempfile.TemporaryDirectory() as t:
            le, tls = os.path.join(t, "live"), os.path.join(t, "tls")
            for host in ("mail.a.test", "mail.b.test"):
                os.makedirs(os.path.join(le, host))
                for f in ("fullchain.pem", "privkey.pem"):
                    pathlib.Path(le, host, f).write_text(host + f + "v1")
            os.makedirs(tls)
            out = self.run_refresh(le, tls)
            self.assertIn("refreshed mail.a.test", out)
            self.assertIn("refreshed mail.b.test", out)
            self.assertEqual(pathlib.Path(tls, "sni/mail.b.test/fullchain.pem").read_text(), "mail.b.testfullchain.pemv1")
            self.assertEqual(self.run_refresh(le, tls), "")
            pathlib.Path(le, "mail.b.test/fullchain.pem").write_text("renewed")
            self.assertEqual(self.run_refresh(le, tls).strip(), "refreshed mail.b.test")
            self.assertEqual(pathlib.Path(tls, "sni/mail.b.test/fullchain.pem").read_text(), "renewed")


if __name__ == "__main__":
    unittest.main()
