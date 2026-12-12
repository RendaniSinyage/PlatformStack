#!/usr/bin/env bash
set +e
echo "== ENGINE LOG"; sudo docker logs --since 2026-12-12T06:20:00 rokct-sticks-engine 2>&1 | grep -iE "tickets|brief|pulsar" | grep -v "/health" | sed -E 's/(token|bearer|authorization)[=: "]+[^ ,"]*/\1=***/Ig' | tail -40 | cut -c1-400
E=sticks-engine-postgres-1
U=$(sudo docker exec $E sh -c 'echo $POSTGRES_USER'); D=$(sudo docker exec $E sh -c 'echo $POSTGRES_DB')
q(){ sudo docker exec $E psql -U "$U" -d "$D" -c "$1" 2>&1 | cut -c1-300; }
echo "== TENANT_PULSAR"; q "\d sticks_tenant_pulsar"; q "SELECT tenant, site, length(coalesce(cast(row_to_json(t) as text),'')) FROM sticks_tenant_pulsar t WHERE tenant='hub'" 
q "SELECT * FROM sticks_tenant_pulsar WHERE tenant='hub'" | sed -E 's/[A-Za-z0-9_\-]{32,}/<redacted>/g'
echo "== BOTS"; q "SELECT id, name FROM bots WHERE name ILIKE '%mandy%'"
echo "== TOKENS"; q "\d sticks_pulsar_tokens"; q "SELECT bot_id, created_at FROM sticks_pulsar_tokens WHERE bot_id IN (SELECT id FROM bots WHERE name ILIKE '%mandy%')"
echo "== PLUGINS"; q "SELECT to_regclass('plugins')"; q "SELECT name, status FROM plugins WHERE name LIKE 'pulsar%' ORDER BY 1" 
H=platform-db-1
HU=$(sudo docker exec $H sh -c 'echo $POSTGRES_USER')
echo "== HUB DBS"; sudo docker exec $H psql -U "$HU" -lqt 2>&1 | cut -d'|' -f1 | head
