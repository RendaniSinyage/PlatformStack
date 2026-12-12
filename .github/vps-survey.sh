#!/usr/bin/env bash
set +e
q(){ sudo docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -c "$1" 2>&1 | sed -E 's/[A-Za-z0-9_\-]{32,}/<redacted>/g' | cut -c1-300; }
echo "== ROUTES"; sudo docker logs --since 2026-12-12T06:20:00 rokct-sticks-engine 2>&1 | grep -oE 'http.route=[^ ]+ http.status=[0-9]+' | sort | uniq -c | sort -rn | head -40
q "\dt *pulsar*"; q "\dt *ticket*"; q "\dt *plugin*"
q "SELECT * FROM sticks_tenant_pulsar WHERE tenant='hub'"
q "SELECT table_name, column_name FROM information_schema.columns WHERE table_name IN ('sticks_pulsar_tokens','bots','Bot') ORDER BY 1"
