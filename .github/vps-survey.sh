#!/bin/bash
docker exec rokct-sticks-engine sh -c 'for p in $(ls /proc | grep -E "^[0-9]+$"); do c=$(tr "\0" " " < /proc/$p/cmdline 2>/dev/null | cut -c1-80); [ -n "$c" ] && echo "$p $c"; done | head; tr "\0" "\n" < /proc/1/environ | cut -d= -f1 | grep -i secret; for p in $(pgrep node); do tr "\0" "\n" < /proc/$p/environ | grep -i "SECRETS_DIR"; done; ls /data /data/secrets 2>&1 | head -20; docker 2>/dev/null; cat /proc/1/cmdline | tr "\0" " "'
docker inspect rokct-sticks-engine --format '{{json .Config.Entrypoint}} {{json .Config.Cmd}}'
