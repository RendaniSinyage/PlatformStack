#!/bin/bash
docker exec -i $(docker ps --format "{{.Names}}" | grep -E "^platform-app-[0-9]+$" | head -1) python3 - <<'PY'
import urllib.request
for t in ["CAhCESwHKAGz63TyWXcc5nmscyL_R1BkZLlrVpT0mrE"]:
    r = urllib.request.Request("https://platform.usesticks.com/api/method/logout", b"{}", {"content-type":"application/json","authorization":"Bearer "+t})
    try:
        print("logout", urllib.request.urlopen(r, timeout=20).status)
    except Exception as e: print("logout", e)
PY
