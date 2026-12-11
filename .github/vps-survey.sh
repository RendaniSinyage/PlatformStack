#!/usr/bin/env bash
set +e
A=$(docker ps --format '{{.Names}}' | grep -E "^platform-app-[0-9]+$" | head -1)
docker exec $A sh -c 'for p in /proc/[0-9]*; do c=$(tr "\0" " " < $p/cmdline 2>/dev/null); case "$c" in *serve*) echo "$c"; tr "\0" "\n" < $p/environ | grep -E "^STICKS_(ENGINE_URL|PULSAR)";; esac; done' 2>&1 | head
docker logs $A 2>&1 | grep -viE "GET /api/method/(ping|status)|HTTP/1" | head -20 | cut -c1-300
docker exec $A python3 -c "import urllib.request;print(urllib.request.urlopen('http://sticks-engine:3100/health',timeout=5).status)" 2>&1 | tail -1
