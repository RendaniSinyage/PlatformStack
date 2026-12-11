#!/usr/bin/env bash
set +e
echo "--tenants"; docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "select 1" 2>&1 | head -12
docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "select table_name from information_schema.columns where column_name ilike $$%pulsar%$$" 2>&1 | grep -o "http://[^ |	]*" 
echo "--enotfound"; docker logs --since 10m rokct-sticks-engine 2>&1 | grep -c ENOTFOUND
docker logs --since 10m rokct-sticks-engine 2>&1 | grep "run.failed" | tail -2 | grep -o "error=.*"
echo "--company"; for d in $(docker exec platform-db-1 psql -U postgres -Atc "select datname from pg_database" | grep '^p_'); do docker exec platform-db-1 psql -U postgres -d $d -Atc "select name, default_currency from \"tabCompany\"" 2>&1 | head -3; done
