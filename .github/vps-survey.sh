#!/usr/bin/env bash
set +e
Q(){ docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "$1" 2>&1; }
Q "select table_name||'.'||column_name from information_schema.columns where column_name ilike '%url%' and table_schema='public'"
Q "select table_name from information_schema.tables where table_schema='public' and table_name ilike '%tenant%'"
echo --dbs; docker exec platform-db-1 psql -U postgres -Atc "select datname from pg_database" 2>&1
echo --runs; docker logs --since 15m rokct-sticks-engine 2>&1 | grep -E "run\.(failed|completed)" | tail -3 | grep -oE "run.outcome=[a-z]+|error=.*"
