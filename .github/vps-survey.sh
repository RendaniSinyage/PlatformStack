#!/usr/bin/env bash
set +e
H=platform-db-1; HU=$(sudo docker exec $H sh -c 'echo $POSTGRES_USER'); HD=p_platform_usesticks_com_a96ced1e
echo "== ERRLOG"; sudo docker exec $H psql -U "$HU" -d $HD -c "SELECT name, left(data,1200) FROM \"tabPulsar Document\" WHERE doctype='Error Log' AND data ILIKE '%bots/update%' ORDER BY name DESC LIMIT 3" 2>&1 | sed -E 's/(token|bearer|authorization)[\\": =]+[A-Za-z0-9._\-]{16,}/\1=***/Ig' | cut -c1-1300
echo "== ENGINE"; sudo docker logs --since 2026-12-12T08:08:00 --until 2026-12-12T08:12:00 rokct-sticks-engine 2>&1 | grep -v "/health" | grep -iE "bots|update|error|warn" | sed -E 's/(token|bearer|authorization)[=: "]+[^ ,"]*/\1=***/Ig' | tail -30 | cut -c1-600
echo "== INGRESS"; sudo docker logs --since 2026-12-12T08:08:00 --until 2026-12-12T08:12:00 rokct-ingress 2>&1 | grep "bots/update" | sed -E 's/^([0-9.]+)/x/' | cut -c1-200
