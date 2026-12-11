#!/usr/bin/env bash
set +e
docker logs --since 15m rokct-sticks-engine 2>&1 | grep -E "run\.|ERROR" | tail -12 | grep -oE "^[0-9:.]+ [A-Z]+ [a-z._]+|run.outcome=[a-z]+|run.id=[a-z0-9]+|error=.{0,200}" | paste -sd' ' | sed 's/ \([0-9][0-9]:\)/\n\1/g'
docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "select id, status, \"createdAt\" from runs order by \"createdAt\" desc limit 4" 2>&1
