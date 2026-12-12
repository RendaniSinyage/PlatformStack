#!/usr/bin/env bash
set +e
q(){ sudo docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -At -c "$1" 2>&1; }
echo "boards: $(q "SELECT count(*), count(\"archivedAt\") FROM bots WHERE \"spawnKey\" LIKE 'sticks-board:%'")"
echo "tokens:"; q "SELECT stick_id FROM sticks_pulsar_tokens"
echo "engine started: $(sudo docker inspect -f '{{.State.StartedAt}}' rokct-sticks-engine)"
echo "== board errors"; sudo docker logs --since 2026-12-12T12:55:00 rokct-sticks-engine 2>&1 | grep -iE "board" | grep -iE "error|fail|foreign|violat" | tail -10 | cut -c1-300
echo "== errors"; sudo docker logs --since 2026-12-12T12:55:00 rokct-sticks-engine 2>&1 | grep -E " ERROR " | tail -8 | cut -c1-300
echo "mail started: $(sudo docker inspect -f '{{.State.StartedAt}}' platform-hub-mail-1)"
