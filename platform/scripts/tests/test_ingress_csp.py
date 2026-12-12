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
# along with this program. If not, see <https://www.gnu.org/licenses/>.
"""The ingress sends an enforced Content-Security-Policy on every host, with eval allowed for rokct.ai only."""
import re
import unittest
from pathlib import Path

ENTRYPOINT = Path(__file__).resolve().parents[2] / "pulsar" / "ingress" / "entrypoint.sh"


def heredoc(name):
    text = ENTRYPOINT.read_text()
    m = re.search(r"cat >(/etc/nginx/" + re.escape(name) + r") <<'SEC'\n(.*?)\nSEC\n", text, re.S)
    assert m, f"no heredoc for {name}"
    return m.group(2)


def security_conf():
    return heredoc("conf.d/01-security.conf")


def policies():
    """Map from host (or 'default') to the policy string in the $csp_policy map."""
    body = re.search(r"map \$host \$csp_policy \{\n(.*?)\n\}", security_conf(), re.S).group(1)
    out = {}
    for line in body.splitlines():
        m = re.match(r'\s*(\S+)\s+"([^"]*)";$', line)
        assert m, f"unparsed map line: {line!r}"
        out[m.group(1)] = m.group(2)
    return out


class IngressCspTest(unittest.TestCase):
    def test_policy_is_enforced_not_report_only(self):
        headers = heredoc("security_headers.conf")
        self.assertNotIn("Report-Only", headers)
        self.assertRegex(headers, r"add_header Content-Security-Policy \$csp_policy always;")

    def test_default_policy_has_no_eval_and_no_wildcard_scripts(self):
        default = policies()["default"]
        self.assertNotIn("unsafe-eval", default)
        self.assertIn("script-src 'self' 'unsafe-inline';", default)
        self.assertNotRegex(default, r"script-src[^;]*https:")
        for directive in ("object-src 'none'", "base-uri 'self'", "frame-ancestors 'self'"):
            self.assertIn(directive, default)

    def test_eval_is_allowed_only_for_rokct(self):
        p = policies()
        self.assertEqual(set(p), {"default", "rokct.ai"})
        self.assertIn("script-src 'self' 'unsafe-inline' 'unsafe-eval';", p["rokct.ai"])
        self.assertEqual(p["rokct.ai"].replace(" 'unsafe-eval'", ""), p["default"])


if __name__ == "__main__":
    unittest.main()
