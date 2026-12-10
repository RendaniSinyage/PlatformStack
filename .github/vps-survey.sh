#!/usr/bin/env bash
docker logs --since 40m rokct-sticks-engine 2>&1 | grep -iE "model|gateway|provider|ENOTFOUND" | grep -viE "token|key=" | tail -25
docker exec -i sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "select table_name from information_schema.tables where table_name ilike '%model%'" 2>&1
docker exec rokct-sticks-engine sh -c 'env | grep -E "^(PI_DEFAULT|STICKS_GATEWAY_URL|STICKS_AUTO)" ; ls /data/secrets' 2>&1
