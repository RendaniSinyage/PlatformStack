#!/usr/bin/env bash
set +e
echo "--tenants"; docker exec -i sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "\d tenants" 2>&1 | head -12
docker exec -i sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "select * from tenants" 2>&1 | grep -o "http://[^ |	]*" 
echo "--enotfound"; docker logs --since 10m rokct-sticks-engine 2>&1 | grep -c ENOTFOUND
docker logs --since 10m rokct-sticks-engine 2>&1 | grep "run.failed" | tail -2 | grep -o "error=.*"
echo "--company"; for d in $(docker exec -i platform-db-1 psql -U postgres -Atc "select datname from pg_database" | grep '^p_'); do docker exec -i platform-db-1 psql -U postgres -d $d -Atc "select name, default_currency from \"tabCompany\"" 2>&1 | head -3; done
