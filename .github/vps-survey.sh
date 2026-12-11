#!/usr/bin/env bash
set +e
g=sticks-engine-model-gateway-1
echo "== gateway 15:30-16:10 by path/status/agent"
sudo docker logs --since 2026-12-11T15:25:00Z --until 2026-12-11T16:10:00Z $g 2>&1 | awk '{split($7,p,"/"); print p[2], $9, $(NF-1)}' | sort | uniq -c
echo "== hub error log provider_down"
c=$(sudo docker ps --format '{{.Names}}' | grep -E '^platform-app' | head -1)
sudo docker exec $c bash -lc 'cd /home/frappe/frappe-bench 2>/dev/null || cd /home/*/bench* ; bench --site all execute frappe.db.sql --args "[\"select creation, left(method,80), left(error,120) from \`tabError Log\` where creation between \x272026-12-11 15:25\x27 and \x272026-12-11 16:15\x27 and (error like \x27%provider_down%\x27 or method like \x27%gateway%\x27 or error like \x27%gateway/anthropic%\x27)\"]"' 2>&1 | tail -15
