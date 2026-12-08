#!/bin/bash
echo "== certbot procs"; docker exec platform-hub-cert-1 ps 2>/dev/null | grep -c certbot
echo "== prev dry"; tail -15 /tmp/certdry.txt 2>/dev/null
(docker exec platform-hub-cert-1 sh -c 'pgrep -f "renew --dry-run" >/dev/null' || nohup docker exec platform-hub-cert-1 certbot renew --dry-run --cert-name mail.rokct.ai > /tmp/certdry.txt 2>&1 &)
Q(){ docker exec platform-db-1 sh -c "psql -U \${POSTGRES_USER:-postgres} -d p_platform_usesticks_com_a96ced1e -Atc \"$1\"" 2>&1; }
echo "== errlog"; Q "select count(*), max(creation) from \\\"tabError Log\\\""
echo "== app started"; docker inspect -f '{{.State.StartedAt}}' platform-app-worker-1
docker logs --since 10m platform-app-worker-1 2>&1 | grep -c receive_accounts
