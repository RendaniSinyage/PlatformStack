#!/usr/bin/env bash
set +e
A=$(docker ps --format '{{.Names}}' | grep -E "^platform-app-[0-9]+$" | head -1)
docker exec $A sh -c 'ls /srv/pulsar /srv/pulsar/*/logs 2>/dev/null | head -30; python3 -c "import pulsar.hub_company_v16 as m; print(m.__file__)"'
docker logs $A 2>&1 | tail -25 | cut -c1-300
