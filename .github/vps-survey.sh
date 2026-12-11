#!/usr/bin/env bash
set +e
docker ps --format '{{.Names}} {{.Status}}' | grep -E "^platform-app-[0-9]+ |sticks-engine$"
docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "select * from sticks_tenant_pulsar"
docker exec rokct-sticks-engine ls -la /data/secrets | awk '{print $1,$3,$4,$9}' | head -20
A=$(docker ps --format '{{.Names}}' | grep -E "^platform-app-[0-9]+$" | head -1)
docker exec $A sh -c 'test -r /sticks-engine/secrets/engine_secret && echo hub-can-read'
echo enotfound-since-deploy $(docker logs --since 20m rokct-sticks-engine 2>&1 | grep -c ENOTFOUND)
