#!/usr/bin/env bash
set +e
A=$(docker ps --format '{{.Names}}' | grep -E "^platform-app-[0-9]+$" | head -1)
docker restart $A >/dev/null; for i in $(seq 60); do [ "$(docker inspect -f '{{.State.Health.Status}}' $A)" = healthy ] && break; sleep 3; done
echo health $(docker inspect -f '{{.State.Health.Status}}' $A); sleep 10
docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "select * from sticks_tenant_pulsar"
