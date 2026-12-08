#!/bin/bash
docker inspect -f '{{.State.StartedAt}}' platform-app-1
docker logs platform-app-1 2>&1 | grep -iE 'migrate' | tail -3
Q(){ docker exec platform-db-1 sh -c "psql -U \${POSTGRES_USER:-postgres} -d p_platform_usesticks_com_a96ced1e -Atc \"$1\"" 2>&1; }
Q "select method, count(*), max(creation) from \\\"tabError Log\\\" group by 1 order by 2 desc limit 8"
