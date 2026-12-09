#!/bin/bash
docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "INSERT INTO threads (id, \"spaceId\", \"botId\", \"userId\", \"createdAt\") SELECT gen_random_uuid()::text, \"spaceId\", id, \"userId\", now() FROM bots WHERE \"spawnKey\"='sticks-hub-lead' ON CONFLICT (\"botId\") DO NOTHING"
docker exec -i $(docker ps --format "{{.Names}}" | grep -E "^platform-app-[0-9]+$" | head -1) python3 - <<'PY'
import os, json, urllib.request
def post(url, body, h={}):
    r = urllib.request.Request(url, json.dumps(body).encode(), {"content-type":"application/json", **h})
    try:
        with urllib.request.urlopen(r, timeout=20) as f: return f.status, json.loads(f.read() or b"{}")
    except urllib.error.HTTPError as e: return e.code, (e.read()[:300]).decode(errors="replace")
s, b = post("https://platform.usesticks.com/api/method/login", {"usr": os.environ["IGNITION_ADMIN_EMAIL"], "pwd": os.environ["IGNITION_ADMIN_PASSWORD"]})
m = b.get("message") if isinstance(b, dict) and isinstance(b.get("message"), dict) else b
if isinstance(m, dict) and isinstance(m.get("data"), dict): print("data keys", sorted(m["data"].keys())); m = m["data"]
print("login", s, sorted(m.keys()) if isinstance(m, dict) else m)
t = m.get("token") if isinstance(m, dict) else None
if t:
    s2, b2 = post("https://platform.usesticks.com/api/v1/method/rokct.platform.api", {"cmd":"api.sticks.engine_token","payload":{}}, {"authorization":"Bearer "+t})
    print("engine_token", s2, sorted((b2.get("message") or b2).keys()) if isinstance(b2, dict) else b2)
    et = (b2.get("message") or b2).get("token") if isinstance(b2, dict) else None
    if et:
        s3, b3 = post("https://platform.usesticks.com/sticks-engine/internal/pulsar/sign-in", {}, {"authorization":"Bearer "+et, "origin":"rakazo://"})
        print("engine sign-in", s3, b3 if not isinstance(b3, dict) else sorted(b3.keys()))
        st = b3.get("token") if isinstance(b3, dict) else None
        for proc in ("me", "spaces/list", "bots/list"):
            s4, b4 = post("https://platform.usesticks.com/sticks-engine/rpc/" + proc, {"json": None}, {"authorization": "Bearer " + st, "origin": "rakazo://"})
            txt = json.dumps(b4)[:300] if proc != "me" else str(s4)
            print(proc, s4, txt if proc != "me" else "")
PY
