#!/bin/bash
D=platform-db-1; docker inspect -f '{{.Config.Image}}' $D
docker exec $D sh -c 'psql -U ${POSTGRES_USER:-postgres} -Atc "select datname from pg_database where not datistemplate"' 2>&1|head
for d in $(docker exec $D sh -c 'psql -U ${POSTGRES_USER:-postgres} -Atc "select datname from pg_database where not datistemplate"' 2>/dev/null); do
 docker exec $D sh -c "psql -U \${POSTGRES_USER:-postgres} -d $d -Atc \"select '$d', table_name from information_schema.tables where table_name ilike '%error%'\"" 2>&1|head -5; done
echo "== email_receive traceback"; docker logs --since 24h platform-app-worker-1 2>&1 | grep -B2 -A25 'receive_accounts' | grep -v -iE 'password|token|secret' | tail -40
echo "== hub-cert"; docker logs --since 24h platform-hub-cert-1 2>&1 | grep -iE 'fail|error|detail|domain' | tail -8
