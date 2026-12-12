#!/usr/bin/env bash
set +e
echo "== limit_req"; sudo docker exec rokct-ingress sh -c 'grep -rn "limit_req\|sticks-engine" /etc/nginx/ | head -20'
echo "== direct rpc"; sudo docker exec rokct-ingress sh -c 'curl -s -m 10 -X POST -H "content-type: application/json" -d "{}" http://rokct-sticks-engine:3000/rpc/me -w " %{http_code}" 2>&1 || wget -qO- --post-data="{}" http://rokct-sticks-engine:3000/rpc/me 2>&1' | cut -c1-300
echo "== public rpc"; curl -s -m 10 -X POST -H "content-type: application/json" -d "{}" https://platform.usesticks.com/sticks-engine/rpc/me -w " %{http_code}\n" | cut -c1-300
echo "== engine rpc log"; sudo docker logs --since 2026-12-12T06:40:00 rokct-sticks-engine 2>&1 | grep -iE "rpc|503|unavailable" | tail -15 | cut -c1-300
echo "== ports"; sudo docker inspect rokct-sticks-engine --format '{{json .Config.ExposedPorts}} {{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}'
