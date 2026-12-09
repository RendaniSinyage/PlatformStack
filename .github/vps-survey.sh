#!/bin/bash
docker logs --since 15m rokct-ingress 2>&1 | grep "Dart" | awk '{print $4, $6, $7, $9}' | tail -40
echo "--- engine errors"
docker logs --since 15m rokct-sticks-engine 2>&1 | grep -E "status=(4|5)[0-9][0-9]|ERROR" | grep -oE "http.method=[A-Z]+ http.route=[^ ]+ http.status=[0-9]+|ERROR.{0,200}" | sort | uniq -c | head -20
A=$(docker ps --format "{{.Names}}" | grep -E "^platform-app-[0-9]+$" | head -1)
echo "--- hub tracebacks ($A)"
docker logs --since 15m $A 2>&1 | grep -E "Error|Traceback|\" [45][0-9][0-9] " | grep -v ping | tail -15
