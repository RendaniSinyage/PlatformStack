#!/bin/bash
docker ps -a --format '{{.Names}}|{{.Status}}' | grep -E 'gateway|platform-app|ingress|engine'
docker exec platform-app-1 env | grep -E '^STICKS_ENGINE_URL' 
Q(){ docker exec platform-db-1 sh -c "psql -U \${POSTGRES_USER:-postgres} -d p_platform_usesticks_com_a96ced1e -Atc \"$1\"" 2>&1; }
Q "select method, count(*), max(creation) from \\\"tabError Log\\\" group by 1 order by 2 desc limit 8"
docker logs --since 20m platform-app-worker-1 2>&1 | grep -c receive_accounts
