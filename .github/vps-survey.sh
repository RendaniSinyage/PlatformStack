#!/usr/bin/env bash
set +e
Q(){ docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "$1" 2>&1; }
Q "select column_name from information_schema.columns where table_name='messages'" | paste -sd' '
Q "select id, \"createdAt\", left(regexp_replace(coalesce(content::text,''),'\s+',' ','g'),90) from messages where id in ('cmxilrny1o58q9fkzz8dod8si','cmxim6a49o58w9fkz4qx0vwtr','cmxim72o3o59j9fkzssgb1zcb')"
