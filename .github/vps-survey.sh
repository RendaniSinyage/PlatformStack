#!/usr/bin/env bash
set +e
echo "== ENV"; sudo docker exec rokct-sticks-engine sh -c 'for v in STICKS_ENGINE_URL STICKS_PULSAR_URL; do eval "x=\$$v"; echo "$v=$x"; done; env | grep -iE "^STICKS_.*(SECRET|ENGINE_SECRET)" | sed -E "s/=.*/=(set)/"; ls /run/secrets 2>/dev/null'
echo "== INGRESS rpc"; sudo docker logs --since 2026-12-12T06:30:00 rokct-ingress 2>&1 | grep -E "sticks-engine/(rpc|internal)/tickets|rpc/tickets" | sed -E 's/^([0-9.]+)/x.x.x.x/' | tail -15 | cut -c1-300
echo "== INGRESS rpc any"; sudo docker logs --since 2026-12-12T06:30:00 rokct-ingress 2>&1 | grep -oE '"(GET|POST) /sticks-engine/[^ ?]*[^"]*" [0-9]{3}' | sed -E 's/ HTTP[^"]*"//' | sort | uniq -c | sort -rn | head -25
