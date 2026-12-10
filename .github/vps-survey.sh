#!/bin/bash
Q="docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc"
echo "computers:"; $Q "select kind, state, scope, count(*) from computers group by 1,2,3"
echo "bots without computer:"; $Q "select count(*) from bots where \"computerId\" is null"; $Q "select count(*) from bots"
docker exec rokct-sticks-engine sh -c 'tr "\0" "\n" < /proc/1/environ | cut -d= -f1 | grep -iE "SANDBOX|COMPUTER|DOCKER|SUPERVISOR"'
docker exec rokct-sticks-engine sh -c 'for v in SANDBOX_PROVIDER COMPUTER_DEFAULT_MODE; do tr "\0" "\n" < /proc/1/environ | grep "^$v="; done'
docker inspect rokct-sticks-engine --format '{{range .Mounts}}{{.Source}}->{{.Destination}} {{end}}'
docker ps --format '{{.Names}}' | grep -iE "computer|supervisor|sandbox"
