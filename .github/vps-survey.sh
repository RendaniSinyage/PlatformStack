#!/usr/bin/env bash
set +e
q(){ sudo docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -At -c "$1" 2>&1; }
echo "started: $(sudo docker inspect -f '{{.State.StartedAt}}' rokct-sticks-engine)"
echo "== tender finds"; sudo journalctl CONTAINER_NAME=rokct-sticks-engine --since "2026-12-12 15:20" --no-pager -o cat | grep -i "tender finds" | cut -c1-250
T=$(q "SELECT table_name FROM information_schema.tables WHERE table_name IN ('run','runs','Run') LIMIT 1"); echo "table: $T"
echo "tender_find rows: $(q "SELECT count(*) FROM \"$T\" WHERE trigger='tender_find'")"
echo "== validation 500s since 15:28"; sudo journalctl CONTAINER_NAME=rokct-sticks-engine --since "2026-12-12 15:28" --no-pager -o cat | grep -c "Output validation failed"
