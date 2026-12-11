#!/usr/bin/env bash
set +e
Q(){ docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc "$1" 2>&1; }
Q "select table_name from information_schema.columns where column_name='sourceMessageId' or (table_name ilike '%message%' and column_name='id')" | sort -u | paste -sd' '
Q "select r.id, r.status, r.trigger, r.\"createdAt\", r.\"sourceMessageId\" from runs r where r.\"createdAt\" > now() - interval '14 hours' order by r.\"createdAt\""
