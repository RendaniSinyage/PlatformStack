#!/usr/bin/env bash
set +e
docker ps --format '{{.Names}} {{.Status}}' | grep -E "^platform-app-[0-9]+ |rokct-sticks-engine"
docker inspect rokct-sticks-engine --format '{{.Created}}'
docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "select * from sticks_tenant_pulsar"
