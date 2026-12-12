#!/usr/bin/env bash
set +e
echo "== ENGINE LOG"; sudo docker logs --since 2026-12-12T06:20:00 rokct-sticks-engine 2>&1 | grep -v "/health" | grep -iE "ticket|status=(4|5)[0-9][0-9]|error" | sed -E 's/(token|bearer|authorization)[=: "]+[^ ,"]*/\1=***/Ig' | tail -30 | cut -c1-500
E=sticks-engine-postgres-1
sudo docker exec $E sh -c 'env | grep -E "^POSTGRES_(USER|DB)="'
sudo docker exec $E psql -U postgres -lqt 2>&1 | cut -d'|' -f1-2 | head
