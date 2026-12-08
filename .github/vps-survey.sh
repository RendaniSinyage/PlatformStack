#!/bin/bash
for c in platform-app-1 platform-app-worker-1; do echo "== $c"; docker exec $c env | grep -iE 'STICKS|ENGINE|PULSAR_URL|3100' | sed -E 's/(KEY|SECRET|TOKEN|PASS)[^=]*=.*/\1=***/I'; docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' $c; done
echo "== engine"; docker exec rokct-sticks-engine env | grep -iE 'PULSAR|HUB|URL' | grep -viE 'key|secret|token|pass|DATABASE'; docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' rokct-sticks-engine
echo "== ingress"; docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' rokct-ingress; docker exec rokct-ingress sh -c 'grep -rh "sticks-engine" /etc/nginx/ | sort -u | head'
echo "== tenants"; docker ps --format '{{.Names}}' | grep -iE 'tenant|shared'
