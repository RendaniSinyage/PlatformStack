#!/usr/bin/env bash
set +e
q(){ sudo docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -At -c "$1" 2>&1; }
echo "started: $(sudo docker inspect -f '{{.State.StartedAt}}' rokct-sticks-engine)"
echo "validation500s: $(sudo journalctl CONTAINER_NAME=rokct-sticks-engine --since '2026-12-12 15:26' --no-pager -o cat | grep -c 'Output validation failed')"
echo "sittings:"; q "SELECT id, used_micros FROM sticks_board_sittings"
echo "== errors since start"; sudo docker logs rokct-sticks-engine 2>&1 | grep -E " ERROR " | grep -v runAsTenant | sed -E 's/request.id=\S+ trace.id=\S+ span.id=\S+ //' | cut -c1-260 | sort | uniq -c | tail -10
