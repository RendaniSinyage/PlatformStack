#!/bin/bash
docker ps --format '{{.Names}} {{.Status}}' | grep platform-app
for c in $(docker ps --format '{{.Names}}' | grep -E '^platform-app'); do echo "== $c"; docker logs --since 15m $c 2>&1 | grep -iE -B2 -A12 "link_workspace|Traceback" | tail -60 | sed -E 's/[A-Za-z0-9._%+-]+@gmail\.com/***@gmail.com/g'; done
