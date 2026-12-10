#!/bin/bash
docker inspect rokct-sticks-engine --format '{{.Created}} {{.State.Health.Status}}'
docker exec rokct-sticks-engine sh -c 'ls -la /run/sticks 2>&1; tr "\0" "\n" < /proc/1/environ | grep -E "^STICKS_COMPUTER|^STICKS_SANDBOX"; ps -eo user,args 2>/dev/null | grep -i sandbox | grep -v grep'
docker logs --since 1h rokct-sticks-engine 2>&1 | grep -iE "sandbox|computer" | grep -v http.request | tail -5 | cut -c1-300
Q="docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc"
$Q "select \"computerId\" is not null from bots where \"spawnKey\"='sticks-hub-lead'"
$Q "select kind,state,scope from computers"
$Q "select status, error, \"createdAt\" from runs where \"botId\"=(select id from bots where \"spawnKey\"='sticks-hub-lead') order by \"createdAt\" desc limit 3"
