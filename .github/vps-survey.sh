#!/usr/bin/env bash
set +e
Q(){ docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "$1" 2>&1; }
Q "select table_name||'.'||column_name from information_schema.columns where table_schema='public' and (column_name ilike '%inputtok%' or column_name ilike '%input_tok%' or column_name ilike '%cachedtok%' or column_name ilike 'usage%')" | paste -sd' '
Q "select column_name from information_schema.columns where table_name='runs'" | paste -sd' '
