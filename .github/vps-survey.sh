#!/usr/bin/env bash
set +e
H=platform-db-1; HU=$(sudo docker exec $H sh -c 'echo $POSTGRES_USER'); HD=p_platform_usesticks_com_a96ced1e
sudo docker exec $H psql -U "$HU" -d $HD -At -c "SELECT data::json->>'creation', data::json->>'method', data::json->>'error', data::json->>'metadata' FROM \"tabPulsar Document\" WHERE doctype='Error Log' AND data::json->>'creation' BETWEEN '2026-12-12 08:50' AND '2026-12-12 09:10' ORDER BY 1" 2>&1 | sed -E 's/(token|bearer|authorization|pwd|password|sid)[=: "\\]+[^ ,"&]*/\1=***/Ig' | cut -c1-600
