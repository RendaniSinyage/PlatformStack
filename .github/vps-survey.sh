#!/bin/bash
docker exec -i $(docker ps --format "{{.Names}}" | grep -E "^platform-app-[0-9]+$" | head -1) python3 - <<'PY'
import os, json, urllib.request
def req(url, body=None, h={}):
    r = urllib.request.Request(url, json.dumps(body).encode() if body is not None else None, {"content-type":"application/json", **h})
    try:
        with urllib.request.urlopen(r, timeout=20) as f: return f.status, json.loads(f.read() or b"{}")
    except urllib.error.HTTPError as e: return e.code, (e.read()[:300]).decode(errors="replace")
s, b = req("https://platform.usesticks.com/api/method/login", {"usr": os.environ["IGNITION_ADMIN_EMAIL"], "pwd": os.environ["IGNITION_ADMIN_PASSWORD"]})
print("login", s, str(b)[:200].replace(os.environ["IGNITION_ADMIN_PASSWORD"],"x")); m = b.get("message") or b if isinstance(b, dict) else {}
m = m.get("data", m) if isinstance(m, dict) else m
t = m.get("token")
H = {"authorization": "Bearer "+t}
for path in ('/api/resource/Company?fields=["name","company_name","abbr","country","default_currency"]', '/api/v1/resource/Company?fields=["name","abbr","country"]'):
    s, b = req("https://platform.usesticks.com"+path.replace('"','%22').replace('[','%5B').replace(']','%5D'), None, H)
    print(path.split("?")[0], s, json.dumps(b)[:600])
PY
