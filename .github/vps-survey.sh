#!/usr/bin/env bash
set +e
q(){ sudo docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -c "$1" 2>&1 | sed -E 's/[A-Za-z0-9_\-]{40,}/<redacted>/g' | cut -c1-300; }
q "SELECT id, name, \"archivedAt\" FROM bots WHERE name ILIKE '%mandy%'"
q "SELECT stick_id, pulsar_user, updated_at FROM sticks_pulsar_tokens WHERE stick_id IN (SELECT id FROM bots WHERE name ILIKE '%mandy%')"
q "SELECT count(*) FROM sticks_pulsar_tokens"
q "\d plugin_submissions"
q "SELECT * FROM plugin_submissions WHERE cast(row_to_json(plugin_submissions) as text) ILIKE '%pulsar%' LIMIT 30"
q "SELECT * FROM plugin_draft WHERE cast(row_to_json(plugin_draft) as text) ILIKE '%pulsar%' LIMIT 30"
H=platform-db-1; HU=$(sudo docker exec $H sh -c 'echo $POSTGRES_USER'); HD=p_platform_usesticks_com_a96ced1e
hq(){ sudo docker exec $H psql -U "$HU" -d $HD -c "$1" 2>&1 | cut -c1-300; }
hq "\dt *ermission*"; hq "\dt *ompany*"
