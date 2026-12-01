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

"""Platform test helper: calls the hub's API as its Administrator (run_platform_test.sh).
  hub_api.py token              a one-time tenant enrolment token (control:hub_issue_enrolment_token), printed
  hub_api.py mark-paid <order>  marks a PayFast credit order Paid, as PayFast's notice would (CI cannot reach PayFast)
Env: PLATFORM_TEST_HUB_URL, PULSAR_HUB_ADMIN_PASSWORD. Prints nothing else (public CI log)."""
import json
import os
import sys
import urllib.parse
import urllib.request

HUB = os.environ["PLATFORM_TEST_HUB_URL"].rstrip("/")


def call(method, path, body=None, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "token " + token
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(HUB + path, data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read() or b"{}")


def login():
    out = call("POST", "/api/method/login", {"usr": "Administrator", "pwd": os.environ["PULSAR_HUB_ADMIN_PASSWORD"]})
    return out.get("token") or (out.get("message") or {}).get("token")


def main(argv):
    token = login()
    if argv[1] == "token":
        out = call("POST", "/api/method/control:hub_issue_enrolment_token",
                   {"server": "platform-test", "docker_type": "tenant"}, token)
        print(out["message"]["enrolment_token"])
    elif argv[1] == "mark-paid":
        name = urllib.parse.quote(argv[2], safe="")
        call("PUT", "/api/resource/PayFast%20Credit%20Order/" + name, {"state": "Paid"}, token)
    else:
        sys.exit("unknown command")


if __name__ == "__main__":
    main(sys.argv)
