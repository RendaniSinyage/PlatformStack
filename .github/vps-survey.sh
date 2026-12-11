#!/usr/bin/env bash
set +e
Q(){ docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "$1" 2>&1; }
Q "select column_name from information_schema.columns where table_name='usage_records'" | paste -sd' '
Q "select * from usage_records where \"createdAt\" > now() - interval '40 minutes' order by \"createdAt\"" | cut -c1-500
Q "select run_id, usage from sticks_credit_runs order by 1 desc limit 4" 2>&1 | cut -c1-400
