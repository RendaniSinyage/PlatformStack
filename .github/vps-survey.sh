#!/bin/bash
echo "== containers"; docker ps --format "{{.Names}} {{.Status}}" | grep -iE "gateway|engine"
echo "== engine env names"; docker exec rokct-sticks-engine env | cut -d= -f1 | grep -iE "GATEWAY|MODEL|AUTO|KEY" | sort
echo "== gateway env names"; for c in $(docker ps --format "{{.Names}}" | grep -i gateway); do docker exec $c env | cut -d= -f1 | grep -iE "KEY|URL|PORT" ; docker exec $c sh -c 'for v in $(env|cut -d= -f1|grep -i ANTHROPIC); do eval x=\$$v; echo "$v len=${#x}"; done'; docker logs --tail 15 $c 2>&1 | cut -c1-200; done
echo "== engine logs"; docker logs --since 30m rokct-sticks-engine 2>&1 | grep -iE "error|fail|gateway|model" | tail -30 | cut -c1-300
Q="docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc"
echo "== lead"; $Q "select id from bots where \"spawnKey\"='sticks-hub-lead'"
for t in $($Q "select table_name from information_schema.columns where column_name='botId' and table_schema='public'"); do echo "$t $($Q "select count(*) from \"$t\" b where \"botId\" in (select id from bots where \"spawnKey\"='sticks-hub-lead')") / other-bot-avg $($Q "select count(*) from \"$t\"")"; done
