#!/usr/bin/env bash
set +e
R='s/(token|bearer|authorization|pwd|password|sid)[=: "\\]+[^ ,"&]*/\1=***/Ig'
echo "== ENGINE"; sudo docker logs --since 2026-12-12T08:55:00 --until 2026-12-12T09:05:00 rokct-sticks-engine 2>&1 | grep -v /health | grep -iE "rokct.platform.api|person|error|warn" | sed -E "$R" | tail -30 | cut -c1-400
A=$(sudo docker ps --format '{{.Names}}' | grep -E '^platform-app-[0-9]+$' | head -1); echo "APP $A"
echo "== HUB"; sudo docker logs --since 2026-12-12T08:55:00 --until 2026-12-12T09:05:00 $A 2>&1 | grep -iE "tenders|compliance|prefs|Traceback|Error" | sed -E "$R" | tail -40 | cut -c1-400
echo "== INGRESS"; sudo docker logs --since 2026-12-12T08:55:00 --until 2026-12-12T09:05:00 rokct-ingress 2>&1 | grep -E "rokct.platform.api|tenders" | sed -E 's/^[0-9.]+/x/' | awk '{print $4, $6, $7, $9}' | sort | uniq -c | head -20
H=platform-db-1; HU=$(sudo docker exec $H sh -c 'echo $POSTGRES_USER'); HD=p_platform_usesticks_com_a96ced1e
echo "== ERRLOG"; sudo docker exec $H psql -U "$HU" -d $HD -At -c "SELECT left(data,700) FROM \"tabPulsar Document\" WHERE doctype='Error Log' AND (data ILIKE '%tenders%' OR data ILIKE '%compliance%') AND data::json->>'creation' >= '2026-12-12 08:50' ORDER BY data::json->>'creation' LIMIT 15" 2>&1 | sed -E "$R" | cut -c1-700
q(){ sudo docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -c "$1" 2>&1; }
q "SELECT tenant, site, legacy FROM sticks_tenants"; q "SELECT * FROM sticks_tenant_pulsar"
