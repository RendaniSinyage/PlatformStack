#!/usr/bin/env bash
set +e
R='s/(token|bearer|authorization|pwd|password|sid)[=: "\\]+[^ ,"&]*/\1=***/Ig'
echo "== INGRESS"; sudo docker logs --since 2026-12-12T11:33:30 --until 2026-12-12T11:37:00 rokct-ingress 2>&1 | grep -vE "/health|\.(js|css|png|svg|woff)" | sed -E 's/^[0-9.]+/x/' | sed -E "$R" | grep -E "POST|GET" | awk '{print $4, $6, $7, $9, $10}' | tail -60
A=$(sudo docker ps --format '{{.Names}}' | grep -E '^platform-app-[0-9]+$' | head -1); echo "== HUB $A"
sudo docker logs --since 2026-12-12T11:33:30 --until 2026-12-12T11:37:00 $A 2>&1 | grep -vE "GET /(health|assets)" | sed -E "$R" | tail -40 | cut -c1-400
echo "== ENGINE"; sudo docker logs --since 2026-12-12T11:33:30 --until 2026-12-12T11:37:00 rokct-sticks-engine 2>&1 | grep -v "/health" | grep -oE "(WARN|ERROR|INFO) .*" | sed -E "$R" | grep -vE "route=/health" | sed -E 's/request.id=\S+ trace.id=\S+ span.id=\S+ //' | tail -40 | cut -c1-400
H=platform-db-1; HU=$(sudo docker exec $H sh -c 'echo $POSTGRES_USER'); HD=p_platform_usesticks_com_a96ced1e
echo "== ERRLOG"; sudo docker exec $H psql -U "$HU" -d $HD -At -c "SELECT data::json->>'creation', data::json->>'method', left(data::json->>'error',300), data::json->>'metadata' FROM \"tabPulsar Document\" WHERE doctype='Error Log' AND data::json->>'creation' >= '2026-12-12 11:30' ORDER BY 1" 2>&1 | sed -E "$R" | cut -c1-600
