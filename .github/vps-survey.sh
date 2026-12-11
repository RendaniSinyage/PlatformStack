#!/usr/bin/env bash
set +e
docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "select * from sticks_tenant_pulsar" 2>&1
echo --co; docker exec platform-db-1 psql -U postgres -d p_platform_usesticks_com_a96ced1e -Atc 'select name, default_currency, country from "tabCompany"' 2>&1
echo --runs; docker logs --since 20m rokct-sticks-engine 2>&1 | grep -E "run\.failed" | tail -2 | grep -oE "error=.*" ; true
