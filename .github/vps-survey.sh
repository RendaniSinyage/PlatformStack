#!/usr/bin/env bash
set +e
Q(){ docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "$1" 2>&1; }
Q "select column_name from information_schema.columns where table_name='runs' and (column_name ilike '%token%' or column_name ilike '%usage%' or column_name ilike '%cost%')" | paste -sd' '
Q "select id, status, \"createdAt\" from runs where \"createdAt\" > now() - interval '30 minutes' order by \"createdAt\""
docker logs --since 20m rokct-sticks-engine 2>&1 | grep -iE "token|usage|context" | grep -v "Bearer" | tail -8 | cut -c1-400
