"""Platform test, run inside the tenant container: the credits calls the Sticks engine makes, over Pulsar's real
engine socket (pulsar.engine_socket), against platformstack's Postgres. Prints one line per check, nothing else, so a
public CI log shows no data. Exit 1 on the first failure."""
import http.client
import json
import os
import socket
import sys
import time

SOCK = os.environ["STICKS_PULSAR_SOCKET"]
SECRET = open(os.environ["STICKS_ENGINE_SECRET_FILE"]).read().strip()
GRANT = 10_000  # 1 credit (PULSAR_CONF_CREDITS_PER_CYCLE) in micros


class UnixConn(http.client.HTTPConnection):
    def connect(self):
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.settimeout(10)
        self.sock.connect(SOCK)


def call(path, body=None, secret=SECRET):
    c = UnixConn("localhost")
    c.request("POST", path, json.dumps(body or {}), {"Content-Type": "application/json", "Authorization": "Bearer " + secret})
    r = c.getresponse()
    out = r.status, json.loads(r.read() or b"{}")
    c.close()
    return out


def check(name, ok):
    print(("PASS " if ok else "FAIL ") + name, flush=True)
    if not ok:
        sys.exit(1)


for _ in range(60):
    if os.path.exists(SOCK):
        break
    time.sleep(2)
check("engine socket is served", os.path.exists(SOCK))

status, _ = call("/credits/balance", secret="not-the-secret")
check("a wrong engine secret is refused (401)", status == 401)

status, bal = call("/credits/balance")
check("balance is on and holds the plan's grant", status == 200 and bal.get("ok") is True and bal.get("balance_micros") == GRANT)
check("balance is not low at the start", bal.get("low") is False)
check("balance answers renews_at", "renews_at" in bal)

_, held = call("/credits/reserve", {"run": "platform-test-run-1", "stick": "s1", "user": "u1"})
check("a run is reserved a block", held.get("ok") is True and held.get("block_micros") == GRANT)
_, again = call("/credits/reserve", {"run": "platform-test-run-1"})
check("reserve is idempotent on the run", again == held)
_, settled = call("/credits/settle", {"run": "platform-test-run-1", "used_micros": GRANT, "usage": {}})
check("the run settles", settled.get("ok") is True)

_, bal = call("/credits/balance")
check("balance is empty and low after the run", bal.get("balance_micros") == 0 and bal.get("low") is True)

_, refused = call("/credits/reserve", {"run": "platform-test-run-2"})
check("the next run is refused at the reserve", refused == {"ok": False, "reason": "tenant_credits_exhausted"})
