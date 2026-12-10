#!/bin/bash
docker logs --since 30m rokct-sticks-engine 2>&1 | grep -E "ENOTFOUND|prompt_version_failed" | head -3 | sed -E 's/request.id=[^ ]+ trace.id=[^ ]+ span.id=[^ ]+//' | grep -oE "error[^ ]*=.{0,1500}" | head -3
Q="docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc"
$Q "select \"providerRef\", state from computers"
docker ps -a --format '{{.ID}} {{.Names}} {{.Status}}' | grep -i 9b46 
docker exec rokct-sticks-engine hostname
