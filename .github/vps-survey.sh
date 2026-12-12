#!/usr/bin/env bash
set +e
q(){ sudo docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -c "$1" 2>&1; }
echo "started: $(sudo docker inspect -f '{{.State.StartedAt}}' rokct-sticks-engine)"
echo "== errors since start"; sudo docker logs rokct-sticks-engine 2>&1 | grep -E " ERROR " | grep -v "runAsTenant" | cut -c1-300 | tail -10
q "SELECT count(*) FROM bots WHERE \"spawnKey\" LIKE 'sticks-board:%'"
q "SELECT id, closed_at, used_micros FROM sticks_board_sittings ORDER BY opened_at DESC LIMIT 3"
echo "mail started: $(sudo docker inspect -f '{{.State.StartedAt}}' platform-hub-mail-1)"
