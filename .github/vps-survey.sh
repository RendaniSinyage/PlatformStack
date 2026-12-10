#!/bin/bash
Q="docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc"
$Q "select \"computerId\" from bots where \"spawnKey\"='sticks-hub-lead'"
$Q "select id,kind,state,scope,\"userId\" from computers"
$Q "select status, left(error,300), \"createdAt\", \"modelProvider\", \"modelId\" from runs where \"botId\"=(select id from bots where \"spawnKey\"='sticks-hub-lead') order by \"createdAt\" desc limit 3"
docker logs --since 25m rokct-sticks-engine 2>&1 | grep -v "http.route=/health" | grep -E " (WARN|ERROR) |sign-in|pulsar" | sed -E 's/request.id=[^ ]+ trace.id=[^ ]+ span.id=[^ ]+//' | tail -25 | cut -c1-400
