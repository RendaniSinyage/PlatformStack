#!/usr/bin/env bash
docker ps --format '{{.Names}} {{.Status}}' | grep -E "platform-app|sticks-engine" 
docker exec -i sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "select * from tenants" 2>&1 | grep -o "hub.*8001.*" | head
docker logs --since 30m rokct-sticks-engine 2>&1 | grep -cE "ENOTFOUND"
docker logs --since 30m rokct-sticks-engine 2>&1 | grep -E "run.failed" | tail -2 | grep -o "error=.*"
A=$(docker ps --format '{{.Names}}' | grep -E "platform-app-[0-9]" | head -1)
docker exec -i "$A" python3 -c "
import os;from pulsar import ignition
" 2>/dev/null; echo app=$A
docker exec -i platform-db-1 psql -U postgres -Atc "select datname from pg_database" | grep '^p_' | while read d; do docker exec -i platform-db-1 psql -U postgres -d $d -Atc "select name, default_currency from \"tabCompany\"" 2>&1 | head -3; done
