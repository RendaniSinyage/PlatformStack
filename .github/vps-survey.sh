#!/bin/bash
echo "== containers"; docker ps --format '{{.Names}} {{.Status}} {{.Image}}' | grep -E 'gateway|engine|platform-app|ingress'
echo "== app env names"; docker exec platform-app-1 env | grep -E '^(IGNITION_ADMIN_EMAIL|STICKS_ENGINE_URL)=' | sed -E 's/=.+/=<set>/'
echo "== engine env names"; docker exec rokct-sticks-engine env | grep -E '^STICKS_GATEWAY' | sed -E 's/=.+/=<set>/'
echo "== status"; curl -s https://platform.usesticks.com/api/method/status; echo
echo "== gateway test"
docker exec rokct-sticks-engine sh -c 'K=$(cat /app/secrets/gateway_key 2>/dev/null || cat $(find / -name gateway_key 2>/dev/null|head -1)); U=${STICKS_GATEWAY_URL:-http://model-gateway:8080}; wget -qO- --header "x-api-key: $K" --header "anthropic-version: 2023-06-01" --header "content-type: application/json" --post-data "{\"model\":\"claude-haiku-5-5\",\"max_tokens\":20,\"messages\":[{\"role\":\"user\",\"content\":\"Say hi\"}]}" $U/anthropic/v1/messages 2>&1 | head -c 400' ; echo
echo "== admin login test"
docker exec platform-app-1 sh -c 'curl -s -o /dev/null -w "%{http_code}" -X POST http://127.0.0.1:8000/api/method/login -H "Host: platform.usesticks.com" --data-urlencode "usr=$IGNITION_ADMIN_EMAIL" --data-urlencode "pwd=$IGNITION_ADMIN_PASSWORD"'; echo
docker exec platform-app-1 env | grep -oE '^[A-Z_]*ADMIN[A-Z_]*=' 
