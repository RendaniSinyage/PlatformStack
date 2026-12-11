#!/usr/bin/env bash
docker ps --format '{{.Names}} {{.Status}}' | grep -E "platform-app|sticks-engine"  || true
docker exec -i sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "select id, pulsar_url from tenants" 2>&1 | grep -o "hub.*8001.*" | head || true
docker logs --since 30m rokct-sticks-engine 2>&1 | grep -cE "ENOTFOUND" || true
docker logs --since 30m rokct-sticks-engine 2>&1 | grep -E "run.failed" | tail -2 | grep -o "error=.*" || true
A=$(docker ps --format '{{.Names}}' | grep -E "platform-app-[0-9]" | head -1) || true
docker exec -i "$A" python3 -c " || true
import os;from pulsar import ignition || true
" 2>/dev/null; echo app=$A || true
docker exec -i platform-db-1 psql -U postgres -Atc "select datname from pg_database" | grep '^p_' | while read d; do docker exec -i platform-db-1 psql -U postgres -d $d -Atc "select name, default_currency from \"tabCompany\"" 2>&1 | head -3; done || true
