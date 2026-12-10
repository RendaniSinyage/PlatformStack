#!/bin/bash
docker exec -i $(docker ps --format "{{.Names}}" | grep -E "^platform-app-[0-9]+$" | head -1) python3 - <<'PY'
import os, json, urllib.request, urllib.parse
def req(url, body=None, h={}):
    r = urllib.request.Request(url, json.dumps(body).encode() if body is not None else None, {"content-type":"application/json", **h})
    try:
        with urllib.request.urlopen(r, timeout=20) as f: return f.status, json.loads(f.read() or b"{}")
    except urllib.error.HTTPError as e: return e.code, (e.read()[:400]).decode(errors="replace")
B="https://platform.usesticks.com"
s, b = req(B+"/api/method/login", {"usr": os.environ["IGNITION_ADMIN_EMAIL"], "pwd": os.environ["IGNITION_ADMIN_PASSWORD"]})
t = ((b.get("message") or b).get("data") or {}).get("token")
H = {"authorization": "Bearer "+t}
q = urllib.parse.urlencode({"fields": json.dumps(["name","creation","method","error"]), "filters": json.dumps([["creation",">","2026-12-09 18:30:00"],["creation","<","2026-12-09 20:30:00"]]), "limit_page_length": 50, "order_by": "creation asc"})
s, b = req(B+"/api/resource/Error Log?"+q.replace(" ","%20"), None, H)
rows = b.get("data", []) if isinstance(b, dict) else []
print("errors 18:30-20:30Z:", s, len(rows))
for r in rows: print(r.get("creation"), r.get("method"), (r.get("error") or "")[-500:].replace("\n"," | "))
q = urllib.parse.urlencode({"fields": json.dumps(["name","creation","method","error"]), "filters": json.dumps([["error","like","%tender%"]]), "limit_page_length": 20, "order_by": "creation desc"})
s, b = req(B+"/api/resource/Error Log?"+q, None, H)
rows = b.get("data", []) if isinstance(b, dict) else []
print("errors mentioning tender:", s, len(rows))
for r in rows: print(r.get("creation"), r.get("method"), (r.get("error") or "")[-500:].replace("\n"," | "))
for cmd in ("api.sticks.tenders.prefs_get", "api.sticks.tenders.prefs_set"):
    s, b = req(B+"/api/v1/method/rokct.platform.api", {"cmd": cmd, "payload": {}} if cmd.endswith("get") else {"cmd": cmd, "payload": {"__dry_probe": True}}, H) if cmd.endswith("get") else (None, None)
    if s: print(cmd, s, json.dumps(b)[:300])
req(B+"/api/method/logout", {}, H)
PY
