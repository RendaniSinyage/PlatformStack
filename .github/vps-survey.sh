#!/bin/bash
A=$(docker ps --format "{{.Names}}" | grep -E "^platform-app-[0-9]+$" | head -1); echo app=$A
docker exec $A sh -c 'for p in $(pgrep -f "pulsar.ignition"); do tr "\0" "\n" < /proc/$p/environ | grep -E "^STICKS_" | sed -E "s/=(.{0,40}).*/=\1/"; echo --; done | head -20'
docker exec $A sh -c 'grep -c register_with_engine /opt/pulsar/framework/pulsar/ignition/pulsar_api.py 2>/dev/null || find / -name pulsar_api.py -path "*ignition*" 2>/dev/null | head -2'
docker exec sticks-engine-postgres-1 sh -c 'psql -U postgres -Atc "\l"' 2>&1 | cut -d"|" -f1 | head
